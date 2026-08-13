import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/modules/home/home_controller.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';

class HomeStreakCard extends GetView<HomeController> {
  const HomeStreakCard({super.key});

  static const rewardGreen = Color(0xFF1FAE45);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Obx(() {
      controller.progressRx.value;
      final days = controller.streakDays;
      final claimed = controller.streakRewardClaimedToday;
      final reward = controller.streakRewardXp;
      final streakDots = controller.weekStreak;

      return ScalePress(
        onTap: () {
          HapticHelper.selection();
          controller.onStreakCardTap();
        },
        child: PremiumCard(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          color: AppColors.accentFill(AppColors.secondary, isDark),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppColors.streakGradient,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.secondary.withValues(alpha: 0.35),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      AppIcons.streak,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'home_streak_consecutive'.trParams({
                        'days': '$days',
                      }),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        height: 1.15,
                      ),
                    ),
                  ),
                  if (!claimed) ...[
                    const SizedBox(width: 8),
                    Text(
                      'home_streak_reward_xp'.trParams({
                        'xp': '$reward',
                      }),
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: rewardGreen,
                        letterSpacing: -0.4,
                        height: 1,
                      ),
                    ),
                  ],
                  const SizedBox(width: 8),
                  _GiftBadge(
                    claimed: claimed,
                    isDark: isDark,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _WeekProgressDots(
                completed: streakDots.map((d) => d.completed).toList(),
                todayIndex: streakDots.indexWhere((d) => d.isToday),
                isDark: isDark,
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _WeekProgressDots extends StatelessWidget {
  final List<bool> completed;
  final int todayIndex;
  final bool isDark;

  const _WeekProgressDots({
    required this.completed,
    required this.todayIndex,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final mute = isDark
        ? Colors.white.withValues(alpha: 0.18)
        : AppColors.lightBorder;

    return Row(
      children: [
        for (var i = 0; i < completed.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  color: completed[i - 1] && completed[i]
                      ? HomeStreakCard.rewardGreen.withValues(alpha: 0.55)
                      : mute,
                ),
              ),
            ),
          _Dot(
            done: completed[i],
            isToday: i == todayIndex,
            mute: mute,
          ),
        ],
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  final bool done;
  final bool isToday;
  final Color mute;

  const _Dot({
    required this.done,
    required this.isToday,
    required this.mute,
  });

  @override
  Widget build(BuildContext context) {
    final size = isToday ? 9.0 : 7.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? HomeStreakCard.rewardGreen : Colors.transparent,
        border: Border.all(
          color: done
              ? HomeStreakCard.rewardGreen
              : isToday
                  ? AppColors.primary
                  : mute,
          width: isToday && !done ? 1.6 : 1.2,
        ),
      ),
    );
  }
}

class _GiftBadge extends StatelessWidget {
  final bool claimed;
  final bool isDark;

  const _GiftBadge({
    required this.claimed,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    if (claimed) {
      return Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : Colors.black.withValues(alpha: 0.04),
        ),
        alignment: Alignment.center,
        child: Icon(
          AppIcons.check,
          size: 22,
          color: AppColors.textSecondary(isDark).withValues(alpha: 0.55),
        ),
      );
    }

    return SizedBox(
      width: 40,
      height: 40,
      child: Image.asset(
        'assets/images/gift.png',
        fit: BoxFit.contain,
      ),
    );
  }
}
