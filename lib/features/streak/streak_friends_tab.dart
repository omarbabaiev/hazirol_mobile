import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/app_logger.dart';
import 'package:hazirol_mobile/core/network/push_notifications.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_refresh_scroll_view.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/features/feed/api_feed_view.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'package:hazirol_mobile/features/profile/profile_friends.dart';
import 'package:hazirol_mobile/features/streak/friend_streak_nudge_store.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

/// `DOSTLARLA` tab of the Streak screen.
///
/// Uses live Friend Streaks when [social] is available, and falls back to the
/// invite/leaderboard empty view in offline or guest modes.
class StreakFriendsTab extends StatefulWidget {
  const StreakFriendsTab({
    super.key,
    required this.social,
    required this.isAuthenticated,
    required this.onInvite,
    this.onOpenLeaderboard,
    this.onIncomingCountChanged,
  });

  final ApiSocialRepository? social;
  final bool isAuthenticated;
  final VoidCallback onInvite;
  final VoidCallback? onOpenLeaderboard;
  final ValueChanged<int>? onIncomingCountChanged;

  @override
  State<StreakFriendsTab> createState() => _StreakFriendsTabState();
}

class _StreakFriendsTabState extends State<StreakFriendsTab> {
  static const int _maxFriendStreakSlots = 5;

  List<FriendStreakItem> _items = const [];
  bool _loading = false;
  String? _error;
  int _requestId = 0;
  final Set<String> _busyIds = {};
  final Set<String> _nudgedIds = {};

