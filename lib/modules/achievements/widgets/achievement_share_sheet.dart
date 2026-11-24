import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_bottom_sheet.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/milli_ornament.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/data/models/profile_models.dart';
import 'package:hazirol_mobile/modules/achievements/widgets/achievement_medal_face.dart';
import 'package:url_launcher/url_launcher.dart';

/// Modal bottom sheet allowing students to share an unlocked achievement
/// directly to WhatsApp, social media, or copy to clipboard.
Future<void> showAchievementShareSheet(
  BuildContext context, {
  required AchievementModel achievement,
}) {
  return showAppSheet<void>(
    builder: (_) => AchievementShareSheet(achievement: achievement),
  );
}

class AchievementShareSheet extends StatelessWidget {
  final AchievementModel achievement;

  const AchievementShareSheet({super.key, required this.achievement});

  String get _shareText => 'achievement_share_message'.trParams({
        'title': achievement.titleKey.tr,
      });

  Future<void> _shareToWhatsApp() async {
    HapticHelper.medium();
    final uri = Uri.parse(
      'whatsapp://send?text=${Uri.encodeComponent(_shareText)}',
    );
    try {
      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        final webUri = Uri.https('wa.me', '', {'text': _shareText});
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      await _copyText();
    }
  }

  Future<void> _copyText() async {
    HapticHelper.light();
    await Clipboard.setData(ClipboardData(text: _shareText));
    SnackbarHelper.showSuccess('achievement_share_copied'.tr);
    Get.back();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.md,
          AppSpacing.screenHorizontal,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border(isDark),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            Text(
              'achievement_share_title'.tr,
              textAlign: TextAlign.center,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'achievement_share_desc'.tr,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary(isDark),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Visual Achievement Preview Card
            SoftCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Stack(
                children: [
                  Positioned(
                    top: -10,
                    right: -10,
                    child: ButaWatermark(
                      color: achievement.accent,
                      opacity: isDark ? 0.08 : 0.05,
                      size: 110,
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.accentFill(
                            achievement.accent,
                            isDark,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: AchievementMedalGoldFront(
                          size: 52,
                          assetPath: achievementBadgeAsset(achievement.id),
                          unlocked: true,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              achievement.titleKey.tr,
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              achievement.descriptionKey.isEmpty
                                  ? achievement.subtitleKey.tr
                                  : achievement.descriptionKey.tr,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary(isDark),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Share Action Buttons
            AppButton(
              label: 'achievement_share_whatsapp'.tr,
              onPressed: _shareToWhatsApp,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'achievement_share_copy'.tr,
              isOutlined: true,
              onPressed: _copyText,
            ),
          ],
        ),
      ),
    );
  }
}
