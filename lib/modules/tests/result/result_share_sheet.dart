import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/app_logo.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';
import 'package:url_launcher/url_launcher.dart';

/// Modal bottom sheet allowing students to share an aesthetic test result card
/// or copy formatted summary text to Instagram, WhatsApp, or clipboard.
class ResultShareSheet extends StatelessWidget {
  final TestResultModel result;
  final String rankLabel;
  final String durationLabel;

  const ResultShareSheet({
    super.key,
    required this.result,
    required this.rankLabel,
    required this.durationLabel,
  });

  String get _shareText => 'test_result_share_message'.trParams({
        'topic': result.topicTitle,
        'score': '${result.scorePercent}',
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
    SnackbarHelper.showSuccess('test_result_copied'.tr);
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
              'test_result_share_title'.tr,
              textAlign: TextAlign.center,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'test_result_share_desc'.tr,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary(isDark),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // ─── Styled Story Card Preview ─────────────────────────────────
            SoftCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              radius: AppSpacing.radiusXl,
              color: Color.lerp(
                AppColors.surface(isDark),
                AppColors.primary,
                isDark ? 0.12 : 0.05,
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const AppLogo(size: 28),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary
                              .withValues(alpha: isDark ? 0.25 : 0.12),
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                        ),
                        child: Text(
                          rankLabel,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    '${result.scorePercent}%',
                    style: textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    result.topicTitle,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkInput : AppColors.lightInput,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _StatItem(
                          label: 'test_result_correct'.tr,
                          value: '${result.correctCount}',
                          color: AppColors.successColor(isDark),
                        ),
                        _divider(isDark),
                        _StatItem(
                          label: 'test_result_wrong'.tr,
                          value: '${result.wrongCount}',
                          color: AppColors.error,
                        ),
                        _divider(isDark),
                        _StatItem(
                          label: 'test_result_duration'.tr,
                          value: durationLabel,
                          color: AppColors.textSecondary(isDark),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.lg),

            // ─── Actions ─────────────────────────────────────────────────────
            AppButton(
              label: 'test_result_share_whatsapp'.tr,
              onPressed: _shareToWhatsApp,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'test_result_copy_text'.tr,
              isOutlined: true,
              onPressed: _copyText,
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider(bool isDark) => Container(
        width: 1,
        height: 20,
        color: AppColors.border(isDark),
      );
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatItem({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 10,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
        ),
      ],
    );
  }
}
