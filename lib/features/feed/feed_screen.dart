import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/features/feed/feed_reaction.dart';
import 'package:hazirol_mobile/features/feed/izi_like_burst.dart';
import 'package:hazirol_mobile/features/feed/question_image_card.dart';
import 'package:hazirol_mobile/features/feed/reaction_picker.dart';
import 'package:hazirol_mobile/features/profile/profile_friends.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_leaderboard_repository.dart';
import 'package:hazirol_mobile/features/feed/feed_friends.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_share.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_tab_title.dart';
import 'package:hazirol_mobile/features/feed/api_feed_view.dart';
import 'package:hazirol_mobile/features/feed/feed_people.dart';
import 'package:hazirol_mobile/features/feed/feed_question.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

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
    final wasUnread = unread;
    setState(() => unread = false);
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => FeedActivity(following: following, unread: wasUnread)));
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.maybeOf(context);
    final social = deps?.socialRepository;
    if (social != null) {
      return ApiFeedView(social: social);
    }
    final viewer = deps?.authRepository.currentUser;
    final signals = {
      for (final p in FeedPerson.values) p.id: following[p]!,
      if (viewer != null)
        for (final e in MockLeaderboardRepository.sampleCompetitors)
          e.id: deps!.followStatus(viewer.id, e.id),
    };
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
          bottom: false,
          child: Column(children: [
            Stack(alignment: Alignment.centerRight, children: [
              const Padding(
                  padding: EdgeInsets.only(right: 52),
                  child: IziTabTitle('Lent')),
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
                  addAutomaticKeepAlives: false,
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                            'Nümunə lent · İzləmələr bu cihazda saxlanır.')),
                    ListenableBuilder(
                      listenable: Listenable.merge(signals.values),
                      builder: (context, _) => FeedFriends(
                        people: [
                          for (final e
                              in MockLeaderboardRepository.sampleCompetitors)
                            if (signals[e.id]?.value == true)
                              SocialPerson(
                                userId: e.id,
                                displayName: e.name,
                                avatar: FeedPerson.values
                                    .where((p) => p.id == e.id)
                                    .firstOrNull
                                    ?.avatar,
                                isFollowing: true,
                              ),
                        ],
                        onProfile: (person) {
                          final match = FeedPerson.values
                              .where((p) => p.id == person.userId)
                              .firstOrNull;
                          if (match != null) {
                            openProfile(context, match, following[match]!);
                          } else {
                            showFriendSearch(context, openFollowing: true);
                          }
                        },
                      ),
                    ),
                    for (final post in _Post.values) ...[
                      Divider(
                        color: p.border,
                        height: 28,
                        thickness: 1.5,
                        indent: 16,
                        endIndent: 16,
                      ),
                      RepaintBoundary(
                        child: _PostCard(
                            post: post, following: following[post.author]!),
                      ),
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

class _PostCardState extends State<_PostCard> {
  FeedReaction? _reaction;
  int _bursts = 0;
  FeedReaction _burstReaction = FeedReaction.love;
  Offset _tap = Offset.zero;

  void _share() {
    final post = widget.post;
    final content = post == _Post.question
        ? FeedQuestion.prompt
        : '${post.author.name} · ${post.message}';
    showIziShare(
      context,
      heading: 'Dostla paylaş',
      title: content,
      squareCard: post == _Post.question
          ? const QuestionCardSurface(
              fixedWidth: 360,
              badgeText: 'Riyaziyyat · Orta',
              prompt: FeedQuestion.prompt,
              options: FeedQuestion.options,
            )
          : null,
      art: post == _Post.question
          ? null
          : Image.asset('assets/images/izi_map_read.png', height: 125),
      message: 'İzi · Nümunə: $content\nhttps://hazirol.az',
    );
  }

  void _triggerReaction(FeedReaction reaction, Offset pos) {
    setState(() {
      _reaction = reaction;
      _burstReaction = reaction;
      _tap = pos;
      _bursts++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final person = post.author;
    final p = context.palette;
    final theme = Theme.of(context).textTheme;
    final activeColor = _reaction?.inkFor(p.brightness) ?? p.ink;
    final borderColor = _reaction?.faceColor ?? p.border;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IziReactionRegion(
            currentReaction: _reaction,
            onDoubleTapLike: (pos) => _triggerReaction(FeedReaction.love, pos),
            onSelectReaction: _triggerReaction,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                    ]),
                  ),
                  const SizedBox(height: 12),
                  if (post == _Post.question) ...[
                    Text(post.message, style: theme.bodyMedium),
                    const SizedBox(height: 10),
                    const FeedQuestion(),
                  ] else
                    Row(children: [
                      Expanded(
                          child: Text(post.message, style: theme.titleMedium)),
                      const SizedBox(width: 12),
                      AppSvgIcon(post.asset!, size: 76),
                    ]),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  IziReactionRegion(
                    currentReaction: _reaction,
                    onSelectReaction: _triggerReaction,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: activeColor,
                          side: BorderSide(color: borderColor, width: 2)),
                      onPressed: () => setState(() => _reaction =
                          _reaction == null ? FeedReaction.love : null),
                      icon: AnimatedSwitcher(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        transitionBuilder: (child, animation) =>
                            ScaleTransition(scale: animation, child: child),
                        child: _reaction != null
                            ? Text(_reaction!.emoji,
                                key: ValueKey(_reaction),
                                style: const TextStyle(fontSize: AppFontSize.lg))
                            : Icon(Icons.favorite_border_rounded,
                                key: const ValueKey('none'),
                                semanticLabel: 'Bəyən'),
                      ),
                      label:
                          Text('${post.likes + (_reaction != null ? 1 : 0)}'),
                    ),
                  ),
                  ReactionSummaryPills(
                    reactions: FeedReaction.topReactions({
                      'LOVE': post.likes,
                      if (_reaction != null) _reaction!.apiCode: 1,
                      'CELEBRATE': 2,
                    }),
                  ),
                  IconButton.outlined(
                      tooltip: 'Paylaş',
                      onPressed: _share,
                      style: IconButton.styleFrom(
                          side: BorderSide(color: p.border, width: 2)),
                      icon: const Icon(Icons.ios_share_rounded, size: 20)),
                ]),
          ),
        ]),
        if (_bursts > 0)
          IziLikeBurst(
            burstId: _bursts,
            position: _tap,
            reaction: _burstReaction,
          ),
      ],
    );
  }
}
