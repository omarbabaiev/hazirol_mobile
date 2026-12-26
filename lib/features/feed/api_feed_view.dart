import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_refresh_scroll_view.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_tab_title.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_option_card.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'package:hazirol_mobile/features/profile/profile_friends.dart';

String _formatRelativeTime(DateTime? dt) {
  if (dt == null) return '';
  final diff = DateTime.now().difference(dt);
  if (diff.inMinutes < 1) return 'İndi';
  if (diff.inMinutes < 60) return '${diff.inMinutes} dəq əvvəl';
  if (diff.inHours < 24) return '${diff.inHours} saat əvvəl';
  return '${diff.inDays} gün əvvəl';
}

Widget _personAvatar(
  BuildContext context,
  SocialPerson person, {
  double size = 44,
}) {
  final colors = [
    AppColors.info,
    AppColors.iziOrange,
    AppColors.secondary,
    AppColors.premium,
  ];
  final color = colors[person.userId.hashCode.abs() % colors.length];
  return MemberAvatar(
    userId: person.userId,
    initials: person.initials,
    fallbackColor:
        Color.alphaBlend(color.withValues(alpha: .22), context.palette.canvas),
    fallbackTextColor: context.palette.ink,
    size: size,
    avatar: person.avatar,
    photoFileId: person.photoFileId,
  );
}

Future<void> openPublicUserProfile(
  BuildContext context,
  ApiSocialRepository social,
  SocialPerson person,
) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => _PublicProfileScreen(social: social, initial: person),
    ),
  );
}

class ApiFeedView extends StatefulWidget {
  const ApiFeedView({super.key, required this.social});
  final ApiSocialRepository social;

  @override
  State<ApiFeedView> createState() => _ApiFeedViewState();
}

