import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

/// Compact horizontal Duolingo-style Friend Streaks strip shown in the feed.
/// Displays active shared streaks with a one-tap Nudge button, incoming invites,
/// and an optional "Dost seriyası başlat 🔥" prompt when friends exist without
/// active streaks.
class FriendStreaksStrip extends StatelessWidget {
  const FriendStreaksStrip({
    super.key,
    required this.streaks,
    required this.busyIds,
    required this.onAccept,
    required this.onEnd,
    required this.onNudge,
    this.nudgedIds = const {},
    this.onOpenProfile,
    this.showStartPrompt = false,
    this.onStartStreak,
  });

  final List<FriendStreakItem> streaks;
  final Set<String> busyIds;
  final Set<String> nudgedIds;
  final ValueChanged<FriendStreakItem> onAccept;
  final ValueChanged<FriendStreakItem> onEnd;
  final ValueChanged<FriendStreakItem> onNudge;
  final ValueChanged<SocialPerson>? onOpenProfile;
  final bool showStartPrompt;
  final VoidCallback? onStartStreak;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    if (streaks.isEmpty && !showStartPrompt) return const SizedBox.shrink();
    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 4),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              if (streaks.isEmpty && showStartPrompt)
                Material(
                  color: p.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: AppColors.iziOrange, width: 1.8),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: onStartStreak,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color:
                                  AppColors.iziOrange.withValues(alpha: 0.16),
                            ),
                            child: const Text(
                              '🔥',
                              style: TextStyle(fontSize: AppFontSize.lg),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Dost seriyası başlat 🔥',
                            style: text.labelLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: p.ink,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                            color: p.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              for (var i = 0; i < streaks.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                _FriendStreakCard(
                  item: streaks[i],
                  busy: busyIds.contains(streaks[i].id),
                  nudged: nudgedIds.contains(streaks[i].id),
                  onAccept: () => onAccept(streaks[i]),
                  onEnd: () => onEnd(streaks[i]),
                  onNudge: () => onNudge(streaks[i]),
                  onOpenProfile: onOpenProfile == null ||
                          streaks[i].partner.userId.isEmpty
                      ? null
                      : () => onOpenProfile!(streaks[i].partner),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FriendStreakCard extends StatelessWidget {
  const _FriendStreakCard({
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
    final myTurn = item.isActive && !item.meDoneToday;
    final borderColor = item.isIncomingRequest
        ? AppColors.info
        : myTurn
            ? AppColors.iziOrange
            : item.partnerDoneToday && item.meDoneToday
                ? AppColors.iziOrange
                : p.border;
    final bgColor = myTurn
        ? Color.alphaBlend(
            AppColors.iziOrange.withValues(alpha: 0.08),
            p.surface,
          )
        : p.surface;
    final canShowNudge =
        item.isActive && !item.partnerDoneToday && item.canNudge;
    return Container(
      constraints: const BoxConstraints(minHeight: 74, maxWidth: 300),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: 1.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: item.isActive ? onOpenProfile : onOpenProfile,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MemberAvatar(
                      userId: item.partner.userId,
                      initials: item.partner.initials,
                      fallbackColor: p.surfaceElevated,
                      fallbackTextColor: p.ink,
                      avatar: item.partner.avatar,
                      photoFileId: item.partner.photoFileId,
                      size: 38,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.partner.displayName,
                            style: text.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          if (item.isActive)
                            Wrap(
                              spacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  '🔥 ${item.streakCount} gün',
                                  style: text.bodySmall?.copyWith(
                                    color: AppColors.iziOrange,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (item.partnerDoneToday)
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    size: 14,
                                    color: AppColors.success,
                                  ),
                              ],
                            )
                          else
                            Text(
                              item.isIncomingRequest
                                  ? 'Seriya dəvəti'
                                  : 'Gözləyir...',
                              style: text.bodySmall?.copyWith(color: p.muted),
                            ),
                          if (myTurn)
                            Text(
                              'Bu gün sənin növbəndir',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(
                                color: AppColors.iziOrange,
                                fontWeight: FontWeight.w700,
                                fontSize: AppFontSize.xs,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (item.isIncomingRequest) ...[
            const SizedBox(width: 6),
            IconButton.filled(
              tooltip: 'Qəbul et',
              visualDensity: VisualDensity.compact,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.success,
                foregroundColor: Colors.white,
              ),
              onPressed: busy ? null : onAccept,
              icon: const Icon(Icons.check_rounded, size: 18),
            ),
            IconButton(
              tooltip: 'İmtina et',
              visualDensity: VisualDensity.compact,
              onPressed: busy ? null : onEnd,
              icon: Icon(Icons.close_rounded, size: 18, color: p.muted),
            ),
          ] else if (canShowNudge) ...[
            const SizedBox(width: 8),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: nudged ? AppColors.success : AppColors.iziOrange,
                disabledForegroundColor: AppColors.success,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                backgroundColor: (nudged
                        ? AppColors.success
                        : AppColors.iziOrange)
                    .withValues(alpha: 0.14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: (busy || nudged) ? null : onNudge,
              child: Text(
                nudged ? 'Xatırladıldı ✓' : 'Xatırlat',
                style: const TextStyle(
                  fontSize: AppFontSize.xs,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
