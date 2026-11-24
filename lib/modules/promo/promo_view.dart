import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/app_loading_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/data/models/billing_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/promo/promo_controller.dart';

class PromoView extends GetView<PromoController> {
  const PromoView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text('promo_title'.tr),
        leading: AppBackButton(
          onPressed: Get.back,
        ),
      ),
      body: Obx(() {
        final active = controller.activeCodes;
        final old = controller.oldCodes;

        return AppRefreshIndicator(
          onRefresh: controller.refreshCodes,
          child: ListView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.sm,
              AppSpacing.screenHorizontal,
              AppSpacing.xxl,
            ),
            children: [
              _ApplyCodeCard(isDark: isDark),
              if (!controller.hasAccount) ...[
                const SizedBox(height: AppSpacing.sm),
                _EmptyHint(text: 'promo_guest'.tr, isDark: isDark),
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: 'login'.tr,
                  onPressed: () => Get.toNamed(AppRoutes.login),
                ),
              ],
              if (controller.isLoading.value && active.isEmpty && old.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: AppSpacing.md),
                  child: Center(child: AppLoadingIndicator(size: 24)),
                ),
              const SizedBox(height: AppSpacing.lg),
              _SectionHeader(title: 'promo_active_section'.tr),
              const SizedBox(height: AppSpacing.sm),
              if (active.isEmpty)
                _EmptyHint(text: 'promo_active_empty'.tr, isDark: isDark)
              else
                ..._codeList(active, muted: false),
              const SizedBox(height: AppSpacing.lg),
              _SectionHeader(title: 'promo_old_section'.tr),
              const SizedBox(height: AppSpacing.sm),
              if (old.isEmpty)
                _EmptyHint(text: 'promo_old_empty'.tr, isDark: isDark)
              else
                ..._codeList(old, muted: true),
            ],
          ),
        );
      }),
    );
  }

  List<Widget> _codeList(List<PromoRedemption> items, {required bool muted}) {
    return [
      for (var i = 0; i < items.length; i++) ...[
        if (i > 0) const SizedBox(height: AppSpacing.sm),
        _PromoCodeCard(
          code: items[i],
          reward: controller.rewardLabel(items[i]),
          detail: muted
              ? [
                  controller.statusLabel(items[i]),
                  if (items[i].redeemedAt != null)
                    controller.formatDate(items[i].redeemedAt!),
                ].where((s) => s.isNotEmpty).join(' · ')
              : (controller.endLabel(items[i]) ??
                  (items[i].redeemedAt != null
                      ? controller.formatDate(items[i].redeemedAt!)
                      : '')),
          muted: muted,
          onTap: () => controller.onCodeTap(items[i]),
        ),
      ],
    ];
  }
}

class _ApplyCodeCard extends GetView<PromoController> {
  final bool isDark;

  const _ApplyCodeCard({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: TextField(
              controller: controller.codeController,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                LengthLimitingTextInputFormatter(20),
              ],
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
              decoration: InputDecoration(
                hintText: 'promo_input_hint'.tr,
                isDense: true,
                filled: true,
                fillColor: isDark ? AppColors.darkInput : AppColors.lightInput,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.5,
                  ),
                ),
              ),
              onSubmitted: (_) => controller.applyCode(),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Obx(
            () => IntrinsicWidth(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: ElevatedButton(
                  onPressed:
                      controller.isApplying.value ? null : controller.applyCode,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                        AppColors.primary.withValues(alpha: 0.5),
                    elevation: 0,
                    shadowColor: Colors.transparent,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 14,
                    ),
                    shape: const StadiumBorder(),
                    textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  child: controller.isApplying.value
                      ? const AppLoadingIndicator(size: 20, color: Colors.white)
                      : Text('promo_apply'.tr),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  final String text;
  final bool isDark;

  const _EmptyHint({required this.text, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary(isDark),
            ),
      ),
    );
  }
}

class _PromoCodeCard extends StatelessWidget {
  final PromoRedemption code;
  final String reward;
  final String detail;
  final bool muted;
  final VoidCallback onTap;

  const _PromoCodeCard({
    required this.code,
    required this.reward,
    required this.detail,
    required this.muted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final accent = muted
        ? (isDark ? AppColors.primaryLight : AppColors.primaryDark)
            .withValues(alpha: 0.65)
        : AppColors.primary;

    return ScalePress(
      onTap: onTap,
      child: SoftCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    code.code,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: accent,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary(isDark),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      reward,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: muted
                            ? AppColors.textSecondary(isDark)
                            : (isDark
                                ? AppColors.darkText
                                : AppColors.lightText),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      AppIcons.chevronRight,
                      size: 20,
                      color: AppColors.textSecondary(isDark),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Icon(
                  AppIcons.check,
                  size: 22,
                  color: muted
                      ? AppColors.primary.withValues(alpha: 0.45)
                      : AppColors.primary,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