class _ApiFeedViewState extends State<ApiFeedView> {
  final List<SocialPost> _posts = [];
  List<SocialStoryGroup> _stories = const [];
  String? _nextCursor;
  int _unreadCount = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = _posts.isEmpty;
      _error = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        widget.social.getFeed(size: 20),
        widget.social.getStories().catchError((Object _) => const <SocialStoryGroup>[]),
        widget.social.getActivity(size: 1).catchError(
              (Object _) => const SocialActivityFeed(unreadCount: 0, items: []),
            ),
      ]);
      if (!mounted) return;
      final page = results[0] as SocialFeedPage;
      final stories = results[1] as List<SocialStoryGroup>;
      final activity = results[2] as SocialActivityFeed;
      setState(() {
        _posts
          ..clear()
          ..addAll(page.items);
        _nextCursor = page.nextCursor;
        _stories = stories;
        _unreadCount = activity.unreadCount;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Lent yüklənmədi. İnternet bağlantısını yoxla.';
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    final cursor = _nextCursor;
    if (_loadingMore || cursor == null || cursor.isEmpty) return;
    setState(() => _loadingMore = true);
    try {
      final page = await widget.social.getFeed(cursor: cursor, size: 20);
      if (!mounted) return;
      setState(() {
        _posts.addAll(page.items);
        _nextCursor = page.nextCursor;
      });
    } catch (_) {}
    if (mounted) setState(() => _loadingMore = false);
  }

  Future<void> _toggleKudos(int index) async {
    final post = _posts[index];
    try {
      final updated = await widget.social.toggleKudos(post.id);
      if (!mounted) return;
      setState(() {
        _posts[index] = post.copyWith(
          kudosByMe: updated.kudosByMe,
          kudosCount: updated.kudosCount,
        );
      });
    } on ApiException catch (e) {
      if (mounted) showIziNotice(context, e.message);
    } catch (_) {
      if (mounted) showIziNotice(context, 'Əməliyyat alınmadı.');
    }
  }

  Future<void> _openActivity() async {
    setState(() => _unreadCount = 0);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _ApiActivityScreen(social: widget.social),
      ),
    );
  }

  void _openStory(SocialStoryGroup group) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _ApiStoryViewer(
          group: group,
          social: widget.social,
          onAllSeen: _loadAll,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Stack(
              alignment: Alignment.centerRight,
              children: [
                const Padding(
                  padding: EdgeInsets.only(right: 52),
                  child: IziTabTitle('Xəbər lenti'),
                ),
                Positioned(
                  right: 9,
                  bottom: -2,
                  child: IconButton(
                    tooltip: 'Bildirişlər',
                    onPressed: _openActivity,
                    icon: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        AppSvgIcon(
                          AppIconAssets.feedBell,
                          size: 27,
                          color: p.ink,
                          blendMode: BlendMode.srcIn,
                        ),
                        if (_unreadCount > 0)
                          Positioned(
                            right: -1,
                            top: 0,
                            child: Semantics(
                              label: '$_unreadCount oxunmamış',
                              child: Container(
                                width: 11,
                                height: 11,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.iziOrange,
                                  border: Border.all(color: p.canvas, width: 2),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: IziRefreshScrollView.single(
                    onRefresh: _loadAll,
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                          child: Row(
                            children: [
                              for (final group in _stories)
                                SizedBox(
                                  width: 80,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(20),
                                    onTap: () => _openStory(group),
                                    child: Column(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(3.5),
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: group.allSeen
                                                ? p.border
                                                : null,
                                            gradient: group.allSeen
                                                ? null
                                                : const LinearGradient(
                                                    begin: Alignment.bottomLeft,
                                                    end: Alignment.topRight,
                                                    colors: [
                                                      AppColors.primary,
                                                      AppColors.iziOrange,
                                                      Color(0xffFA5286),
                                                    ],
                                                  ),
                                          ),
                                          child: CircleAvatar(
                                            radius: 30,
                                            backgroundColor: p.canvas,
                                            child: _personAvatar(
                                              context,
                                              group.author,
                                              size: 54,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          group.author.displayName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelMedium
                                              ?.copyWith(
                                                  fontWeight: FontWeight.w500),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              SizedBox(
                                width: 80,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () => showFriendSearch(context),
                                  child: Column(
                                    children: [
                                      CircleAvatar(
                                        radius: 33.5,
                                        backgroundColor: p.surfaceElevated,
                                        child: Icon(
                                          Icons.person_add_alt_1_rounded,
                                          color: p.ink,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Dost tap',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelMedium
                                            ?.copyWith(
                                                fontWeight: FontWeight.w500),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_loading)
                          const IziFeedSkeleton()
                        else if (_error != null && _posts.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              children: [
                                Text(_error!, textAlign: TextAlign.center),
                                const SizedBox(height: 12),
                                TactileButton(
                                  label: 'Yenidən cəhd et',
                                  isExpanded: false,
                                  onPressed: _loadAll,
                                ),
                              ],
                            ),
                          )
                        else if (_posts.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              children: [
                                Image.asset('assets/images/izi_wink.png',
                                    height: 92),
                                const SizedBox(height: 12),
                                Text(
                                  'Hələ paylaşım yoxdur. Dostlarını izləyib yenilikləri burada gör!',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          )
                        else ...[
                          for (var i = 0; i < _posts.length; i++) ...[
                            Divider(
                                color: p.border, height: 16, thickness: 1.5),
                            _ApiPostCard(
                              post: _posts[i],
                              social: widget.social,
                              onKudos: () => _toggleKudos(i),
                              onAnswered: (updatedDaily) {
                                if (!mounted) return;
                                setState(() {
                                  _posts[i] = _posts[i]
                                      .copyWith(dailyQuestion: updatedDaily);
                                });
                              },
                            ),
                          ],
                          if (_nextCursor != null)
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: TactileButton(
                                label: _loadingMore
                                    ? 'Yüklənir...'
                                    : 'Daha çox göstər',
                                variant: TactileButtonVariant.neutral,
                                onPressed: _loadingMore ? null : _loadMore,
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ApiPostCard extends StatelessWidget {
  const _ApiPostCard({
    required this.post,
    required this.social,
    required this.onKudos,
    required this.onAnswered,
  });

  final SocialPost post;
  final ApiSocialRepository social;
  final VoidCallback onKudos;
  final ValueChanged<SocialDailyQuestion> onAnswered;

  String get _iconAsset => switch (post.type) {
        'STREAK_MILESTONE' => AppIconAssets.streakFlame,
        'WEEKLY_XP' => AppIconAssets.xpBolt,
        'LEAGUE_PROMOTION' => AppIconAssets.navLeaderboardActive,
        'MEDAL_EARNED' => AppIconAssets.crown,
        _ => AppIconAssets.iziGoal,
      };

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context).textTheme;
    final daily = post.dailyQuestion;
    final likeColor = p.brightness == Brightness.dark
        ? AppColors.error
        : const Color(0xFFC62828);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: post.author.userId.isEmpty
                ? null
                : () => openPublicUserProfile(context, social, post.author),
            child: Row(
              children: [
                _personAvatar(context, post.author),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(post.author.displayName, style: theme.titleMedium),
                      Text(
                        _formatRelativeTime(post.createdAt),
                        style: theme.bodySmall?.copyWith(color: p.muted),
                      ),
                    ],
                  ),
                ),
                if (post.author.userId.isNotEmpty)
                  const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (daily != null) ...[
            Text(post.title, style: theme.bodyMedium),
            const SizedBox(height: 8),
            _ApiDailyQuestionBox(
              postId: post.id,
              question: daily,
              social: social,
              onAnswered: onAnswered,
            ),
          ] else
            Row(
              children: [
                Expanded(child: Text(post.title, style: theme.titleMedium)),
                const SizedBox(width: 12),
                AppSvgIcon(_iconAsset, size: 68),
              ],
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: post.kudosByMe ? likeColor : p.ink,
              side: BorderSide(
                color: post.kudosByMe ? likeColor : p.border,
                width: 2,
              ),
            ),
            onPressed: onKudos,
            icon: Icon(
              post.kudosByMe
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              semanticLabel: post.kudosByMe ? 'Bəyənməni sil' : 'Bəyən',
            ),
            label: Text('${post.kudosCount}'),
          ),
        ],
      ),
    );
  }
}

class _ApiDailyQuestionBox extends StatefulWidget {
  const _ApiDailyQuestionBox({
    required this.postId,
    required this.question,
    required this.social,
    required this.onAnswered,
  });

  final String postId;
  final SocialDailyQuestion question;
  final ApiSocialRepository social;
  final ValueChanged<SocialDailyQuestion> onAnswered;

  @override
  State<_ApiDailyQuestionBox> createState() => _ApiDailyQuestionBoxState();
}

class _ApiDailyQuestionBoxState extends State<_ApiDailyQuestionBox> {
  String? _selected;
  bool _busy = false;

  Future<void> _submit() async {
    final choice = _selected;
    if (_busy || choice == null || widget.question.answered) return;
    setState(() => _busy = true);
    try {
      final result =
          await widget.social.answerDailyQuestion(widget.postId, choice);
      if (!mounted) return;
      widget.onAnswered(result);
      final deps = AppScope.maybeOf(context);
      if (result.earnedXp > 0 && deps != null) {
        final auth = deps.authRepository;
        if (auth is ApiAuthRepository) {
          await auth.refreshGamificationSnapshot();
        } else {
          await auth.awardLocalXp(result.earnedXp);
        }
      }
    } on ApiException catch (e) {
      if (mounted) showIziNotice(context, e.message);
    } catch (_) {
      if (mounted) showIziNotice(context, 'Cavab göndərilmədi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  OptionCardState _stateFor(SocialDailyOption opt) {
    final q = widget.question;
    if (q.answered) {
      if (q.correctLabel == opt.label) return OptionCardState.correct;
      if (q.selectedLabel == opt.label && q.correct == false) {
        return OptionCardState.incorrect;
      }
      return OptionCardState.dimmed;
    }
    return _selected == opt.label
        ? OptionCardState.selected
        : OptionCardState.idle;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final q = widget.question;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.questionBackground,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            q.text,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: p.questionInk,
                  fontWeight: FontWeight.w500,
                ),
          ),
        ),
        for (final opt in q.options)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TactileOptionCard(
              labelId: opt.label,
              text: opt.text,
              state: _stateFor(opt),
              selected: _selected == opt.label || q.selectedLabel == opt.label,
              onTap: q.answered || _busy
                  ? null
                  : () => setState(() => _selected = opt.label),
            ),
          ),
        const SizedBox(height: 12),
        if (!q.answered)
          TactileButton(
            label: _busy ? 'Yoxlanır...' : 'Yoxla (+${q.bonusXp} XP)',
            onPressed: _selected == null || _busy ? null : _submit,
          )
        else
          Semantics(
            container: true,
            liveRegion: true,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: q.correct == true ? p.successTint : p.errorTint,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    q.correct == true
                        ? 'Əla, düzdür!${q.earnedXp > 0 ? ' (+${q.earnedXp} XP)' : ''}'
                        : 'Doğru cavab: ${q.correctLabel ?? ''}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (q.explanation?.isNotEmpty == true) ...[
                    const SizedBox(height: 4),
                    Text(q.explanation!),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ApiStoryViewer extends StatefulWidget {
  const _ApiStoryViewer({
    required this.group,
    required this.social,
    required this.onAllSeen,
  });

  final SocialStoryGroup group;
  final ApiSocialRepository social;
  final VoidCallback onAllSeen;

  @override
  State<_ApiStoryViewer> createState() => _ApiStoryViewerState();
}

class _ApiStoryViewerState extends State<_ApiStoryViewer> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _markSeen(0);
  }

  void _markSeen(int i) {
    if (i < 0 || i >= widget.group.stories.length) return;
    final item = widget.group.stories[i];
    if (!item.seen) {
      widget.social.markStorySeen(item.id).catchError((Object _) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final stories = widget.group.stories;
    if (stories.isEmpty) {
      return Scaffold(
        backgroundColor: p.canvas,
        appBar: AppBar(leading: const IziCloseButton()),
      );
    }
    final story = stories[_index];
    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: Column(
          children: [
            ListTile(
              leading: IziCloseButton(
                onPressed: () {
                  widget.onAllSeen();
                  Navigator.of(context).pop();
                },
              ),
              title: Text(widget.group.author.displayName),
              subtitle: Text(_formatRelativeTime(story.createdAt)),
              trailing: _personAvatar(context, widget.group.author, size: 40),
            ),
            Expanded(
              child: GestureDetector(
                onTap: () {
                  if (_index + 1 < stories.length) {
                    setState(() => _index++);
                    _markSeen(_index);
                  } else {
                    widget.onAllSeen();
                    Navigator.of(context).pop();
                  }
                },
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.all(20),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: p.surfaceElevated,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const AppSvgIcon(AppIconAssets.streakFlame, size: 120),
                      const SizedBox(height: 24),
                      Text(
                        story.title,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ApiActivityScreen extends StatefulWidget {
  const _ApiActivityScreen({required this.social});
  final ApiSocialRepository social;

  @override
  State<_ApiActivityScreen> createState() => _ApiActivityScreenState();
}

class _ApiActivityScreenState extends State<_ApiActivityScreen> {
  List<SocialActivityItem> _items = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final feed = await widget.social.getActivity(size: 50);
      await widget.social.markActivityRead().catchError((Object _) {});
      if (!mounted) return;
      setState(() {
        _items = feed.items;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(title: const Text('Bildirişlər'), centerTitle: true),
      body: _loading
          ? const IziListSkeleton(
              rows: 6,
              padding: EdgeInsets.all(16),
            )
          : _items.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset('assets/images/izi_wink.png', height: 82),
                      const SizedBox(height: 10),
                      const Text('Hələ yeni bildiriş yoxdur.'),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final item = _items[i];
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: item.read ? p.border : AppColors.iziOrange,
                          width: 1.5,
                        ),
                      ),
                      tileColor: p.surface,
                      leading: item.actor != null
                          ? _personAvatar(context, item.actor!, size: 42)
                          : const AppSvgIcon(AppIconAssets.crown, size: 36),
                      title: Text(item.title),
                      subtitle: Text(_formatRelativeTime(item.createdAt)),
                      onTap: item.actor == null
                          ? null
                          : () => openPublicUserProfile(
                                context,
                                widget.social,
                                item.actor!,
                              ),
                    );
                  },
                ),
    );
  }
}

class _PublicProfileScreen extends StatefulWidget {
  const _PublicProfileScreen({required this.social, required this.initial});
  final ApiSocialRepository social;
  final SocialPerson initial;

  @override
  State<_PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<_PublicProfileScreen> {
  PublicUserProfile? _profile;
  bool _following = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _following = widget.initial.isFollowing;
    _load();
  }

  Future<void> _load() async {
    try {
      final profile = await widget.social.getPublicProfile(widget.initial.userId);
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _following = profile.isFollowing;
      });
    } catch (_) {}
  }

  Future<void> _toggleFollow() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final res = _following
          ? await widget.social.unfollow(widget.initial.userId)
          : await widget.social.follow(widget.initial.userId);
      if (!mounted) return;
      setState(() => _following = res.isFollowing);
    } on ApiException catch (e) {
      if (mounted) showIziNotice(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context).textTheme;
    final profile = _profile;
    final name = profile?.displayName ?? widget.initial.displayName;
    final xp = profile?.totalXp ?? widget.initial.totalXp;
    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        leading: const IziCloseButton(tooltip: 'Profili bağla'),
        title: const Text('Profil'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: p.surfaceElevated,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                _personAvatar(context, widget.initial, size: 96),
                const SizedBox(height: 12),
                Text(name, style: theme.headlineSmall),
                if (profile?.rankLabel?.isNotEmpty == true)
                  Text(profile!.rankLabel!,
                      style: theme.bodyMedium?.copyWith(color: p.muted)),
                const SizedBox(height: 16),
                TactileButton(
                  label: _following ? 'İzləyirsən' : 'İzlə',
                  icon: _following ? Icons.check : Icons.person_add_alt_1,
                  variant: _following
                      ? TactileButtonVariant.neutral
                      : TactileButtonVariant.primary,
                  onPressed: _busy ? null : _toggleFollow,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: _StatBox(label: 'XP', value: '$xp')),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBox(
                  label: 'Seriya',
                  value: '${profile?.currentStreak ?? 0}',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBox(
                  label: 'Test',
                  value: '${profile?.testsCompleted ?? 0}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border, width: 1.5),
      ),
      child: Column(
        children: [
          Text(value, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(color: p.muted)),
        ],
      ),
    );
  }
}
