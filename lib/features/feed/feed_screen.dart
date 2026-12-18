import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_tab_title.dart';
import 'package:hazirol_mobile/features/feed/feed_people.dart';
import 'package:hazirol_mobile/features/feed/feed_question.dart';

part 'feed_stories.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final following = {
    for (final person in FeedPerson.values)
      person:
          ValueNotifier(person == FeedPerson.ali || person == FeedPerson.aysel)
  };
  bool unread = true;

  @override
  void dispose() {
    for (final status in following.values) {
      status.dispose();
    }
    super.dispose();
  }

  void activity() {
    setState(() => unread = false);
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => FeedActivity(following: following)));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
          bottom: false,
          child: Column(children: [
            Stack(alignment: Alignment.centerRight, children: [
              const Padding(
                  padding: EdgeInsets.only(right: 52),
                  child: IziTabTitle('Xəbər lenti')),
              Positioned(
                  right: 9,
                  bottom: -2,
                  child: IconButton(
                    tooltip: 'Bildirişlər',
                    onPressed: activity,
                    icon: Stack(clipBehavior: Clip.none, children: [
                      AppSvgIcon(AppIconAssets.feedBell,
                          size: 27, color: p.ink, blendMode: BlendMode.srcIn),
                      if (unread)
                        Positioned(
                            right: -1,
                            top: 0,
                            child: Container(
                                width: 11,
                                height: 11,
                                decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.error,
                                    border: Border.all(
                                        color: p.canvas, width: 2)))),
                    ]),
                  )),
            ]),
            Expanded(
                child: Center(
                    child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    _Stories(onFindFriends: activity),
                    for (final post in _Post.values) ...[
                      Divider(color: p.border, height: 16, thickness: 1.5),
                      _PostCard(post: post, following: following[post.author]!),
                    ],
                  ]),
            ))),
          ])),
    );
  }
}

enum _Post {
  question(FeedPerson.ali, '8 dəq', 'Bir sual paylaşdı', 24, null),
  streak(FeedPerson.aysel, '32 dəq', '30 günlük seriyaya çatdı!', 58,
      AppIconAssets.iziStreakFox),
  rank(FeedPerson.murad, '1 saat', 'Həftənin liderləri arasında 1-ci oldu!', 91,
      AppIconAssets.crown),
  points(FeedPerson.nigar, '2 saat', 'Bu gün 500 XP qazandı!', 36,
      AppIconAssets.xpGem),
  result(
      FeedPerson.omar,
      '3 saat',
      'Riyaziyyat testində 10 sualın hamısına düzgün cavab verdi!',
      47,
      AppIconAssets.iziGoal);

  const _Post(this.author, this.time, this.message, this.likes, this.asset);
  final FeedPerson author;
  final String time;
  final String message;
  final int likes;
  final String? asset;
}

class _PostCard extends StatefulWidget {
  const _PostCard({required this.post, required this.following});
  final _Post post;
  final ValueNotifier<bool> following;

  @override
  State<_PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<_PostCard>
    with AutomaticKeepAliveClientMixin {
  bool liked = false;
  int bursts = 0;
  Offset tap = Offset.zero;

  @override
  bool get wantKeepAlive => true;

  void share() {
    showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('Dostla paylaş',
                    style: Theme.of(context).textTheme.titleLarge),
                for (final person in [FeedPerson.ali, FeedPerson.aysel])
                  ListTile(
                      leading: FeedAvatar(person),
                      title: Text(person.name),
                      trailing: const Icon(Icons.send_rounded),
                      onTap: () {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                                content: Text(
                                    'Önizləmə rejimində paylaşım göndərilmir.')));
                      }),
              ]),
            ));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final post = widget.post;
    final person = post.author;
    final p = context.palette;
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onDoubleTapDown: (details) => tap = details.localPosition,
          onDoubleTap: () => setState(() {
            liked = true;
            bursts++;
          }),
          child: Stack(clipBehavior: Clip.none, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              InkWell(
                  onTap: () => openProfile(context, person, widget.following),
                  child: Row(children: [
                    FeedAvatar(person),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(person.name, style: theme.titleMedium),
                          ValueListenableBuilder(
                              valueListenable: widget.following,
                              builder: (_, active, child) => Text(
                                  '${post.time} əvvəl · ${active ? "İzləyirsən" : "Sənin üçün"}',
                                  style: theme.bodySmall
                                      ?.copyWith(color: p.muted))),
                        ])),
                    const Icon(Icons.chevron_right_rounded),
                  ])),
              const SizedBox(height: 12),
              if (post == _Post.question) ...[
                Text(post.message, style: theme.bodyMedium),
                const SizedBox(height: 10),
                const FeedQuestionPrompt(),
              ] else
                Row(children: [
                  Expanded(child: Text(post.message, style: theme.titleMedium)),
                  const SizedBox(width: 12),
                  AppSvgIcon(post.asset!, size: 76),
                ]),
            ]),
            if (bursts > 0)
              Positioned(
                left: tap.dx - 40,
                top: tap.dy - 40,
                child: IgnorePointer(
                    child: TweenAnimationBuilder<double>(
                  key: ValueKey(bursts),
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 680),
                  builder: (_, t, child) => Opacity(
                      opacity: 1 - Curves.easeIn.transform(t),
                      child: Transform.scale(
                          scale:
                              Curves.easeOutBack.transform((t * 3).clamp(0, 1)),
                          child: child)),
                  child: const Icon(Icons.favorite_rounded,
                      size: 80,
                      color: Color(0xffFA4579),
                      shadows: [
                        Shadow(
                            color: Colors.black26,
                            blurRadius: 8,
                            offset: Offset(0, 4))
                      ]),
                )),
              ),
          ]),
        ),
        if (post == _Post.question) const FeedQuestion(),
        const SizedBox(height: 8),
        Row(children: [
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
                foregroundColor: liked ? AppColors.error : p.ink,
                side: BorderSide(
                    color: liked ? AppColors.error : p.border, width: 2)),
            onPressed: () => setState(() => liked = !liked),
            icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, animation) =>
                    ScaleTransition(scale: animation, child: child),
                child: Icon(
                    liked
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    key: ValueKey(liked),
                    semanticLabel: liked ? 'Bəyənməni sil' : 'Bəyən')),
            label: Text('${post.likes + (liked ? 1 : 0)}'),
          ),
          const SizedBox(width: 8),
          IconButton.outlined(
              tooltip: 'Paylaş',
              onPressed: share,
              style: IconButton.styleFrom(
                  side: BorderSide(color: p.border, width: 2)),
              icon: const Icon(Icons.ios_share_rounded, size: 20)),
        ]),
      ]),
    );
  }
}
