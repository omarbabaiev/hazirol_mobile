part of 'feed_screen.dart';

class _Stories extends StatefulWidget {
  const _Stories({required this.onFindFriends});
  final VoidCallback onFindFriends;

  @override
  State<_Stories> createState() => _StoriesState();
}

class _StoriesState extends State<_Stories> with AutomaticKeepAliveClientMixin {
  final seen = <_Post>{};

  @override
  bool get wantKeepAlive => true;

  void open(_Post post) {
    setState(() => seen.add(post));
    Navigator.of(context).push(MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _StoryViewer(
          initial: post,
          onViewed: (item) {
            if (mounted) setState(() => seen.add(item));
          }),
    ));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final p = context.palette;
    Widget item(String label, Widget image, VoidCallback action) {
      return SizedBox(
          width: 80,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: action,
            child: Column(children: [
              image,
              const SizedBox(height: 6),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(fontWeight: FontWeight.w500)),
            ]),
          ));
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 6),
      child: Row(children: [
        for (final post in _Post.values)
          item(
              post.author.name,
              Container(
                padding: const EdgeInsets.all(3.5),
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: seen.contains(post) ? p.border : null,
                    gradient: seen.contains(post)
                        ? null
                        : const LinearGradient(
                            begin: Alignment.bottomLeft,
                            end: Alignment.topRight,
                            colors: [
                                AppColors.primary,
                                AppColors.iziOrange,
                                Color(0xffFA5286)
                              ])),
                child: CircleAvatar(
                    radius: 30,
                    backgroundColor: p.canvas,
                    child: FeedAvatar(post.author, radius: 27)),
              ),
              () => open(post)),
        item(
            'Dost tap',
            CircleAvatar(
                radius: 33.5,
                backgroundColor: p.surfaceElevated,
                child: Icon(Icons.person_add_alt_1_rounded, color: p.ink)),
            widget.onFindFriends),
      ]),
    );
  }
}

class _StoryViewer extends StatefulWidget {
  const _StoryViewer({required this.initial, required this.onViewed});
  final _Post initial;
  final ValueChanged<_Post> onViewed;
  @override
  State<_StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<_StoryViewer>
    with SingleTickerProviderStateMixin {
  late int index = widget.initial.index;
  late final pages = PageController(initialPage: index);
  late final progress =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) move(1);
        });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    paused = MediaQuery.accessibleNavigationOf(context) ||
        MediaQuery.disableAnimationsOf(context);
    if (!paused) progress.forward();
  }

  bool started = false, paused = false;
  void move(int delta) {
    final next = index + delta;
    if (next >= _Post.values.length) {
      Navigator.of(context).pop();
    } else if (next < 0) {
      progress.reset();
      if (!paused) progress.forward();
    } else {
      if (MediaQuery.disableAnimationsOf(context)) {
        pages.jumpToPage(next);
      } else {
        pages.animateToPage(next,
            duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
      }
    }
  }

  @override
  void dispose() {
    progress.dispose();
    pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final post = _Post.values[index];
    final text = Theme.of(context).textTheme;
    return Scaffold(
        backgroundColor: p.canvas,
        body: SafeArea(
            child: Column(children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
              child: AnimatedBuilder(
                animation: progress,
                builder: (_, child) => Row(children: [
                  for (final story in _Post.values)
                    Expanded(
                        child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: LinearProgressIndicator(
                              borderRadius: BorderRadius.circular(6),
                              backgroundColor: p.border,
                              color: AppColors.iziOrange,
                              value: story.index == index
                                  ? progress.value
                                  : story.index < index
                                      ? 1
                                      : 0,
                            ))),
                ]),
              )),
          ListTile(
              leading: const IziCloseButton(key: Key('story_close_button')),
              title: Text(post.author.name, style: text.titleMedium),
              subtitle: Text('${post.time} əvvəl'),
              trailing: FeedAvatar(post.author)),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(
                tooltip: 'Əvvəlki',
                onPressed: index == 0 ? null : () => move(-1),
                icon: const Icon(Icons.skip_previous_rounded)),
            IconButton(
                tooltip: paused ? 'Davam et' : 'Fasilə',
                onPressed: () {
                  setState(() => paused = !paused);
                  if (paused) {
                    progress.stop();
                  } else {
                    progress.forward();
                  }
                },
                icon: Icon(paused
                    ? Icons.play_circle_fill_rounded
                    : Icons.pause_circle_filled_rounded)),
            IconButton(
                tooltip: 'Növbəti',
                onPressed: () => move(1),
                icon: const Icon(Icons.skip_next_rounded))
          ]),
          Expanded(
              child: GestureDetector(
            onLongPressStart: (_) => progress.stop(),
            onLongPressEnd: (_) {
              if (!paused) progress.forward();
            },
            onTapUp: (details) => move(details.localPosition.dx <
                    MediaQuery.sizeOf(context).width * .35
                ? -1
                : 1),
            child: PageView.builder(
              controller: pages,
              itemCount: _Post.values.length,
              onPageChanged: (i) {
                setState(() => index = i);
                widget.onViewed(_Post.values[i]);
                progress.reset();
                if (!paused) progress.forward();
              },
              itemBuilder: (_, i) {
                final story = _Post.values[i];
                return Container(
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(32),
                      gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            story.author.color.withValues(alpha: .26),
                            story.author.color.withValues(alpha: .08)
                          ])),
                  child: Center(
                      child: SingleChildScrollView(
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                    if (story.asset != null)
                      AppSvgIcon(story.asset!, size: 156)
                    else
                      Image.asset('assets/images/mascot_fox_study.png',
                          height: 156),
                    const SizedBox(height: 26),
                    Text(
                        story == _Post.question
                            ? '2x + 6 = 16 olarsa, x neçədir?'
                            : story.message,
                        textAlign: TextAlign.center,
                        style: text.headlineMedium),
                    if (story == _Post.question)
                      const Padding(
                          padding: EdgeInsets.only(top: 16),
                          child: Text('Cavabını lentdə yoxla')),
                  ]))),
                );
              },
            ),
          )),
        ])));
  }
}
