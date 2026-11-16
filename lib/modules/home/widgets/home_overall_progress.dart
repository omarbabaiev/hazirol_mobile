import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/modules/home/home_controller.dart';

/// Overall preparation progress under the continue CTA — glanceable, app-toned.
class HomeOverallProgress extends GetView<HomeController> {
  const HomeOverallProgress({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Obx(() {
      controller.progressRx.value;
      final stats = controller.dashboardStats;
      final percent = stats.overallPreparationPercent.clamp(0, 100);
      final done = stats.completedTopics;
      final left = stats.openTopics;
      final fill = Color.lerp(
        AppColors.surface(isDark),
        AppColors.primary,
        isDark ? 0.08 : 0.035,
      )!;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'home_overall_progress'.tr,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SoftCard(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm + 2,
              AppSpacing.md,
              AppSpacing.sm + 2,
            ),
            radius: AppSpacing.radiusLg,
            color: fill,
            child: Row(
              children: [
                _ProgressArc(
                  percent: percent / 100,
                  label: '$percent%',
                  isDark: isDark,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    children: [
                      _TopicStatRow(
                        count: done,
                        label: 'home_topics_done_short'.tr,
                        filled: true,
                        isDark: isDark,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _TopicStatRow(
                        count: left,
                        label: 'home_topics_left_short'.tr,
                        filled: false,
                        isDark: isDark,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    });
  }
}

class _TopicStatRow extends StatelessWidget {
  final int count;
  final String label;
  final bool filled;
  final bool isDark;

  const _TopicStatRow({
    required this.count,
    required this.label,
    required this.filled,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled
                ? AppColors.primary.withValues(alpha: isDark ? 0.28 : 0.14)
                : Colors.transparent,
            border: Border.all(
              color: AppColors.primary.withValues(alpha: filled ? 0.9 : 0.45),
              width: filled ? 0 : 1.8,
            ),
          ),
          alignment: Alignment.center,
          child: filled
              ? const Icon(
                  AppIcons.check,
                  size: 16,
                  color: AppColors.primary,
                )
              : null,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: '$count',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                        height: 1.1,
                        color:
                            isDark ? AppColors.darkText : AppColors.lightText,
                      ),
                ),
                TextSpan(
                  text: ' $label',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary(isDark),
                        height: 1.1,
                      ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ProgressArc extends StatelessWidget {
  final double percent;
  final String label;
  final bool isDark;

  const _ProgressArc({
    required this.percent,
    required this.label,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 96,
      height: 64,
      child: CustomPaint(
        painter: _ArcPainter(
          progress: percent.clamp(0.0, 1.0),
          trackColor: isDark
              ? Colors.white.withValues(alpha: 0.1)
              : AppColors.primary.withValues(alpha: 0.12),
          progressColor: AppColors.primary,
          progressEnd: AppColors.primaryLight,
        ),
        child: Align(
          alignment: const Alignment(0, 0.45),
          child: Text(
            label,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                  height: 1,
                ),
          ),
        ),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;
  final Color progressEnd;

  _ArcPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.progressEnd,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 9.0;
    const startAngle = math.pi * 1.08;
    const sweep = math.pi * 0.84;

    final center = Offset(size.width / 2, size.height * 0.92);
    final radius = math.min(size.width / 2, size.height) - stroke / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, startAngle, sweep, false, track);

    if (progress <= 0) return;

    final progressPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [progressColor, progressEnd],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, startAngle, sweep * progress, false, progressPaint);
  }

  @override
  bool shouldRepaint(covariant _ArcPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.progressEnd != progressEnd;
  }
}