  bool get _hasLiveSocial => widget.social != null && widget.isAuthenticated;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final deps = AppScope.maybeOf(context);
      final userId = deps?.authRepository.currentUser?.id;
      final persisted =
          FriendStreakNudgeStore.readToday(deps?.profileStore, userId);
      if (persisted.isNotEmpty) {
        setState(() => _nudgedIds.addAll(persisted));
      }
    });
    if (_hasLiveSocial) {
      _load();
    }
  }

  @override
  void didUpdateWidget(covariant StreakFriendsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.social != widget.social ||
        oldWidget.isAuthenticated != widget.isAuthenticated) {
      if (_hasLiveSocial) {
        _load();
      } else {
        setState(() {
          _items = const [];
          _loading = false;
          _error = null;
        });
      }
    }
  }

  Future<void> _load() async {
    final social = widget.social;
    if (social == null || !widget.isAuthenticated) return;
    final id = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await social.getFriendStreaks();
      if (!mounted || id != _requestId) return;
      final visible =
          list.where((s) => !social.hidesPosts(s.partner.userId)).toList();
      final incomingCount = visible.where((s) => s.isIncomingRequest).length;
      widget.onIncomingCountChanged?.call(incomingCount);
      final deps = AppScope.maybeOf(context);
      final userId = deps?.authRepository.currentUser?.id;
      final persistedNudges =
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
        _items = visible;
        _nudgedIds.addAll(persistedNudges);
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (e) {
      logIgnoredError('streak.friends_load', e);
      if (!mounted || id != _requestId) return;
      setState(() {
        _loading = false;
        _error = 'Dost seriyalarını yükləmək alınmadı.';
      });
    }
  }

  Future<void> _openFindFriends() async {
    AppHaptics.light();
    await showFriendSearch(context, openFollowing: true);
    if (mounted && _hasLiveSocial) {
      await _load();
    }
  }

  Future<void> _confirmEnd(FriendStreakItem item) async {
    final isIncoming = item.isIncomingRequest;
    final isPending = item.isPending;
    final title = isIncoming
        ? 'Dəvətdən imtina edilsin?'
        : isPending
            ? 'Dəvət ləğv edilsin?'
            : 'Ortaq seriya bitirilsin?';
    final detail = isIncoming || isPending
        ? ' ilə olan seriya dəvəti silinəcək.'
        : ' ilə ${item.streakCount} günlük ortaq seriya sıfırlanacaq.';
    final actionLabel = isIncoming
        ? 'İMTİNA ET'
        : isPending
            ? 'LƏĞV ET'
            : 'BİTİR';
    final partner = item.partner;
    dismissIziNotice(context);
    Sfx.uiPopupOpen.play();
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.palette.canvas,
      barrierColor: const Color(0xBF000000),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : const AnimationStyle(
              duration: Duration(milliseconds: 380),
              reverseDuration: Duration(milliseconds: 220),
            ),
      clipBehavior: Clip.antiAlias,
      builder: (ctx) {
        final p = ctx.palette;
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(15, 5, 15, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 34,
                  height: 5,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: p.borderStrong,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: p.errorTint,
                        border: Border.all(
                          color: p.error.withValues(alpha: 0.45),
                          width: 2,
                        ),
                      ),
                      child: MemberAvatar(
                        userId: partner.userId,
                        initials: partner.initials,
                        avatar: partner.avatar,
                        photoFileId: partner.photoFileId,
                        fallbackColor: AppColors.premium,
                        fallbackTextColor: Colors.white,
                        size: 80,
                        initialsWhileLoading: true,
                      ),
                    ),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: p.canvas,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: p.errorTint,
                            shape: BoxShape.circle,
                            border: Border.all(color: p.error, width: 1.5),
                          ),
                          child: Icon(
                            isIncoming || isPending
                                ? Icons.close_rounded
                                : Icons.local_fire_department_rounded,
                            size: 16,
                            color: p.error,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(
                        fontSize: AppFontSize.lg,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                ),
                const SizedBox(height: 8),
                Text.rich(
                  TextSpan(children: [
                    TextSpan(
                      text: partner.displayName,
                      style: TextStyle(
                        color: p.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextSpan(text: detail),
                  ]),
                  textAlign: TextAlign.center,
                  style: Theme.of(ctx).textTheme.bodyLarge?.copyWith(
                        color: p.muted,
                        fontSize: AppFontSize.md,
                        height: 1.4,
                      ),
                ),
                const SizedBox(height: 24),
                TactileButton(
                  label: actionLabel,
                  variant: TactileButtonVariant.error,
                  height: 42,
                  fontSize: AppFontSize.sm,
                  onPressed: () => Navigator.of(ctx).pop(true),
                ),
                const SizedBox(height: 4),
                TactileButton(
                  label: 'GERİ',
                  variant: TactileButtonVariant.ghost,
                  height: 44,
                  fontSize: AppFontSize.sm,
                  foregroundColor: p.primary,
                  onPressed: () => Navigator.of(ctx).pop(false),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (confirmed == true && mounted) {
      await _handleAction(item, 'end');
    }
  }

  Future<void> _handleAction(FriendStreakItem item, String action) async {
    final social = widget.social;
    if (social == null || !_busyIds.add(item.id)) return;
    setState(() {});
    try {
      if (action == 'accept') {
        await social.acceptFriendStreak(item.id);
        AppHaptics.success();
        if (mounted) {
          showIziNotice(context, 'Ortaq seriya başladı! 🔥', success: true);
        }
      } else if (action == 'end') {
        await social.endFriendStreak(item.id);
        AppHaptics.light();
      } else if (action == 'nudge') {
        await social.nudgeFriendStreak(item.id);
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
              _nudgedIds.add(item.id);
              _nudgedIds.addAll(updated);
            });
            showIziNotice(
              context,
              '${item.partner.displayName}-a xatırlatma göndərildi!',
              success: true,
            );
          }
        }
      }
      await _load();
    } on ApiException catch (e) {
      if (mounted) showIziNotice(context, e.message);
    } catch (_) {
      if (mounted) showIziNotice(context, 'Əməliyyat alınmadı.');
    } finally {
      _busyIds.remove(item.id);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasLiveSocial) {
      return _StaticInviteView(
        onInvite: widget.onInvite,
        onOpenLeaderboard: widget.onOpenLeaderboard,
      );
    }

    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final incoming = _items.where((s) => s.isIncomingRequest).toList();
    final active = _items.where((s) => s.isActive).toList()
      ..sort((a, b) => b.streakCount.compareTo(a.streakCount));
    final outgoing =
        _items.where((s) => s.isPending && !s.isIncomingRequest).toList();
    final usedSlots = active.length;
    final showInitialLoader = _loading && _items.isEmpty && _error == null;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: IziRefreshScrollView.single(
          onRefresh: _load,
          padding: EdgeInsets.fromLTRB(
            20,
            24,
            20,
            28 + MediaQuery.paddingOf(context).bottom,
          ),
          child: showInitialLoader
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 72),
                  child: Center(child: CircularProgressIndicator()),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_error != null && _items.isEmpty) ...[
                      _ErrorCard(message: _error!, onRetry: _load),
                      const SizedBox(height: 18),
                    ] else if (_items.isEmpty) ...[
                      const SizedBox(height: 8),
                      const Center(
                        child: AppSvgIcon(
                          AppIconAssets.iziStreakFox,
                          size: 108,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Dostlarla seriya',
                        textAlign: TextAlign.center,
                        style: text.headlineSmall?.copyWith(
                          fontSize: AppFontSize.xl,
                          fontWeight: FontWeight.w700,
                          color: p.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Dostlarını əlavə et, hər gün birlikdə məşq edin və ortaq seriyanızı qoruyun.',
                        textAlign: TextAlign.center,
                        style: text.bodyLarge?.copyWith(
                          fontSize: AppFontSize.md,
                          color: p.muted,
                          height: 1.42,
                        ),
                      ),
                      const SizedBox(height: 22),
                    ] else ...[
                      // Header slot summary
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: p.border, width: 1.5),
                        ),
                        child: Row(
                          children: [
                            const AppSvgIcon(
                              AppIconAssets.streakFlame,
                              size: 40,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Aktiv ortaq seriyalar',
                                    style: text.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: p.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$usedSlots / $_maxFriendStreakSlots dost yuvası doludur',
                                    style: text.bodyMedium?.copyWith(
                                      color: p.muted,
                                      fontSize: AppFontSize.sm,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                    if (incoming.isNotEmpty) ...[
                      _SectionTitle(
                        label: 'Gələn dəvətlər',
                        count: incoming.length,
                      ),
                      const SizedBox(height: 10),
                      for (var i = 0; i < incoming.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        _FriendStreakRowCard(
                          item: incoming[i],
                          busy: _busyIds.contains(incoming[i].id),
                          nudged: false,
                          onAccept: () => _handleAction(incoming[i], 'accept'),
                          onEnd: () => _confirmEnd(incoming[i]),
                          onNudge: () {},
                          onOpenProfile: incoming[i].partner.userId.isEmpty
                              ? null
                              : () => openPublicUserProfile(
                                    context,
                                    widget.social!,
                                    incoming[i].partner,
                                  ),
                        ),
                      ],
                      const SizedBox(height: 20),
                    ],
                    if (active.isNotEmpty) ...[
                      _SectionTitle(
                        label: 'Aktiv seriyalar',
                        count: active.length,
                      ),
                      const SizedBox(height: 10),
                      for (var i = 0; i < active.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        _FriendStreakRowCard(
                          item: active[i],
                          busy: _busyIds.contains(active[i].id),
                          nudged: _nudgedIds.contains(active[i].id),
                          onAccept: () {},
                          onEnd: () => _confirmEnd(active[i]),
                          onNudge: () => _handleAction(active[i], 'nudge'),
                          onOpenProfile: active[i].partner.userId.isEmpty
                              ? null
                              : () => openPublicUserProfile(
                                    context,
                                    widget.social!,
                                    active[i].partner,
                                  ),
                        ),
                      ],
                      const SizedBox(height: 20),
                    ],
                    if (outgoing.isNotEmpty) ...[
                      _SectionTitle(
                        label: 'Gözləyən dəvətlər',
                        count: outgoing.length,
                      ),
                      const SizedBox(height: 10),
                      for (var i = 0; i < outgoing.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        _FriendStreakRowCard(
                          item: outgoing[i],
                          busy: _busyIds.contains(outgoing[i].id),
                          nudged: false,
                          onAccept: () {},
                          onEnd: () => _confirmEnd(outgoing[i]),
                          onNudge: () {},
                          onOpenProfile: outgoing[i].partner.userId.isEmpty
                              ? null
                              : () => openPublicUserProfile(
                                    context,
                                    widget.social!,
                                    outgoing[i].partner,
                                  ),
                        ),
                      ],
                      const SizedBox(height: 20),
                    ],
                    TactileButton(
                      key: const Key('streak_friends_start_btn'),
                      label: active.isEmpty
                          ? 'Dost seriyası başlat'
                          : 'Yeni dost əlavə et',
                      icon: Icons.person_add_alt_1_rounded,
                      onPressed: _openFindFriends,
                    ),
                    const SizedBox(height: 12),
                    TactileButton(
                      label: 'Dostları dəvət et',
                      variant: TactileButtonVariant.neutral,
                      icon: Icons.ios_share_rounded,
                      onPressed: widget.onInvite,
                    ),
                    if (widget.onOpenLeaderboard != null) ...[
                      const SizedBox(height: 12),
                      TactileButton(
                        label: 'Reytinqə bax',
                        variant: TactileButtonVariant.neutral,
                        onPressed: widget.onOpenLeaderboard,
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Text(
          label,
          style: text.titleMedium?.copyWith(
            fontSize: AppFontSize.md,
            fontWeight: FontWeight.w700,
            color: p.ink,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: p.surfaceElevated,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count',
            style: text.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: p.muted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _FriendStreakRowCard extends StatelessWidget {
  const _FriendStreakRowCard({
    required this.item,
    required this.busy,
    required this.nudged,
    required this.onAccept,
    required this.onEnd,
    required this.onNudge,
    this.onOpenProfile,
  });

  final FriendStreakItem item;
  final bool busy;
  final bool nudged;
  final VoidCallback onAccept;
  final VoidCallback onEnd;
  final VoidCallback onNudge;
  final VoidCallback? onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final bothDone =
        item.isActive && item.meDoneToday && item.partnerDoneToday;
    final myTurn = item.isActive && !item.meDoneToday;
    final canNudge =
        item.isActive && !item.partnerDoneToday && item.canNudge;
    final borderColor = item.isIncomingRequest
        ? AppColors.info
        : bothDone
            ? AppColors.success.withValues(alpha: 0.7)
            : myTurn
                ? AppColors.streak
                : p.border;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: p.canvas,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: onOpenProfile,
                  child: Row(
                    children: [
                      MemberAvatar(
                        userId: item.partner.userId,
                        initials: item.partner.initials,
                        fallbackColor: p.surfaceElevated,
                        fallbackTextColor: p.ink,
                        avatar: item.partner.avatar,
                        photoFileId: item.partner.photoFileId,
                        size: 46,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.partner.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: p.ink,
                              ),
                            ),
                            const SizedBox(height: 3),
                            if (item.isActive)
                              Row(
                                children: [
                                  const PhosphorIcon(
                                    PhosphorIconsFill.flame,
                                    size: 16,
                                    color: AppColors.streak,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      '${item.streakCount} günlük seriya',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.bodyMedium?.copyWith(
                                        fontSize: AppFontSize.sm,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.streak,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            else
                              Text(
                                item.isIncomingRequest
                                    ? 'Səninlə ortaq seriya qurmaq istəyir'
                                    : 'Təsdiq gözlənilir...',
                                style: text.bodyMedium?.copyWith(
                                  fontSize: AppFontSize.sm,
                                  color: p.muted,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (item.isIncomingRequest) ...[
                IconButton.filled(
                  tooltip: 'Qəbul et',
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: busy ? null : onAccept,
                  icon: const Icon(Icons.check_rounded, size: 20),
                ),
                IconButton(
                  tooltip: 'İmtina et',
                  onPressed: busy ? null : onEnd,
                  icon: Icon(Icons.close_rounded, size: 20, color: p.muted),
                ),
              ] else
                IconButton(
                  tooltip: item.isPending ? 'Dəvəti ləğv et' : 'Seriyanı bitir',
                  onPressed: busy ? null : onEnd,
                  icon: Icon(
                    item.isPending
                        ? Icons.close_rounded
                        : Icons.more_horiz_rounded,
                    size: 20,
                    color: p.muted,
                  ),
                ),
            ],
          ),
          if (item.isActive) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _DonePill(
                        label: 'Sən',
                        done: item.meDoneToday,
                      ),
                      _DonePill(
                        label: item.partner.displayName.split(' ').first,
                        done: item.partnerDoneToday,
                      ),
                    ],
                  ),
                ),
                if (canNudge) ...[
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: (busy || nudged) ? null : onNudge,
                    style: TextButton.styleFrom(
                      foregroundColor:
                          nudged ? AppColors.success : AppColors.streak,
                      disabledForegroundColor: AppColors.success,
                      backgroundColor: (nudged
                              ? AppColors.success
                              : AppColors.streak)
                          .withValues(alpha: 0.14),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: Icon(
                      nudged
                          ? Icons.check_rounded
                          : Icons.notifications_active_rounded,
                      size: 16,
                    ),
                    label: Text(
                      nudged ? 'Xatırladıldı' : 'Xatırlat',
                      style: const TextStyle(
                        fontSize: AppFontSize.xs,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DonePill extends StatelessWidget {
  const _DonePill({required this.label, required this.done});

  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = done ? AppColors.success : p.muted;
    final bg = done
        ? AppColors.success.withValues(alpha: 0.14)
        : p.surfaceElevated;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            done ? Icons.check_circle_rounded : Icons.schedule_rounded,
            size: 14,
            color: fg,
          ),
          const SizedBox(width: 5),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 96),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: AppFontSize.xs,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.border, width: 1.5),
      ),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: p.ink),
          ),
          const SizedBox(height: 14),
          TactileButton(
            label: 'Yenidən cəhd et',
            variant: TactileButtonVariant.neutral,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

class _StaticInviteView extends StatelessWidget {
  const _StaticInviteView({
    required this.onInvite,
    this.onOpenLeaderboard,
  });

  final VoidCallback onInvite;
  final VoidCallback? onOpenLeaderboard;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24,
            36,
            24,
            32 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            children: [
              const AppSvgIcon(AppIconAssets.iziStreakFox, size: 118),
              const SizedBox(height: 22),
              Text(
                'Dostlarla seriya',
                textAlign: TextAlign.center,
                style: text.headlineSmall?.copyWith(
                  fontSize: AppFontSize.xl,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Dostlarını dəvət et, birlikdə hər gün məşq edərək motivasiyanı yüksək saxla.',
                textAlign: TextAlign.center,
                style: text.bodyLarge?.copyWith(
                  fontSize: AppFontSize.md,
                  color: p.muted,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 28),
              TactileButton(
                label: 'Dostları dəvət et',
                icon: Icons.ios_share_rounded,
                onPressed: onInvite,
              ),
              if (onOpenLeaderboard != null) ...[
                const SizedBox(height: 12),
                TactileButton(
                  label: 'Reytinqə bax',
                  variant: TactileButtonVariant.neutral,
                  onPressed: onOpenLeaderboard,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
