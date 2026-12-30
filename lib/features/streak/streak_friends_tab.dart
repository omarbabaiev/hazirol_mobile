import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/app_logger.dart';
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
import 'package:phosphor_icons/phosphor_icons.dart';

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
  });

  final ApiSocialRepository? social;
  final bool isAuthenticated;
  final VoidCallback onInvite;
  final VoidCallback? onOpenLeaderboard;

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
      setState(() {
        _items = visible;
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
    final body = isIncoming || isPending
        ? '${item.partner.displayName} ilə olan seriya dəvəti silinəcək.'
        : '${item.partner.displayName} ilə ${item.streakCount} günlük ortaq seriya sıfırlanacaq.';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Geri'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(isIncoming
                ? 'İmtina et'
                : isPending
                    ? 'Ləğv et'
                    : 'Bitir'),
          ),
        ],
      ),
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
          setState(() => _nudgedIds.add(item.id));
          showIziNotice(
            context,
            '${item.partner.displayName}-a xatırlatma göndərildi!',
            success: true,
          );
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
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: p.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Dostlarını əlavə et, hər gün birlikdə məşq edin və ortaq seriyanızı qoruyun.',
                        textAlign: TextAlign.center,
                        style: text.bodyLarge?.copyWith(
                          fontSize: 15,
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
                                      fontSize: 13.5,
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
            fontSize: 17,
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
                                        fontSize: 13.5,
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
                                  fontSize: 13.5,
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
                        fontSize: 12.5,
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
                fontSize: 12.5,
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
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Dostlarını dəvət et, birlikdə hər gün məşq edərək motivasiyanı yüksək saxla.',
                textAlign: TextAlign.center,
                style: text.bodyLarge?.copyWith(
                  fontSize: 15.5,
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
