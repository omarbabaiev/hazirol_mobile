import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/subjects/subjects_models.dart';
import 'package:hazirol_mobile/modules/subjects/widgets/subjects_stars_row.dart';

class TopicProgressGauge extends StatelessWidget {
  const TopicProgressGauge({
    super.key,
    required this.topic,
    required this.accent,
  });

  final SubjectsTopicItem topic;
  final Color accent;

  List<double> get _quizProgressPoints =>
      topic.quizzes.map((q) => q.percent / 100.0).toList();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final points = _quizProgressPoints;

    final cardBg = AppColors.accentFillStrong(accent, isDark);
    final titleColor = isDark ? AppColors.darkText : AppColors.lightText;
    final mutedColor = AppColors.textSecondary(isDark);
    final trackColor = isDark ? AppColors.darkInput : AppColors.lightInput;

    return PremiumCard(
      color: cardBg,
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'subjects_topic_stats_title'.tr,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              SubjectsStarsRow(filled: topic.bestStars, size: 16),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'subjects_stars_label'.trParams({
              'count': '${topic.bestStars}',
            }),
            style: textTheme.labelMedium?.copyWith(
              color: mutedColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 72,
                  child: CustomPaint(
                    painter: _SparklinePainter(
                      points:
                          points.isEmpty ? const [0.2, 0.35, 0.3] : points,
                      color: accent,
                      trackColor: trackColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${topic.percent}%',
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: accent,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'subjects_quizzes_done'.trParams({
                      'done': '${topic.completedQuizCount}',
                      'total': '${topic.quizCount}',
                    }),
                    style: textTheme.labelSmall?.copyWith(
                      color: mutedColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({
    required this.points,
    required this.color,
    required this.trackColor,
  });

  final List<double> points;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: 0.28),
          color.withValues(alpha: 0.02),
        ],
      ).createShader(Offset.zero & size);

    final path = Path();
    final fill = Path();
    final n = points.length;
    for (var i = 0; i < n; i++) {
      final x = n == 1 ? size.width / 2 : size.width * i / (n - 1);
      final y = size.height * (1 - points[i].clamp(0.05, 1.0));
      if (i == 0) {
        path.moveTo(x, y);
        fill.moveTo(x, size.height);
        fill.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fill.lineTo(x, y);
      }
    }
    fill.lineTo(size.width, size.height);
    fill.close();

    canvas.drawLine(
      Offset(0, size.height * 0.7),
      Offset(size.width, size.height * 0.7),
      trackPaint,
    );
    canvas.drawPath(fill, fillPaint);
    canvas.drawPath(path, linePaint);

    final lastX = n == 1 ? size.width / 2 : size.width;
    final lastY = size.height * (1 - points.last.clamp(0.05, 1.0));
    canvas.drawCircle(Offset(lastX, lastY), 4.5, Paint()..color = color);
    canvas.drawCircle(
      Offset(lastX, lastY),
      2.2,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.color != color;
  }
}
