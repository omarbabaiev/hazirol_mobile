import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/quiz_stars.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';

class ResultStarsFeedback extends StatelessWidget {
  final TestResultModel result;

  const ResultStarsFeedback({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    if (!result.countsTowardProgress || result.earnedStars <= 0) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SoftCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFF5B942).withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: const Icon(
                  AppIcons.starFilled,
                  color: Color(0xFFF5B942),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'result_stars_title'.tr,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      result.isNewStarRecord
                          ? 'result_stars_new_record'.tr
                          : 'result_stars_best'.trParams({
                              'stars': '${result.bestStars}',
                            }),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary(isDark),
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ],
                ),
              ),
              if (result.isNewStarRecord)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    'result_stars_record_badge'.tr,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.secondaryDark,
                        ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _AnimatedStars(filled: result.earnedStars),
        ],
      ),
    );
  }
}

class _AnimatedStars extends StatelessWidget {
  final int filled;

  const _AnimatedStars({required this.filled});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(QuizStars.max, (index) {
        final isOn = index < filled;
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.4, end: 1),
          duration: Duration(milliseconds: 320 + index * 90),
          curve: Curves.elasticOut,
          builder: (context, scale, child) {
            return Transform.scale(
              scale: isOn ? scale : 1,
              child: child,
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Icon(
              isOn ? AppIcons.starFilled : AppIcons.star,
              size: 36,
              color: isOn
                  ? const Color(0xFFF5B942)
                  : AppColors.textSecondary(
                      Theme.of(context).brightness == Brightness.dark,
                    ).withValues(alpha: 0.3),
            ),
          ),
        );
      }),
    );
  }
}
