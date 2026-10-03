import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_menu_section.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';

/// VIP home: membership status plus the account actions moved off profile.
class VipView extends StatefulWidget {
  const VipView({super.key});

  @override
  State<VipView> createState() => _VipViewState();
}

class _VipViewState extends State<VipView> {
  final SubscriptionService _sub = Get.find<SubscriptionService>();

  @override
  void initState() {
    super.initState();
    if (Get.find<AuthService>().hasAccount) _sub.syncRemote();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final name = Get.find<AuthService>().currentUser?.name ?? '';

    return Container(
      decoration: BoxDecoration(
        gradient: isDark
            ? AppColors.homeBackgroundGradientDark
            : AppColors.homeBackgroundGradient,
      ),
      child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text('plan_vip'.tr),
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Obx(() {
          _sub.access.value;
          final subscription = _sub.subscription.value;
          final expires = _sub.expiresAt;
          final renews = subscription?.autoRenew == true &&
              subscription?.status != 'CANCELED';

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.sm,
              AppSpacing.screenHorizontal,
              AppSpacing.xxl,
            ),
            children: [
              _VipHero(
                name: name,
                status: expires == null
                    ? 'paywall_full_plan_sub'.tr
                    : (renews ? 'subscription_renews' : 'subscription_until')
                        .trParams({'date': _fmt(expires)}),
              ),
              const SizedBox(height: AppSpacing.lg),
              const _VipPerks(),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'profile_menu_group_account'.tr,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.15,
                      color: AppColors.textSecondary(isDark),
                    ),
              ),
              const SizedBox(height: AppSpacing.sm),
              const _AccountActions(),
            ],
          );
      }),
      ),
    );
  }

  String _fmt(DateTime date) {
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    return '$day.$month.${local.year}';
  }
}

class _VipHero extends StatelessWidget {
  final String name;
  final String status;

  const _VipHero({required this.name, required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0B2E4F),
            Color(0xFF0A2744),
            Color(0xFF091F38),
          ],
        ),
        border: Border.all(color: const Color(0xFF3BADE0).withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF3BADE0).withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.08),
              border: Border.all(
                color: const Color(0xFF3BADE0).withValues(alpha: 0.7),
              ),
            ),
            alignment: Alignment.center,
            child: const Icon(
              AppIcons.diamond,
              size: 30,
              color: Color(0xFF3BADE0),
            ),
          ),
          const SizedBox(height: 14),
          if (name.isNotEmpty)
            Text(
              name,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
            ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(99),
              color: const Color(0xFFE09428).withValues(alpha: 0.16),
              border: Border.all(
                color: const Color(0xFFE09428).withValues(alpha: 0.7),
              ),
            ),
            child: Text(
              'vip_member'.tr,
              style: const TextStyle(
                color: Color(0xFFE09428),
                fontWeight: FontWeight.w800,
                fontSize: 12,
                letterSpacing: 0.6,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            status,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.78),
              fontWeight: FontWeight.w600,
              fontSize: 13,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _VipPerks extends StatelessWidget {
  const _VipPerks();

  static const _items = [
    (AppIcons.book, 'store_feat_all_topics'),
    (AppIcons.quiz, 'store_feat_all_exams'),
    (AppIcons.cup, 'store_feat_full_mocks'),
    (AppIcons.lamp, 'store_feat_explanations'),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final item in _items)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurface.withValues(alpha: 0.9)
                  : Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                color: const Color(0xFF3BADE0).withValues(alpha: 0.28),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(item.$1, size: 15, color: const Color(0xFF3BADE0)),
                const SizedBox(width: 6),
                Text(
                  item.$2.tr,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: isDark ? AppColors.darkText : AppColors.lightText,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _AccountActions extends StatelessWidget {
  const _AccountActions();

  @override
  Widget build(BuildContext context) {
    final profile = Get.find<ProfileController>();
    return ProfileMenuGroup(
      tiles: [
        ProfileMenuTile(
          icon: AppIcons.crown,
          iconBackground: AppColors.peach.withValues(alpha: 0.9),
          iconColor: AppColors.secondaryDark,
          title: 'profile_menu_subscription'.tr,
          onTap: profile.onSubscriptionTap,
        ),
        ProfileMenuTile(
          icon: AppIcons.bag,
          iconBackground: AppColors.sage.withValues(alpha: 0.9),
          iconColor: AppColors.primaryDark,
          title: 'profile_menu_store'.tr,
          onTap: profile.onPurchasesTap,
        ),
        ProfileMenuTile(
          icon: AppIcons.gift,
          iconBackground: AppColors.lavender.withValues(alpha: 0.9),
          iconColor: const Color(0xFF6B5CE0),
          title: 'profile_menu_promo'.tr,
          onTap: profile.onPromoCodesTap,
        ),
        ProfileMenuTile(
          icon: AppIcons.document,
          iconBackground: AppColors.sage.withValues(alpha: 0.9),
          iconColor: AppColors.primaryDark,
          title: 'profile_menu_payments'.tr,
          onTap: profile.openPayments,
        ),
        ProfileMenuTile(
          icon: AppIcons.user,
          iconBackground: AppColors.peach.withValues(alpha: 0.9),
          iconColor: AppColors.secondaryDark,
          title: 'profile_menu_referral'.tr,
          onTap: profile.openReferral,
        ),
      ],
    );
  }
}
