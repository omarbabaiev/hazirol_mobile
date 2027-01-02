import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/app_logger.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_refresh_scroll_view.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_share.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_tab_title.dart';
import 'package:hazirol_mobile/core/design_system/widgets/network_image_view.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/network/push_notifications.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/features/feed/activity_view.dart';
import 'package:hazirol_mobile/features/feed/feed_reaction.dart';
import 'package:hazirol_mobile/features/feed/friend_streaks_strip.dart';
import 'package:hazirol_mobile/features/feed/izi_like_burst.dart';
import 'package:hazirol_mobile/features/feed/post_comments_sheet.dart';
import 'package:hazirol_mobile/features/feed/question_image_card.dart';
import 'package:hazirol_mobile/features/feed/reaction_picker.dart';
import 'package:hazirol_mobile/features/feed/social_controls.dart';
import 'package:hazirol_mobile/features/feed/feed_friends.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'package:hazirol_mobile/features/profile/profile_friends.dart';
import 'package:hazirol_mobile/features/profile/public_profile_screen.dart';
import 'package:hazirol_mobile/features/streak/friend_streak_nudge_store.dart';
import 'package:hazirol_mobile/features/streak/streak_screen.dart';
import 'package:hazirol_mobile/features/topics/topics_screen.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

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
  const colors = [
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
  static const _metaCacheTtl = Duration(seconds: 30);

  final _posts = <SocialPost>[];
  final _usedCursors = <String>{};
  final _kudosBusy = <String>{};
  final _kudosDesired = <String, String?>{}; // null = remove reaction
  final _kudosSeq = <String, int>{};
  final _uncertain = <String>{};
  final _updatedLikes = <String>{};
  final _streakBusy = <String>{};
  final _nudgedStreakIds = <String>{};
  final _scroll = ScrollController();

  List<SocialPerson> _friends = const [];
  List<FriendStreakItem> _friendStreaks = const [];
  String? _nextCursor;
  int _unreadCount = 0,
      _generation = 0,
      _friendsRequest = 0,
      _headRequest = 0,
      _streakRequest = 0;
  DateTime? _lastHeadCheck;
  DateTime? _lastFriendsCheck;
  DateTime? _lastStreakCheck;
  bool _loading = true,
      _loadingMore = false,
      _refreshing = false,
      _active = false,
      _dirty = false,
      _newPosts = false,
      _pageError = false;
  String? _error;
  String? _target;
  ValueNotifier<int>? _revision;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scroll.addListener(_onScroll);
    PushNotificationCoordinator.pendingPost.addListener(_handlePendingPost);
  }

  void _handlePendingPost() {
    final req = PushNotificationCoordinator.pendingPost.value;
    if (req == null || !_active) return;
    PushNotificationCoordinator.pendingPost.value = null;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await _findPost(req.postId);
      if (!mounted || !req.openComments) return;
      final post = _posts.where((p) => p.id == req.postId).firstOrNull;
      if (post == null) return;
      final updated = await showPostCommentsSheet(
        context,
        social: widget.social,
        postId: post.id,
        initialCount: post.commentCount,
      );
      if (!mounted || updated == null) return;
      final idx = _posts.indexWhere((p) => p.id == post.id);
      if (idx >= 0 && _posts[idx].commentCount != updated) {
        setState(() => _posts[idx] = _posts[idx].copyWith(commentCount: updated));
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final deps = AppScope.maybeOf(context);
    final id = deps?.authRepository.currentUser?.id;
    if (deps != null && id != null) {
      widget.social.bindViewer(deps.profileStore, id);
      final persisted =
          FriendStreakNudgeStore.readToday(deps.profileStore, id);
      if (persisted.isNotEmpty) {
        _nudgedStreakIds
          ..clear()
          ..addAll(persisted);
      }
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
    if (visible) _handlePendingPost();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _active) _resumeFeed();
  }

  void _onScroll() {
    if (!_scroll.hasClients || _target != null) return;
    if (_loading || _refreshing || _loadingMore || _nextCursor == null) return;
    if (_pageError) return;
    final pos = _scroll.position;
    if (pos.maxScrollExtent - pos.pixels < 600) {
      unawaited(_loadMore());
    }
  }

  void _resumeFeed() {
    // Keep scroll position and avoid hammering the server on rapid tab flips.
    if (!_dirty && _posts.isNotEmpty) {
      final now = DateTime.now();
      if (_lastFriendsCheck == null ||
          now.difference(_lastFriendsCheck!) >= _metaCacheTtl) {
        unawaited(_loadFriends());
      }
      if (_lastStreakCheck == null ||
          now.difference(_lastStreakCheck!) >= _metaCacheTtl) {
        unawaited(_loadFriendStreaks());
      }
      if (_lastHeadCheck == null ||
          now.difference(_lastHeadCheck!) >= _metaCacheTtl) {
        unawaited(_checkFeedHead());
      }
      return;
    }
    _loadAll();
  }

  /// Lightweight single-row HEAD check (~80 bytes instead of full 20-post page).
  Future<void> _checkFeedHead() async {
    final request = ++_headRequest;
    _lastHeadCheck = DateTime.now();
    try {
      final head = await widget.social.getFeedHead();
      if (!mounted || request != _headRequest) return;
      final hasNew = head.latestPostId != null &&
          head.latestPostId!.isNotEmpty &&
          (_posts.isEmpty || head.latestPostId != _posts.first.id);
      if (head.unreadCount != _unreadCount || hasNew != _newPosts) {
        setState(() {
          _unreadCount = head.unreadCount;
          if (hasNew) _newPosts = true;
        });
      }
    } catch (e) {
      logIgnoredError('feed.head', e);
    }
  }

  void _returnToList() {
    setState(() => _target = null);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  void dispose() {
    PushNotificationCoordinator.pendingPost.removeListener(_handlePendingPost);
    WidgetsBinding.instance.removeObserver(this);
    _revision?.removeListener(_socialChanged);
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _socialChanged() {
    if (!mounted) return;
    setState(() {
      _posts.removeWhere((p) => widget.social.hidesPosts(p.author.userId));
      _friends =
          _friends.where((g) => !widget.social.hidesPosts(g.userId)).toList();
      _friendStreaks = _friendStreaks
          .where((s) => !widget.social.hidesPosts(s.partner.userId))
          .toList();
    });
    _generation++;
    _friendsRequest++;
    _headRequest++;
    _streakRequest++;
    _lastHeadCheck = null;
    _lastFriendsCheck = null;
    _lastStreakCheck = null;
    _dirty = true;
    if (_active) _loadAll();
  }

  Future<void> _loadFriendStreaks() async {
    final request = ++_streakRequest;
    _lastStreakCheck = DateTime.now();
    try {
      final items = await widget.social.getFriendStreaks();
      if (!mounted || request != _streakRequest) return;
      final visible = items
          .where((s) => !widget.social.hidesPosts(s.partner.userId))
          .toList();
      final deps = AppScope.maybeOf(context);
      final userId = deps?.authRepository.currentUser?.id;
      final persisted =
          FriendStreakNudgeStore.readToday(deps?.profileStore, userId);
      final pending = visible
          .where((s) => s.isActive && !s.meDoneToday)
          .toList(growable: false);
      if (userId != null) {
        PushNotificationCoordinator.active?.syncFriendStreakRiskReminder(
          userId: userId,
          dayOrdinal: FriendStreakNudgeStore.todayOrdinal(),
          pendingPartnerNames:
              pending.map((s) => s.partner.displayName.split(' ').first).toList(),
          anyPartnerDoneToday: pending.any((s) => s.partnerDoneToday),
        );
      }
      setState(() {
        _friendStreaks = visible;
        _nudgedStreakIds.addAll(persisted);
      });
    } catch (e) {
      logIgnoredError('feed.friend_streaks', e);
    }
  }

  Future<void> _handleStreakAction(
    FriendStreakItem item,
    String action,
  ) async {
    if (!_streakBusy.add(item.id)) return;
    setState(() {});
    try {
      if (action == 'accept') {
        await widget.social.acceptFriendStreak(item.id);
        if (mounted) {
          showIziNotice(context, 'Ortaq seriya başladı! 🔥', success: true);
        }
      } else if (action == 'end') {
        await widget.social.endFriendStreak(item.id);
      } else if (action == 'nudge') {
        await widget.social.nudgeFriendStreak(item.id);
        AppHaptics.success();
        if (mounted) {
          final deps = AppScope.maybeOf(context);
          final userId = deps?.authRepository.currentUser?.id;
          final updated = await FriendStreakNudgeStore.markNudged(
            deps?.profileStore,
            userId,
            item.id,
          );
          if (mounted) {
            setState(() {
              _nudgedStreakIds.add(item.id);
              _nudgedStreakIds.addAll(updated);
            });
            showIziNotice(
              context,
              '${item.partner.displayName}-a xatırlatma göndərildi!',
              success: true,
            );
          }
        }
      }
      await _loadFriendStreaks();
    } on ApiException catch (e) {
      if (mounted) showIziNotice(context, e.message);
    } catch (_) {
      if (mounted) showIziNotice(context, 'Əməliyyat alınmadı.');
    } finally {
      _streakBusy.remove(item.id);
      if (mounted) setState(() {});
    }
  }

  Future<void> _loadFriends() async {
    final viewer = AppScope.maybeOf(context)?.authRepository.currentUser?.id;
    if (viewer == null || viewer.isEmpty) return;
    final request = ++_friendsRequest;
    _lastFriendsCheck = DateTime.now();
    try {
      final list = await widget.social.getFollowing(viewer, size: 20);
      if (!mounted || request != _friendsRequest) return;
      setState(() {
        _friends = {
          for (final person in list)
            if (person.userId.isNotEmpty &&
                person.userId != viewer &&
                !widget.social.hidesPosts(person.userId))
              person.userId: person.copyWith(isFollowing: true),
        }.values.toList();
      });
    } catch (e) {
      logIgnoredError('feed.friends', e);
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
      if (old != null &&
          (_updatedLikes.contains(post.id) || _kudosBusy.contains(post.id))) {
        post = post.copyWith(
          kudosCount: old.kudosCount,
          kudosByMe: old.kudosByMe,
          myReaction: old.myReaction,
          reactionCounts: old.reactionCounts,
        );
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
    setState(() {
      _loading = _posts.isEmpty;
      _refreshing = true;
      _loadingMore = false;
      _error = null;
      _pageError = false;
    });
    unawaited(_loadFriends());
    unawaited(_loadFriendStreaks());
    unawaited(_checkFeedHead());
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

  void _setReaction(SocialPost post, FeedReaction? targetReaction) {
    if (_uncertain.contains(post.id)) return;
    final index = _posts.indexWhere((p) => p.id == post.id);
    if (index < 0) return;
    final current = _posts[index];
    final previousReaction = current.kudosByMe
        ? (FeedReaction.tryParse(current.myReaction) ?? FeedReaction.love)
        : null;
    if (targetReaction == previousReaction) return;
    final previousCode = previousReaction?.apiCode;
    final desiredCode = targetReaction?.apiCode;

    final nextCounts = FeedReaction.applyOptimistic(
      current.reactionCounts,
      previous: previousCode,
      next: desiredCode,
    );
    final nextTotal = (current.kudosCount +
            (desiredCode == null ? 0 : 1) -
            (previousCode == null ? 0 : 1))
        .clamp(0, 1 << 30);

    setState(() {
      _updatedLikes.add(post.id);
      _posts[index] = current.copyWith(
        kudosByMe: desiredCode != null,
        myReaction: desiredCode,
        kudosCount: nextTotal,
        reactionCounts: nextCounts,
      );
    });

    final seq = (_kudosSeq[post.id] ?? 0) + 1;
    _kudosSeq[post.id] = seq;
    _kudosDesired[post.id] = desiredCode;
    if (_kudosBusy.add(post.id)) {
      unawaited(_syncReaction(
        post.id,
        baselineReaction: previousCode,
        baselineCount: current.kudosCount,
        baselineCounts: current.reactionCounts,
      ));
    }
  }

  Future<void> _syncReaction(
    String postId, {
    required String? baselineReaction,
    required int baselineCount,
    required Map<String, int> baselineCounts,
  }) async {
    var serverReaction = baselineReaction;
    var serverCount = baselineCount;
    var serverCounts = baselineCounts;
    try {
      while (mounted) {
        final desired = _kudosDesired[postId];
        final desiredSeq = _kudosSeq[postId] ?? 0;
        if (FeedReaction.tryParse(desired) ==
            FeedReaction.tryParse(serverReaction)) {
          break;
        }
        final updated = await widget.social.setKudos(
          postId,
          given: desired != null,
          reaction: desired,
        );
        if (!mounted) return;
        serverReaction = updated.kudosByMe
            ? (FeedReaction.tryParse(updated.myReaction)?.apiCode ??
                updated.myReaction ??
                'LOVE')
            : null;
        serverCount = updated.kudosCount;
        serverCounts = FeedReaction.normalizeCounts(updated.reactionCounts);
        final latestDesired = _kudosDesired[postId];
        final latestSeq = _kudosSeq[postId] ?? 0;
        if (latestSeq == desiredSeq ||
            FeedReaction.tryParse(latestDesired) ==
                FeedReaction.tryParse(serverReaction)) {
          final i = _posts.indexWhere((p) => p.id == postId);
          if (i >= 0) {
            setState(() {
              _updatedLikes.add(postId);
              _posts[i] = _posts[i].copyWith(
                kudosByMe: updated.kudosByMe,
                myReaction: serverReaction,
                kudosCount: serverCount,
                reactionCounts: serverCounts,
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
              kudosByMe: serverReaction != null,
              myReaction: serverReaction,
              kudosCount: serverCount,
              reactionCounts: serverCounts,
            );
          });
        }
        showIziNotice(context,
            e is ApiException ? e.message : 'Əməliyyat təsdiqlənmədi.');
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

  Future<void> _openActivity() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => ApiActivityScreen(
              social: widget.social,
              avatar: (actor) => _personAvatar(context, actor, size: 50),
              openProfile: (actor) =>
                  openPublicUserProfile(context, widget.social, actor),
              onPost: _findPost,
              onFriendStreaks: () => showStreakScreen(context, initialTab: 1),
              onRead: () {
                if (mounted) {
                  setState(() {
                    _headRequest++;
                    _unreadCount = 0;
                  });
                }
              },
            )));
    if (mounted) unawaited(_checkFeedHead());
  }

  /// Direct single-post lookup via `GET /social/posts/{postId}` with paged
  /// feed fallback only when the direct endpoint is missing (404 / 405).
  Future<void> _findPost(String id) async {
    if (!mounted) return;
    setState(() {
      _target = id;
      _error = null;
      _pageError = false;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    if (_posts.any((p) => p.id == id)) return;
    setState(() => _loading = true);
    try {
      final post = await widget.social.getPost(id);
      if (!mounted || _target != id) return;
      if (post != null &&
          post.id.isNotEmpty &&
          !widget.social.hidesPosts(post.author.userId)) {
        setState(() {
          _posts.removeWhere((p) => p.id == post.id);
          _posts.insert(0, post);
        });
      }
    } on ApiException catch (e) {
      if (!mounted || _target != id) return;
      if (e.status == 404 || e.status == 405) {
        await _findPostByPaging(id);
      } else {
        _error = e.message;
      }
    } catch (_) {
      if (mounted && _target == id) {
        _error = 'Paylaşım yüklənmədi.';
      }
    } finally {
      if (mounted && _target == id) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _findPostByPaging(String id) async {
    final seenCursors = <String>{};
    var cursor = _nextCursor;
    for (var pageIndex = 0;
        pageIndex < 5 && cursor != null && cursor.trim().isNotEmpty;
        pageIndex++) {
      if (!seenCursors.add(cursor)) break;
      try {
        final page = await widget.social.getFeed(cursor: cursor);
        if (!mounted || _target != id) return;
        _usedCursors.add(cursor);
        _merge(page, append: true);
        if (_posts.any((p) => p.id == id)) return;
        cursor = _nextCursor;
      } catch (e) {
        if (mounted && _target == id) {
          _error = e is ApiException ? e.message : 'Paylaşım yüklənmədi.';
        }
        return;
      }
    }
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
                    padding: EdgeInsets.only(right: 52),
                    child: IziTabTitle('Lent', scaleDown: true),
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
                            SliverToBoxAdapter(
                              child: FeedFriends(
                                people: _friends,
                                onProfile: (person) => openPublicUserProfile(
                                  context,
                                  widget.social,
                                  person,
                                ),
                              ),
                            ),
                          if (_target == null &&
                              (_friendStreaks.isNotEmpty ||
                                  _friends.isNotEmpty))
                            SliverToBoxAdapter(
                              child: FriendStreaksStrip(
                                streaks: _friendStreaks,
                                busyIds: _streakBusy,
                                nudgedIds: _nudgedStreakIds,
                                showStartPrompt: _friends.isNotEmpty &&
                                    _friendStreaks.isEmpty,
                                onStartStreak: () => showFriendSearch(
                                  context,
                                  openFollowing: true,
                                ),
                                onOpenProfile: (person) =>
                                    openPublicUserProfile(
                                  context,
                                  widget.social,
                                  person,
                                ),
                                onAccept: (s) =>
                                    _handleStreakAction(s, 'accept'),
                                onEnd: (s) => _handleStreakAction(s, 'end'),
                                onNudge: (s) => _handleStreakAction(s, 'nudge'),
                              ),
                            ),
                          if (_target != null)
                            SliverToBoxAdapter(
                                child: ListTile(
                              title: const Text('Bildirişdəki paylaşım'),
                              trailing: IconButton(
                                  tooltip: 'Lentə qayıt',
                                  icon: const Icon(Icons.close),
                                  onPressed: _returnToList),
                            )),
                          if (shown.isEmpty && !_loadingMore && _error == null)
                            SliverToBoxAdapter(
                                child: Padding(
                                    padding: const EdgeInsets.all(28),
                                    child: Column(children: [
                                      Image.asset('assets/images/izi_wink.png',
                                          height: 92),
                                      const SizedBox(height: 12),
                                      Text(
                                          _target == null
                                              ? 'Hələ paylaşım yoxdur. Dostlarını izləyib yenilikləri burada gör!'
                                              : 'Paylaşım silinib və ya artıq əlçatan deyil.',
                                          textAlign: TextAlign.center),
                                    ]))),
                          SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, i) {
                                final post = shown[i];
                                return RepaintBoundary(
                                  key: ValueKey(post.id),
                                  child: Column(
                                    children: [
                                      Divider(
                                        color: p.border,
                                        height: 28,
                                        thickness: 1.5,
                                        indent: 16,
                                        endIndent: 16,
                                      ),
                                      _ApiPostCard(
                                        post: post,
                                        social: widget.social,
                                        uncertain: _uncertain.contains(post.id),
                                        onSelectReaction: (r) =>
                                            _setReaction(post, r),
                                        onOpenComments: () async {
                                          final updated =
                                              await showPostCommentsSheet(
                                            context,
                                            social: widget.social,
                                            postId: post.id,
                                            initialCount: post.commentCount,
                                          );
                                          if (!mounted || updated == null) {
                                            return;
                                          }
                                          final idx = _posts.indexWhere(
                                              (p) => p.id == post.id);
                                          if (idx >= 0 &&
                                              _posts[idx].commentCount !=
                                                  updated) {
                                            setState(() => _posts[idx] =
                                                _posts[idx].copyWith(
                                                    commentCount: updated));
                                          }
                                        },
                                        onRefresh: _loadAll,
                                      ),
                                    ],
                                  ),
                                );
                              },
                              childCount: shown.length,
                              addAutomaticKeepAlives: false,
                              findChildIndexCallback: (key) {
                                final index = shown
                                    .indexWhere((p) => ValueKey(p.id) == key);
                                return index < 0 ? null : index;
                              },
                            ),
                          ),
                          if (_error != null)
                            SliverToBoxAdapter(
                                child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Text(_error!,
                                        textAlign: TextAlign.center))),
                          if (_loadingMore)
                            const SliverToBoxAdapter(
                                child: IziFeedSkeleton(
                                    includeFriends: false, posts: 1))
                          else if (!_refreshing &&
                              (_error != null ||
                                  (_nextCursor != null && _target == null)))
                            SliverToBoxAdapter(
                                child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: TactileButton(
                                      label: _error != null
                                          ? 'Yenidən cəhd et'
                                          : 'Daha çox göstər',
                                      variant: TactileButtonVariant.neutral,
                                      onPressed: _error != null && !_pageError
                                          ? (_target != null
                                              ? () => _findPost(_target!)
                                              : _loadAll)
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
      ),
    );
  }
}

class _ApiPostCard extends StatefulWidget {
  const _ApiPostCard({
    required this.post,
    required this.social,
    required this.uncertain,
    required this.onSelectReaction,
    required this.onOpenComments,
    required this.onRefresh,
  });

  final SocialPost post;
  final ApiSocialRepository social;
  final bool uncertain;
  final ValueChanged<FeedReaction?> onSelectReaction;
  final VoidCallback onOpenComments;
  final VoidCallback onRefresh;

  @override
  State<_ApiPostCard> createState() => _ApiPostCardState();
}

class _ApiPostCardState extends State<_ApiPostCard> {
  int _bursts = 0;
  FeedReaction _burstReaction = FeedReaction.love;
  Offset _tap = Offset.zero;

  String get _iconAsset => switch (widget.post.type) {
        'STREAK_MILESTONE' => AppIconAssets.streakFlame,
        'WEEKLY_XP' => AppIconAssets.xpBolt,
        'LEAGUE_PROMOTION' => AppIconAssets.navLeaderboardActive,
        'PERFECT_QUIZ' => AppIconAssets.starFilled,
        'MEDAL_EARNED' => AppIconAssets.crown,
        _ => AppIconAssets.iziGoal,
      };

  bool get _isQuestionPost =>
      widget.post.type == 'DAILY_QUESTION' ||
      widget.post.type == 'SHARED_QUESTION' ||
      widget.post.dailyQuestion != null;

  void _triggerReaction(FeedReaction reaction, Offset pos, bool canReact) {
    setState(() {
      _burstReaction = reaction;
      _tap = pos;
      _bursts++;
    });
    if (canReact) {
      widget.onSelectReaction(reaction);
    }
  }

  Future<void> _openPractice(BuildContext context) async {
    final post = widget.post;
    final q = post.dailyQuestion;
    final subjectId = post.subjectId?.trim().isNotEmpty == true
        ? post.subjectId!.trim()
        : q?.subjectId?.trim();
    final topicId = post.topicId?.trim().isNotEmpty == true
        ? post.topicId!.trim()
        : q?.topicId?.trim();
    final deps = AppScope.maybeOf(context);
    if (subjectId != null && subjectId.isNotEmpty && deps != null) {
      try {
        final subjects = await deps.catalogRepository.getSubjects();
        final match = subjects.where((s) => s.id == subjectId).firstOrNull;
        if (!context.mounted) return;
        if (match != null) {
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => TopicsScreen(
                subject: match,
                initialTopicId:
                    topicId != null && topicId.isNotEmpty ? topicId : null,
              ),
            ),
          );
          return;
        }
      } catch (e) {
        logIgnoredError('feed.open_practice', e);
      }
    }
    if (context.mounted) {
      AppShellScope.maybeOf(context)?.selectTab(0);
    }
  }

  Future<void> _share() async {
    final post = widget.post;
    final q = post.dailyQuestion;
    if (q != null && q.valid) {
      final images = <ImageProvider>[];
      for (final raw in [q.imageUrl, ...q.options.map((o) => o.imageUrl)]) {
        if (raw?.trim().isNotEmpty == true) {
          final uri = NetworkImageView.resolveUri(raw!);
          if (uri != null) {
            images.add(NetworkImage(
              uri.toString(),
              headers: NetworkImageView.headersFor(context, uri),
            ));
          }
        }
      }
      final optionsText =
          q.options.map((o) => '${o.label}) ${o.text}').join('\n');
      final message = optionsText.isEmpty
          ? 'HazırOl · ${post.title}\n\n${q.text}\nhttps://hazirol.az'
          : 'HazırOl · ${post.title}\n\n${q.text}\n\n$optionsText\nhttps://hazirol.az';
      await showIziShare(
        context,
        heading: 'Sualı paylaş',
        title: q.text,
        message: message,
        images: images,
        squareCard: QuestionCardSurface(
          fixedWidth: 360,
          badgeText: post.type == 'DAILY_QUESTION'
              ? 'HazırOl · Günün sualı'
              : post.subject?.trim().isNotEmpty == true
                  ? 'HazırOl · ${post.subject!.trim()}'
                  : 'HazırOl · Sual',
          prompt: q.text,
          imageUrl: q.imageUrl,
          options: [
            for (final o in q.options)
              QuestionCardOption(
                label: o.label,
                text: o.text,
                imageUrl: o.imageUrl,
              ),
          ],
        ),
      );
      return;
    }
    final content = post.author.userId.isEmpty
        ? post.title
        : '${post.author.displayName} · ${post.title}';
    await showIziShare(
      context,
      heading: 'Dostla paylaş',
      title: content,
      art: AppSvgIcon(_iconAsset, size: 112),
      message: 'İzi · $content\nhttps://hazirol.az',
    );
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final p = context.palette;
    final theme = Theme.of(context).textTheme;
    final q = post.dailyQuestion;
    final viewer = AppScope.maybeOf(context)?.authRepository.currentUser?.id;
    final own = post.author.userId.isNotEmpty && viewer == post.author.userId;
    final canReact = !widget.uncertain && !own;
    final myReaction = post.kudosByMe
        ? (FeedReaction.tryParse(post.myReaction) ?? FeedReaction.love)
        : null;
    final topReactions = FeedReaction.topReactions(
      post.reactionCounts,
      fallback: myReaction?.apiCode,
    );
    final activeColor = myReaction?.inkFor(p.brightness) ?? p.ink;
    final borderColor = myReaction?.faceColor ?? p.border;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IziReactionRegion(
              enabled: !widget.uncertain,
              currentReaction: myReaction,
              onDoubleTapLike: (pos) =>
                  _triggerReaction(FeedReaction.love, pos, canReact),
              onSelectReaction: canReact
                  ? (reaction, pos) => _triggerReaction(reaction, pos, true)
                  : null,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (post.author.userId.isNotEmpty) ...[
                      InkWell(
                        onTap: own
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
                                  Text(post.author.displayName,
                                      style: theme.titleMedium),
                                  Text(
                                    _formatRelativeTime(post.createdAt),
                                    style: theme.bodySmall
                                        ?.copyWith(color: p.muted),
                                  ),
                                ],
                              ),
                            ),
                            if (!own && viewer != null)
                              const SizedBox(width: 44),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (_isQuestionPost) ...[
                      Text(
                        post.type == 'DAILY_QUESTION'
                            ? 'Günün sualı'
                            : post.title,
                        style: theme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (q == null || !q.valid)
                        Column(children: [
                          const Text('Sual tam yüklənmədi.'),
                          TextButton(
                            onPressed: widget.onRefresh,
                            child: const Text('Yenidən cəhd et'),
                          ),
                        ])
                      else
                        QuestionImageCard(
                          cacheKey: 'api_${post.id}_${q.questionId}',
                          badgeText: post.type == 'DAILY_QUESTION'
                              ? 'HazırOl · Günün sualı'
                              : post.subject?.trim().isNotEmpty == true
                                  ? 'HazırOl · ${post.subject!.trim()}'
                                  : 'HazırOl · Sual',
                          prompt: q.text,
                          imageUrl: q.imageUrl,
                          options: [
                            for (final opt in q.options)
                              QuestionCardOption(
                                label: opt.label,
                                text: opt.text,
                                imageUrl: opt.imageUrl,
                              ),
                          ],
                        ),
                    ] else
                      Row(
                        children: [
                          Expanded(
                            child: Text(post.title, style: theme.titleMedium),
                          ),
                          const SizedBox(width: 12),
                          AppSvgIcon(_iconAsset, size: 68),
                        ],
                      ),
                    if (widget.uncertain)
                      TextButton(
                        onPressed: widget.onRefresh,
                        child: const Text('Vəziyyəti yenilə'),
                      ),
                  ],
                ),
              ),
            ),
            if (_isQuestionPost && q != null && q.valid && q.answered)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                child: TactileButton(
                  label: 'Məşqə davam et',
                  onPressed: () => _openPractice(context),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (!own)
                    IziReactionRegion(
                      enabled: canReact,
                      currentReaction: myReaction,
                      onSelectReaction: canReact
                          ? (reaction, pos) =>
                              _triggerReaction(reaction, pos, true)
                          : null,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: activeColor,
                          side: BorderSide(color: borderColor, width: 2),
                        ),
                        onPressed: widget.uncertain
                            ? null
                            : () => widget.onSelectReaction(
                                  myReaction == null ? FeedReaction.love : null,
                                ),
                        icon: AnimatedSwitcher(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 220),
                          transitionBuilder: (child, animation) =>
                              ScaleTransition(
                            scale: CurvedAnimation(
                              parent: animation,
                              curve: Curves.easeOutBack,
                            ),
                            child: child,
                          ),
                          child: myReaction != null
                              ? Text(
                                  myReaction.emoji,
                                  key: ValueKey(myReaction),
                                  style: const TextStyle(fontSize: AppFontSize.lg),
                                )
                              : Icon(
                                  Icons.favorite_border_rounded,
                                  key: const ValueKey('none'),
                                  semanticLabel: 'Bəyən',
                                ),
                        ),
                        label: Text('${post.kudosCount}'),
                      ),
                    ),
                  if (own && post.kudosCount > 0)
                    Text(
                      '${post.kudosCount} təbrik',
                      style: theme.bodySmall?.copyWith(
                        color: p.muted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  if (topReactions.isNotEmpty &&
                      (topReactions.length > 1 || own || myReaction == null))
                    ReactionSummaryPills(reactions: topReactions),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.ink,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      side: BorderSide(color: p.border, width: 2),
                    ),
                    onPressed: widget.onOpenComments,
                    icon:
                        const Icon(Icons.chat_bubble_outline_rounded, size: 19),
                    label: Text('${post.commentCount}'),
                  ),
                  IconButton.outlined(
                    tooltip: 'Paylaş',
                    onPressed: _share,
                    style: IconButton.styleFrom(
                      side: BorderSide(color: p.border, width: 2),
                    ),
                    icon: const Icon(Icons.ios_share_rounded, size: 20),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (post.author.userId.isNotEmpty && !own && viewer != null)
          Positioned(
            top: 6,
            right: 8,
            child: IconButton(
              tooltip: 'Paylaşım seçimləri',
              icon: const Icon(Icons.more_horiz_rounded),
              onPressed: () => showSocialControls(
                context,
                widget.social,
                person: post.author,
                postId: post.id,
              ),
            ),
          ),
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
