import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';

/// Compact horizontal Duolingo-style Friend Streaks strip shown in the feed.
/// Displays active shared streaks with a one-tap Nudge button and incoming invites.
class FriendStreaksStrip extends StatelessWidget {
  const FriendStreaksStrip({
    super.key,
    required this.streaks,
    required this.busyIds,
    required this.onAccept,
    required this.onEnd,
    required this.onNudge,
  });

  final List<FriendStreakItem> streaks;
  final Set<String> busyIds;
  final ValueChanged<FriendStreakItem> onAccept;
  final ValueChanged<FriendStreakItem> onEnd;
  final ValueChanged<FriendStreakItem> onNudge;

  @override
  Widget build(BuildContext context) {
    if (streaks.isEmpty) return const SizedBox.shrink();
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 4),
        child: SizedBox(
          height: 76,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: streaks.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final item = streaks[i];
              final busy = busyIds.contains(item.id);
              return Container(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: item.isIncomingRequest
                        ? AppColors.info
                        : item.partnerDoneToday && item.meDoneToday
                            ? AppColors.iziOrange
                            : p.border,
                    width: 1.8,
                  ),
                ),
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
                    Column(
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
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '🔥 ${item.streakCount} gün',
                                style: text.bodySmall?.copyWith(
                                  color: AppColors.iziOrange,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (item.partnerDoneToday)
                                const Padding(
                                  padding: EdgeInsets.only(left: 4),
                                  child: Icon(
                                    Icons.check_circle_rounded,
                                    size: 14,
                                    color: AppColors.success,
                                  ),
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
                      ],
                    ),
                    if (item.isIncomingRequest) ...[
                      const SizedBox(width: 8),
                      IconButton.filled(
                        tooltip: 'Qəbul et',
                        visualDensity: VisualDensity.compact,
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.success,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: busy ? null : () => onAccept(item),
                        icon: const Icon(Icons.check_rounded, size: 18),
                      ),
                      IconButton(
                        tooltip: 'İmtina et',
                        visualDensity: VisualDensity.compact,
                        onPressed: busy ? null : () => onEnd(item),
                        icon: Icon(Icons.close_rounded,
                            size: 18, color: p.muted),
                      ),
                    ] else if (item.canNudge) ...[
                      const SizedBox(width: 8),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.iziOrange,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          backgroundColor:
                              AppColors.iziOrange.withValues(alpha: 0.14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: busy ? null : () => onNudge(item),
                        child: const Text(
                          'Xatırlat',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
