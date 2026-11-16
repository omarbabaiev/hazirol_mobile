import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';

/// Shared home / profile AppBar plan control.
///
/// - Full VIP → circular shiny diamond
/// - Other plans → text pill (`planBadgeLabelKey`)
class PlanAppBarButton extends StatelessWidget {
  const PlanAppBarButton({
    super.key,
    required this.onTap,
  });

  final VoidCallback onTap;

  static const _hit = 44.0;

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<SubscriptionService>()) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      final sub = Get.find<SubscriptionService>();
      sub.access.value;
      sub.subscription.value;
      final plan = sub.plan;
      final isVip = plan == SubscriptionPlan.full;
      final labelKey = sub.planBadgeLabelKey;
      final accent = isVip ? AppColors.primaryLight : AppColors.primary;

      return Semantics(
        button: true,
        label: labelKey.tr,
        child: ScalePress(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: _hit, minHeight: _hit),
            child: Container(
              height: _hit,
              width: isVip ? _hit : null,
              padding: isVip
                  ? EdgeInsets.zero
                  : const EdgeInsets.symmetric(horizontal: AppSpacing.sm + 2),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.darkSurface.withValues(alpha: 0.85)
                    : AppColors.lightSurface.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                border: Border.all(
                  color: accent.withValues(alpha: isVip ? 0.55 : 0.35),
                ),
              ),
              child: isVip
                  ? const _ShinyVipDiamond(size: 18)
                  : Text(
                      labelKey.tr,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                            color: isDark
                                ? AppColors.darkText
                                : AppColors.lightText,
                          ),
                    ),
            ),
          ),
        ),
      );
    });
  }
}

class _ShinyVipDiamond extends StatefulWidget {
  const _ShinyVipDiamond({required this.size});

  final double size;

  @override
  State<_ShinyVipDiamond> createState() => _ShinyVipDiamondState();
}

class _ShinyVipDiamondState extends State<_ShinyVipDiamond>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shine;

  @override
  void initState() {
    super.initState();
    _shine = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const accent = AppColors.primaryLight;
    return AnimatedBuilder(
      animation: _shine,
      builder: (context, child) {
        final t = _shine.value;
        final shinePos = (t * 2.2) - 0.6;
        final glow =
            0.55 + (0.45 * (1 - (2 * (t - 0.5)).abs()).clamp(0.0, 1.0));

        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(-1.2 + shinePos, -1),
              end: Alignment(shinePos + 0.2, 1),
              colors: [
                accent.withValues(alpha: 0.75),
                Color.lerp(accent, Colors.white, 0.85)!,
                accent,
                Color.lerp(accent, Colors.white, 0.55)!,
                accent.withValues(alpha: 0.9),
              ],
              stops: const [0.0, 0.35, 0.5, 0.65, 1.0],
            ).createShader(bounds);
          },
          child: Icon(
            AppIcons.diamond,
            size: widget.size,
            color: Colors.white.withValues(alpha: glow),
          ),
        );
      },
    );
  }
}
