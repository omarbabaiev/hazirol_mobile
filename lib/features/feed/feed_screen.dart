import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/features/profile/profile_friends.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:share_plus/share_plus.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_tab_title.dart';
import 'package:hazirol_mobile/features/feed/api_feed_view.dart';
import 'package:hazirol_mobile/features/feed/feed_people.dart';
import 'package:hazirol_mobile/features/feed/feed_question.dart';

part 'feed_stories.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  late Map<FeedPerson, ValueNotifier<bool>> following;
  bool local = false;
  bool unread = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final deps = AppScope.maybeOf(context);
    final user = deps?.authRepository.currentUser;
    if (user != null) {
      if (local) {
        for (final signal in following.values) {
          signal.dispose();
        }
        local = false;
      }
      following = {
        for (final p in FeedPerson.values) p: deps!.followStatus(user.id, p.id)
      };
    } else if (!local) {
      local = true;
      following = {for (final p in FeedPerson.values) p: ValueNotifier(false)};
    }
  }

  @override
  void dispose() {
    if (local) {
      for (final signal in following.values) {
        signal.dispose();
      }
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
    final social = AppScope.maybeOf(context)?.socialRepository;
    if (social != null) {
      return ApiFeedView(social: social);
    }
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
                            child: Semantics(
                              label: 'oxunmamış var',
                              child: Container(
                                  width: 11,
                                  height: 11,
                                  decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppColors.iziOrange,
                                      border: Border.all(
                                          color: p.canvas, width: 2))),
                            )),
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
                    const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                            'Nümunə lent · İzləmələr bu cihazda saxlanır.')),
                    _Stories(onFindFriends: () => showFriendSearch(context)),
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
  streak(FeedPerson.aysel, '32 dəq', null, 58, AppIconAssets.streakFlame),
  weeklyXp(FeedPerson.murad, '1 saat', null, 91, AppIconAssets.xpBolt),
  points(FeedPerson.nigar, '2 saat', null, 36, AppIconAssets.xpBolt),
  result(
      FeedPerson.omar,
      '3 saat',
      'Məntiq testində 5 sualın hamısına düzgün cavab verdi!',
      47,
      AppIconAssets.iziGoal);

  const _Post(this.author, this.time, this._message, this.likes, this.asset);
  final FeedPerson author;
  final String time;
  final String? _message;
  String get message => switch (this) {
        _Post.streak => '${author.streakDays} günlük seriyaya çatdı!',
        _Post.weeklyXp => 'Bu həftə ${author.weeklyTotal} XP topladı!',
        _Post.points => 'Bu gün ${author.week.last} XP qazandı!',
        _ => _message!,
      };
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
    final post = widget.post;
    final content = post == _Post.question
        ? '2x + 6 = 16 olarsa, x neçədir?'
        : '${post.author.name} · ${post.message}';
    showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (sheet) => SafeArea(
            child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  IziCloseHeader(
                      child: Text('Dostla paylaş',
                          textAlign: TextAlign.center,
                          style: Theme.of(sheet).textTheme.titleLarge)),
                  const SizedBox(height: 12),
                  Text(content, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  TactileButton(
                      label: 'Tətbiq seç',
                      icon: Icons.ios_share_rounded,
                      onPressed: () async {
                        final box = sheet.findRenderObject()! as RenderBox;
                        try {
                          await Share.share(
                              'İzi · Nümunə: $content\nhttps://hazirol.az',
                              sharePositionOrigin:
                                  box.localToGlobal(Offset.zero) & box.size);
                          if (sheet.mounted) Navigator.pop(sheet);
                        } catch (_) {
                          if (sheet.mounted) {
                            showIziNotice(
                                sheet, 'Paylaşmaq alınmadı. Yenidən cəhd et.');
                          }
                        }
                      }),
                ]))));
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
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 680),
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
                foregroundColor: liked
                    ? (p.brightness == Brightness.dark
                        ? AppColors.error
                        : const Color(0xFFC62828))
                    : p.ink,
                side: BorderSide(
                    color: liked
                        ? (p.brightness == Brightness.dark
                            ? AppColors.error
                            : const Color(0xFFC62828))
                        : p.border,
                    width: 2)),
            onPressed: () => setState(() => liked = !liked),
            icon: AnimatedSwitcher(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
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
