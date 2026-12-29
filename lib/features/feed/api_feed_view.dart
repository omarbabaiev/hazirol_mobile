import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/core/design_system/widgets/network_image_view.dart';
import 'package:hazirol_mobile/features/feed/social_stories.dart';
import 'package:hazirol_mobile/features/feed/social_controls.dart';
import 'dart:async';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/app_logger.dart';

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_refresh_scroll_view.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_tab_title.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_option_card.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/api/api_progress_repository.dart';
import 'package:hazirol_mobile/data/api/api_reward_repository.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/features/feed/izi_like_burst.dart';
import 'package:hazirol_mobile/features/feed/activity_view.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'package:hazirol_mobile/features/profile/profile_friends.dart';
import 'package:hazirol_mobile/features/profile/public_profile_screen.dart';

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
      builder: (_) => PublicProfileScreen(social: social, initial: person),
    ),
  );
}

class ApiFeedView extends StatefulWidget {
  const ApiFeedView({super.key, required this.social});
  final ApiSocialRepository social;

  @override
  State<ApiFeedView> createState() => _ApiFeedViewState();
}

class _ApiFeedViewState extends State<ApiFeedView> with WidgetsBindingObserver {
  final _posts = <SocialPost>[];
  final _usedCursors = <String>{};
  final _kudosBusy = <String>{};
  final _kudosDesired = <String, bool>{};
  final _uncertain = <String>{};
  final _submitting = <(String, String)>{};
  final _scroll = ScrollController();
  List<SocialStoryGroup> _stories = const [];
  String? _nextCursor;
  int _unreadCount = 0, _generation = 0, _storyRequest = 0, _badgeRequest = 0;
  bool _loading = true,
      _loadingMore = false,
      _refreshing = false,
      _active = false;
  String? _error;
  bool _pageError = false;
  String? _target;
  ValueNotifier<int>? _revision;
  // Track local changes while an older GET is in flight.
  final _updatedLikes = <String>{};
  final _updatedAnswers = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final deps = AppScope.maybeOf(context);
    final id = deps?.authRepository.currentUser?.id;
    if (deps != null && id != null) {
      widget.social.bindViewer(deps.profileStore, id);
    }
    if (_revision != widget.social.socialRevision) {
      _revision?.removeListener(_socialChanged);
      _revision = widget.social.socialRevision..addListener(_socialChanged);
    }
    final tab = AppShellScope.maybeOf(context);
    final visible =
        tab == null || tab.selectedId == null || tab.selectedId == 'feed';
    if (visible && !_active) _resumeFeed();
    _active = visible;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _active) _resumeFeed();
  }

  bool _dirty = false;
  void _resumeFeed() {
    // Avoid dropping older pages and the reader’s scroll position on tab return.
    if (!_dirty &&
        _posts.isNotEmpty &&
        (_target != null || (_scroll.hasClients && _scroll.offset > 0))) {
      unawaited(_loadStories());
      unawaited(_loadBadge());
      unawaited(_checkForNewPosts());
      return;
    }
    _loadAll();
  }

  bool _newPosts = false;
  Future<void> _checkForNewPosts() async {
    final request = _generation;
    try {
      final page = await widget.social.getFeed();
      if (!mounted || request != _generation || _posts.isEmpty) return;
      final visible =
          page.items.where((p) => !widget.social.hidesPosts(p.author.userId));
      if (visible.isEmpty || visible.first.id != _posts.first.id) {
        setState(() => _newPosts = true);
      }
    } catch (e) {
      logIgnoredError('feed.check', e);
    }
  }

  void _returnToList() {
    setState(() => _target = null);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _revision?.removeListener(_socialChanged);
    _scroll.dispose();
    super.dispose();
  }

  void _socialChanged() {
    if (!mounted) return;
    _posts.removeWhere((p) => widget.social.hidesPosts(p.author.userId));
    _stories = _stories
        .where((g) => !widget.social.hidesPosts(g.author.userId))
        .toList();
    _generation++;
    _storyRequest++;
    _badgeRequest++;
    _dirty = true;
    if (_active) _loadAll();
  }

  Future<void> _loadStories() async {
    final request = ++_storyRequest;
    try {
      final groups = await widget.social.getStories();
      if (!mounted || request != _storyRequest) return;
      setState(() => _stories = groups
          .where((g) =>
              g.stories.isNotEmpty &&
              !widget.social.hidesPosts(g.author.userId))
          .toList());
    } catch (e) {
      logIgnoredError('feed.stories', e);
    }
  }

  Future<void> _loadBadge() async {
    final request = ++_badgeRequest;
    try {
      final feed = await widget.social.getActivity(size: 1);
      if (mounted && request == _badgeRequest) {
        setState(() => _unreadCount = feed.unreadCount);
      }
    } catch (e) {
      logIgnoredError('feed.badge', e);
    }
  }

  void _merge(SocialFeedPage page, {required bool append}) {
    final current = {for (final p in _posts) p.id: p};
    final merged = <String, SocialPost>{if (append) ...current};
    for (var post in page.items) {
      if (post.id.isEmpty ||
          merged.containsKey(post.id) ||
          widget.social.hidesPosts(post.author.userId)) {
        continue;
      }
      final old = current[post.id];
      if (old != null) {
        if (_updatedLikes.contains(post.id) || _kudosBusy.contains(post.id)) {
          post = post.copyWith(
              kudosCount: old.kudosCount, kudosByMe: old.kudosByMe);
        }
        if (_updatedAnswers.contains(post.id) &&
            old.dailyQuestion?.questionId == post.dailyQuestion?.questionId) {
          post = post.copyWith(dailyQuestion: old.dailyQuestion);
        }
      }
      merged[post.id] = post;
    }
    _posts
      ..clear()
      ..addAll(merged.values);
    final cursor = page.nextCursor;
    _nextCursor =
        cursor == null || cursor.trim().isEmpty || _usedCursors.contains(cursor)
            ? null
            : cursor;
  }

  Future<void> _loadAll() async {
    final request = ++_generation;
    _usedCursors.clear();
    _updatedLikes.clear();
    _updatedAnswers.clear();
    setState(() {
      _loading = _posts.isEmpty;
      _refreshing = true;
      _loadingMore = false;
      _error = null;
      _pageError = false;
    });
    unawaited(_loadStories());
    unawaited(_loadBadge());
    try {
      final page = await widget.social.getFeed();
      if (!mounted || request != _generation) return;
      _merge(page, append: false);
      _uncertain.clear();
      _newPosts = false;
      _dirty = false;
    } catch (e) {
      if (!mounted || request != _generation) return;
      _error =
          e is ApiException ? e.message : 'Lent yenilənmədi. Bağlantını yoxla.';
    } finally {
      if (mounted && request == _generation) {
        setState(() {
          _loading = false;
          _refreshing = false;
        });
      }
    }
  }

  Future<void> _loadMore() async {
    final cursor = _nextCursor;
    final request = _generation;
    if (_refreshing || _loadingMore || cursor == null) return;
    setState(() {
      _loadingMore = true;
      _error = null;
      _pageError = false;
    });
    try {
      final page = await widget.social.getFeed(cursor: cursor);
      if (!mounted || request != _generation || cursor != _nextCursor) return;
      _usedCursors.add(cursor);
      _merge(page, append: true);
    } catch (_) {
      if (mounted && request == _generation) {
        _pageError = true;
        _error = 'Növbəti paylaşımlar yüklənmədi.';
      }
    } finally {
      if (mounted && request == _generation) {
        setState(() => _loadingMore = false);
      }
    }
  }

  void _toggleKudos(SocialPost post, {bool onlyLike = false}) {
    if (_uncertain.contains(post.id)) return;
    final index = _posts.indexWhere((p) => p.id == post.id);
    if (index < 0) return;
    final current = _posts[index];
    if (onlyLike && current.kudosByMe) return;

    final desired = onlyLike ? true : !current.kudosByMe;
    final nextCount =
        (current.kudosCount + (desired ? 1 : -1)).clamp(0, 1 << 30);
    setState(() {
      _updatedLikes.add(post.id);
      _posts[index] = current.copyWith(
        kudosByMe: desired,
        kudosCount: nextCount,
      );
    });

    _kudosDesired[post.id] = desired;
    if (_kudosBusy.add(post.id)) {
      unawaited(_syncKudos(
        post.id,
        baselineLiked: current.kudosByMe,
        baselineCount: current.kudosCount,
      ));
    }
  }

  Future<void> _syncKudos(
    String postId, {
    required bool baselineLiked,
    required int baselineCount,
  }) async {
    var serverLiked = baselineLiked;
    var serverCount = baselineCount;
    try {
      while (mounted) {
        final desired = _kudosDesired[postId];
        if (desired == null || desired == serverLiked) break;
        final updated = await widget.social.toggleKudos(postId);
        serverLiked = updated.kudosByMe;
        serverCount = updated.kudosCount;
        if (!mounted) return;
        if (_kudosDesired[postId] == serverLiked) {
          final i = _posts.indexWhere((p) => p.id == postId);
          if (i >= 0) {
            setState(() {
              _updatedLikes.add(postId);
              _posts[i] = _posts[i].copyWith(
                kudosByMe: serverLiked,
                kudosCount: serverCount,
              );
            });
          }
          break;
        }
      }
    } catch (e) {
      if (mounted) {
        final i = _posts.indexWhere((p) => p.id == postId);
        if (i >= 0) {
          setState(() {
            _posts[i] = _posts[i].copyWith(
              kudosByMe: serverLiked,
              kudosCount: serverCount,
            );
          });
        }
        showIziNotice(context,
            e is ApiException ? e.message : 'Əməliyyat təsdiqlənmədi.');
        // A toggle is not idempotent. Reconcile by reading, never replay.
        if (e is! ApiException ||
            e.isConnectionError ||
            (e.status ?? 500) >= 500) {
          _uncertain.add(postId);
          await _loadAll();
        }
      }
    } finally {
      _kudosDesired.remove(postId);
      _kudosBusy.remove(postId);
    }
  }

  Future<void> _answer(SocialPost post, String label) async {
    final q = post.dailyQuestion!;
    final key = (post.id, q.questionId);
    if (_uncertain.contains(post.id) ||
        q.answered ||
        !q.valid ||
        !q.options.any((o) => o.label == label) ||
        !_submitting.add(key)) {
      return;
    }
    setState(() {});
    final deps = AppScope.maybeOf(context);
    final owner = deps?.authRepository.currentUser?.id;
    try {
      final result = await widget.social.answerDailyQuestion(post.id, label);
      if (result.questionId != q.questionId || !result.answered) {
        throw const FormatException();
      }
      if (deps != null &&
          owner != null &&
          owner == deps.authRepository.currentUser?.id) {
        unawaited(_syncRewards(deps, result)
            .catchError((Object e) => logIgnoredError('feed.sync', e)));
      }
      if (!mounted) return;
      final i = _posts.indexWhere((p) =>
          p.id == post.id && p.dailyQuestion?.questionId == q.questionId);
      if (i >= 0) {
        _updatedAnswers.add(post.id);
        _posts[i] = _posts[i].copyWith(dailyQuestion: result);
      }
    } catch (e) {
      if (mounted) {
        showIziNotice(
            context,
            e is ApiException
                ? e.message
                : 'Cavab təsdiqlənmədi. Lent yenilənir.');
        _uncertain.add(post.id);
        await _loadAll();
      }
    } finally {
      _submitting.remove(key);
      if (mounted) setState(() {});
    }
  }

  Future<void> _syncRewards(
      AppDependencies deps, SocialDailyQuestion result) async {
    final auth = deps.authRepository;
    final progress = deps.progressRepository;
    await Future.wait([
      if (result.earnedXp > 0)
        if (auth is ApiAuthRepository)
          auth.refreshGamificationSnapshot()
        else
          auth.awardLocalXp(result.earnedXp),
      if (progress is ApiProgressRepository) progress.refreshDailySolved(),
      if (deps.rewards is ApiRewardRepository) deps.rewards.refreshDiamonds(),
    ]);
  }

  Future<void> _openActivity() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => ApiActivityScreen(
              social: widget.social,
              avatar: (actor) => _personAvatar(context, actor, size: 50),
              openProfile: (actor) =>
                  openPublicUserProfile(context, widget.social, actor),
              onPost: _findPost,
              onRead: () {
                if (mounted) {
                  setState(() {
                    _badgeRequest++;
                    _unreadCount = 0;
                  });
                }
              },
            )));
  }

  Future<void> _findPost(String id) async {
    if (!mounted) return;
    final continuing = _target == id;
    setState(() => _target = id);
    if (_scroll.hasClients) _scroll.jumpTo(0);
    if (!continuing && !_posts.any((p) => p.id == id)) {
      await _loadAll();
    }
    if (!mounted || _target != id) return;
    final request = _generation;
    // Scan in small batches until the backend exposes a direct lookup.
    for (var i = 0;
        i < 3 &&
            mounted &&
            request == _generation &&
            _target == id &&
            _nextCursor != null &&
            (_error == null || (_pageError && i == 0)) &&
            !_posts.any((p) => p.id == id);
        i++) {
      await _loadMore();
    }
  }

  Future<void> _openStory(SocialStoryGroup group) async {
    await showSocialStories(context, widget.social, group);
    if (mounted) await _loadStories();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final shown = _target == null
        ? _posts
        : _posts.where((p) => p.id == _target).toList();
    return PopScope(
        canPop: !_active || _target == null,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop && _active && _target != null) _returnToList();
        },
        child: Scaffold(
          backgroundColor: p.canvas,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Stack(
                  alignment: Alignment.centerRight,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(right: 104),
                      child: IziTabTitle('Lent', scaleDown: true),
                    ),
                    if (AppScope.maybeOf(context)?.authRepository.currentUser !=
                        null)
                      Positioned(
                          right: 55,
                          bottom: -2,
                          child: IconButton(
                              tooltip: 'Lent ayarları',
                              icon: const Icon(Icons.tune_rounded),
                              onPressed: () =>
                                  showSocialControls(context, widget.social))),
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
                                      border:
                                          Border.all(color: p.canvas, width: 2),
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
                if (_newPosts && _target == null)
                  TextButton.icon(
                      icon: const Icon(Icons.arrow_upward),
                      label: const Text('Lenti yenilə'),
                      onPressed: () {
                        _returnToList();
                        _loadAll();
                      }),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: IziRefreshScrollView(
                        controller: _scroll,
                        onRefresh: _loadAll,
                        slivers: [
                          if (_loading)
                            const SliverToBoxAdapter(child: IziFeedSkeleton())
                          else ...[
                            if (_target == null)
                              SliverToBoxAdapter(child: _storyStrip(context)),
                            if (_target != null)
                              SliverToBoxAdapter(
                                  child: ListTile(
                                title: const Text('Bildirişdəki paylaşım'),
                                trailing: IconButton(
                                    tooltip: 'Lentə qayıt',
                                    icon: const Icon(Icons.close),
                                    onPressed: _returnToList),
                              )),
                            if (shown.isEmpty &&
                                !_loadingMore &&
                                _error == null)
                              SliverToBoxAdapter(
                                  child: Padding(
                                      padding: const EdgeInsets.all(28),
                                      child: Column(children: [
                                        Image.asset(
                                            'assets/images/izi_wink.png',
                                            height: 92),
                                        const SizedBox(height: 12),
                                        Text(
                                            _target == null
                                                ? 'Hələ paylaşım yoxdur. Dostlarını izləyib yenilikləri burada gör!'
                                                : _nextCursor == null
                                                    ? 'Paylaşım silinib və ya artıq əlçatan deyil.'
                                                    : 'Paylaşım daha əvvəlki səhifədə ola bilər.',
                                            textAlign: TextAlign.center),
                                      ]))),
                            SliverList.builder(
                                itemCount: shown.length,
                                findChildIndexCallback: (key) {
                                  final index = shown
                                      .indexWhere((p) => ValueKey(p.id) == key);
                                  return index < 0 ? null : index;
                                },
                                itemBuilder: (context, i) {
                                  final post = shown[i];
                                  return Column(
                                      key: ValueKey(post.id),
                                      children: [
                                        Divider(
                                            color: p.border,
                                            height: 16,
                                            thickness: 1.5),
                                        _ApiPostCard(
                                          post: post,
                                          social: widget.social,
                                          onKudos: _uncertain.contains(post.id)
                                              ? null
                                              : () => _toggleKudos(post),
                                          onDoubleTapLike:
                                              _uncertain.contains(post.id)
                                                  ? null
                                                  : () => _toggleKudos(post,
                                                      onlyLike: true),
                                          busy: _submitting.contains((
                                            post.id,
                                            post.dailyQuestion?.questionId
                                          )),
                                          onAnswer: (label) =>
                                              _answer(post, label),
                                          onRefresh: _loadAll,
                                        )
                                      ]);
                                }),
                            if (_error != null)
                              SliverToBoxAdapter(
                                  child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Text(_error!,
                                          textAlign: TextAlign.center))),
                            if (_loadingMore)
                              const SliverToBoxAdapter(
                                  child: IziFeedSkeleton(
                                      includeStories: false, posts: 1))
                            else if (!_refreshing &&
                                (_error != null ||
                                    (_nextCursor != null &&
                                        (_target == null || shown.isEmpty))))
                              SliverToBoxAdapter(
                                  child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: TactileButton(
                                        label: _error != null
                                            ? 'Yenidən cəhd et'
                                            : _target != null
                                                ? 'Axtarmağa davam et'
                                                : 'Daha çox göstər',
                                        variant: TactileButtonVariant.neutral,
                                        onPressed: _error != null && !_pageError
                                            ? _loadAll
                                            : _target != null
                                                ? () => _findPost(_target!)
                                                : _loadMore,
                                      ))),
                          ],
                          const SliverToBoxAdapter(child: SizedBox(height: 24)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ));
  }

  Widget _storyStrip(BuildContext context) {
    final p = context.palette;
    return SingleChildScrollView(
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
                        color: group.allSeen ? p.border : null,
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
                      semanticsLabel:
                          '${group.author.displayName}, ${group.allSeen ? "baxılıb" : "yeni hekayə"}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .labelMedium
                          ?.copyWith(fontWeight: FontWeight.w500),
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
                        ?.copyWith(fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ApiPostCard extends StatefulWidget {
  const _ApiPostCard({
    required this.post,
    required this.social,
    required this.onKudos,
    required this.onDoubleTapLike,
    required this.onAnswer,
    required this.busy,
    required this.onRefresh,
  });

  final SocialPost post;
  final ApiSocialRepository social;
  final VoidCallback? onKudos;
  final VoidCallback? onDoubleTapLike;
  final ValueChanged<String> onAnswer;
  final bool busy;
  final VoidCallback onRefresh;

  @override
  State<_ApiPostCard> createState() => _ApiPostCardState();
}

class _ApiPostCardState extends State<_ApiPostCard> {
  int _bursts = 0;
  Offset _tap = Offset.zero;

  String get _iconAsset => switch (widget.post.type) {
        'STREAK_MILESTONE' => AppIconAssets.streakFlame,
        'WEEKLY_XP' => AppIconAssets.xpBolt,
        'LEAGUE_PROMOTION' => AppIconAssets.navLeaderboardActive,
        'PERFECT_QUIZ' => AppIconAssets.starFilled,
        'MEDAL_EARNED' => AppIconAssets.crown,
        _ => AppIconAssets.iziGoal,
      };

  void _recordDoubleTap(TapDownDetails details) {
    final box = context.findRenderObject() as RenderBox?;
    _tap = box == null
        ? details.localPosition
        : box.globalToLocal(details.globalPosition);
  }

  void _handleDoubleTap() {
    if (widget.onDoubleTapLike == null) return;
    AppHaptics.success();
    setState(() => _bursts++);
    widget.onDoubleTapLike!();
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final p = context.palette;
    final theme = Theme.of(context).textTheme;
    final daily = post.dailyQuestion;
    final viewer = AppScope.maybeOf(context)?.authRepository.currentUser?.id;
    final own = viewer == post.author.userId;
    final likeColor = p.brightness == Brightness.dark
        ? AppColors.error
        : const Color(0xFFC62828);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: post.author.userId.isEmpty || own
                        ? null
                        : () => openPublicUserProfile(
                            context, widget.social, post.author),
                    child: Row(
                      children: [
                        _personAvatar(context, post.author),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GestureDetector(
                                  onDoubleTapDown: _recordDoubleTap,
                                  onDoubleTap: _handleDoubleTap,
                                  child: Text(post.author.displayName,
                                      style: theme.titleMedium)),
                              Text(
                                _formatRelativeTime(post.createdAt),
                                style:
                                    theme.bodySmall?.copyWith(color: p.muted),
                              ),
                            ],
                          ),
                        ),
                        if (post.author.userId.isNotEmpty && !own)
                          const Icon(Icons.chevron_right_rounded),
                        if (!own && viewer != null)
                          IconButton(
                              tooltip: 'Paylaşım seçimləri',
                              icon: const Icon(Icons.more_horiz_rounded),
                              onPressed: () => showSocialControls(
                                  context, widget.social,
                                  person: post.author, postId: post.id)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (daily != null)
                    GestureDetector(
                        onDoubleTapDown: _recordDoubleTap,
                        onDoubleTap: _handleDoubleTap,
                        child: Text(post.title, style: theme.bodyMedium))
                  else
                    Row(
                      children: [
                        Expanded(
                            child: GestureDetector(
                                onDoubleTapDown: _recordDoubleTap,
                                onDoubleTap: _handleDoubleTap,
                                child: Text(post.title,
                                    style: theme.titleMedium))),
                        const SizedBox(width: 12),
                        AppSvgIcon(_iconAsset, size: 68),
                      ],
                    ),
                  if (widget.onKudos == null)
                    TextButton(
                        onPressed: widget.onRefresh,
                        child: const Text('Vəziyyəti yenilə'))
                  else if ((daily != null && !daily.valid) ||
                      (daily == null && post.type == 'DAILY_QUESTION'))
                    Column(children: [
                      const Text('Sual tam yüklənmədi.'),
                      TextButton(
                          onPressed: widget.onRefresh,
                          child: const Text('Yenidən cəhd et'))
                    ])
                  else if (daily != null) ...[
                    const SizedBox(height: 8),
                    _ApiDailyQuestionBox(
                      key: ValueKey((post.id, daily.questionId)),
                      question: daily,
                      busy: widget.busy,
                      onAnswer: widget.onAnswer,
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Row(
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: post.kudosByMe ? likeColor : p.ink,
                      side: BorderSide(
                        color: post.kudosByMe ? likeColor : p.border,
                        width: 2,
                      ),
                    ),
                    onPressed: widget.onKudos,
                    icon: AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      transitionBuilder: (child, animation) => ScaleTransition(
                        scale: CurvedAnimation(
                          parent: animation,
                          curve: Curves.easeOutBack,
                        ),
                        child: child,
                      ),
                      child: Icon(
                        post.kudosByMe
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        key: ValueKey(post.kudosByMe),
                        semanticLabel:
                            post.kudosByMe ? 'Bəyənməni sil' : 'Bəyən',
                      ),
                    ),
                    label: Text('${post.kudosCount}'),
                  ),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onDoubleTapDown: _recordDoubleTap,
                      onDoubleTap: _handleDoubleTap,
                      child: const SizedBox(height: 44),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (_bursts > 0) IziLikeBurst(burstId: _bursts, position: _tap),
      ],
    );
  }
}

class _ApiDailyQuestionBox extends StatefulWidget {
  const _ApiDailyQuestionBox(
      {super.key,
      required this.question,
      required this.busy,
      required this.onAnswer});
  final SocialDailyQuestion question;
  final bool busy;
  final ValueChanged<String> onAnswer;
  @override
  State<_ApiDailyQuestionBox> createState() => _ApiDailyQuestionBoxState();
}

class _ApiDailyQuestionBoxState extends State<_ApiDailyQuestionBox> {
  String? _selected;
  final _loaded = <String>{};
  void _loadedImage(String url) {
    if (mounted && _loaded.add(url)) setState(() {});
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
    final images = [q.imageUrl, ...q.options.map((o) => o.imageUrl)]
        .whereType<String>()
        .where((url) => url.trim().isNotEmpty);
    final ready = images.every(_loaded.contains);
    final shell = AppShellScope.maybeOf(context);
    final selected = q.options.any((o) => o.label == _selected);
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
        if (q.imageUrl?.trim().isNotEmpty == true)
          NetworkImageView(
              url: q.imageUrl, onLoaded: () => _loadedImage(q.imageUrl!)),
        for (final opt in q.options)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TactileOptionCard(
              labelId: opt.label,
              text: opt.text,
              imageUrl: opt.imageUrl,
              onImageLoaded: () => _loadedImage(opt.imageUrl!),
              state: _stateFor(opt),
              selected: (q.answered ? q.selectedLabel : _selected) == opt.label,
              onTap: q.answered || widget.busy
                  ? null
                  : () => setState(() => _selected = opt.label),
            ),
          ),
        const SizedBox(height: 12),
        if (!q.answered)
          TactileButton(
            label: !ready
                ? 'Şəkillər yüklənməlidir'
                : widget.busy
                    ? 'Yoxlanır...'
                    : 'Yoxla (+${q.bonusXp} XP)',
            onPressed: !selected || widget.busy || !ready
                ? null
                : () => widget.onAnswer(_selected!),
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
        if (q.answered && shell != null)
          Padding(
              padding: const EdgeInsets.only(top: 12),
              child: TactileButton(
                  label: 'Məşqə davam et',
                  onPressed: () => shell.selectTab(0))),
      ],
    );
  }
}


