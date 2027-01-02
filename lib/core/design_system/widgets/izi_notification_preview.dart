import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';

/// Duo-İzi phone notification preview card used in onboarding and settings.
class IziNotificationPreviewCard extends StatelessWidget {
  const IziNotificationPreviewCard({
    super.key,
    this.accent,
    this.badgeLabel = 'HazırOl • Nümunə',
    this.timeLabel = '20:00',
    this.title = 'İzi ilə məşq vaxtıdır',
    this.body = 'Bir az vaxtın var? Gəl, bir sualdan başlayaq.',
  });

  final SubjectAccent? accent;
  final String badgeLabel;
  final String timeLabel;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = palette.brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    final accentColor = accent?.primary ?? AppColors.iziOrange;
    final tint = isDark ? const Color(0xFF3A2413) : const Color(0xFFFFF3E0);
    final inkAccent = isDark ? const Color(0xFFFFB966) : const Color(0xFF843700);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: palette.borderStrong, width: 2),
        boxShadow: [
          BoxShadow(
            color: palette.border,
            offset: const Offset(0, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: AppColors.iziOrange,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Image.asset(
                  'assets/images/izi_face.png',
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  badgeLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelLarge?.copyWith(
                    color: isDark ? AppColors.iziOrange : const Color(0xFF9C4900),
                    fontSize: AppFontSize.xs,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  timeLabel,
                  style: text.labelSmall?.copyWith(
                    color: inkAccent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm + 2,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? palette.surfaceElevated : const Color(0xFFFFFBF4),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: isDark ? palette.border : const Color(0xFFEBD9C0),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: text.titleSmall?.copyWith(
                          color: palette.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        body,
                        style: text.bodyMedium?.copyWith(
                          color: palette.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Container(
                width: 52,
                height: 52,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.iziOrange, width: 1.8),
                ),
                child: const RewardAnimation(RewardMotion.repair),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  'Məşqə başla',
                  style: text.labelSmall?.copyWith(
                    color: accentColor.computeLuminance() > .179
                        ? Colors.black
                        : Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: palette.surfaceElevated,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: palette.borderStrong),
                ),
                child: Text(
                  'Sonra',
                  style: text.labelSmall?.copyWith(
                    color: palette.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
