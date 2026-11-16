import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/remote_avatar.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_menu_section.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/avatar_service.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

/// VIP home for Tam Magistratura members — status, perks, billing shortcuts.
class VipView extends StatefulWidget {
  const VipView({super.key});

  @override
  State<VipView> createState() => _VipViewState();
}

class _VipViewState extends State<VipView> {
  final SubscriptionService _sub = Get.find<SubscriptionService>();

  static const _vipBlue = Color(0xFF3BADE0);
  static const _vipGold = Color(0xFFE09428);

  @override
  void initState() {
    super.initState();
    if (Get.find<AuthService>().hasAccount) _sub.syncRemote();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = Get.find<AuthService>();
    final name = auth.currentUser?.name ?? '';
    final handle = auth.username?.trim() ?? '';
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    final xp = Get.isRegistered<UserProgressService>()
        ? Get.find<UserProgressService>().energyPoints
        : 0;
    final photoId = Get.isRegistered<AvatarService>()
        ? Get.find<AvatarService>().myPhotoFileId
        : null;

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
          leading: AppBackButton(onPressed: Get.back),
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
          final period = _sub.billingPeriod;
          final periodLabel = period == null
              ? null
              : (period == BillingPeriod.yearly
                  ? 'store_yearly'.tr
                  : 'store_monthly'.tr);
          final status = expires == null
              ? 'paywall_full_plan_sub'.tr
              : (renews ? 'subscription_renews' : 'subscription_until')
                  .trParams({'date': _fmt(expires)});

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
                handle: handle,
                initial: initial,
                photoFileId: photoId,
                xp: xp,
                status: status,
                periodLabel: periodLabel,
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: () {
                  HapticHelper.selection();
                  Get.toNamed(AppRoutes.subscription);
                },
                child: Text('vip_manage_cta'.tr),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'vip_perks_title'.tr,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.15,
                      color: AppColors.textSecondary(isDark),
                    ),
              ),
              const SizedBox(height: AppSpacing.sm),
              const _VipPerks(),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'vip_billing_title'.tr,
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
  final String handle;
  final String initial;
  final String? photoFileId;
  final int xp;
  final String status;
  final String? periodLabel;

  const _VipHero({
    required this.name,
    required this.handle,
    required this.initial,
    required this.photoFileId,
    required this.xp,
    required this.status,
    required this.periodLabel,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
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
        border: Border.all(
          color: _VipViewState._vipBlue.withValues(alpha: 0.45),
        ),
        boxShadow: [
          BoxShadow(
            color: _VipViewState._vipBlue.withValues(alpha: 0.16),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _VipViewState._vipBlue.withValues(alpha: 0.75),
                    width: 2,
                  ),
                ),
                child: RemoteAvatar(
                  fileId: photoFileId,
                  initial: initial,
                  xp: xp,
                  size: 72,
                  showProgressRing: false,
                  showLevelBadge: false,
                  solidPlaceholder: true,
                ),
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF0B2E4F),
                    border: Border.all(
                      color: _VipViewState._vipBlue.withValues(alpha: 0.8),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    AppIcons.diamond,
                    size: 14,
                    color: _VipViewState._vipBlue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (name.isNotEmpty)
            Text(
              name,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
          if (handle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              '@$handle',
              style: textTheme.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.55),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _HeroChip(
                label: 'vip_member'.tr,
                color: _VipViewState._vipGold,
              ),
              _HeroChip(
                label: periodLabel == null
                    ? 'vip_plan_label'.tr
                    : '${'vip_plan_label'.tr} · $periodLabel',
                color: _VipViewState._vipBlue,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            status,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.78),
              fontWeight: FontWeight.w600,
              fontSize: 13,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  final String label;
  final Color color;

  const _HeroChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        color: color.withValues(alpha: 0.16),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: 12,
          letterSpacing: 0.2,
        ),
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
    (AppIcons.unlock, 'store_feat_no_ads'),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = AppColors.textSecondary(isDark);

    return PremiumCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Column(
        children: [
          for (var i = 0; i < _items.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                color: isDark
                    ? Colors.white.withValues(alpha: 0.06)
                    : AppColors.lightBorder,
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _VipViewState._vipBlue
                          .withValues(alpha: isDark ? 0.2 : 0.12),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      _items[i].$1,
                      size: 18,
                      color: _VipViewState._vipBlue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _items[i].$2.tr,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  Icon(AppIcons.check, size: 18, color: muted),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AccountActions extends StatelessWidget {
  const _AccountActions();

  @override
  Widget build(BuildContext context) {
    return ProfileMenuGroup(
      tiles: [
        ProfileMenuTile(
          icon: AppIcons.crown,
          iconBackground: AppColors.peach.withValues(alpha: 0.9),
          iconColor: AppColors.secondaryDark,
          title: 'subscription_title'.tr,
          onTap: () => Get.toNamed(AppRoutes.subscription),
        ),
        ProfileMenuTile(
          icon: AppIcons.document,
          iconBackground: AppColors.sage.withValues(alpha: 0.9),
          iconColor: AppColors.primaryDark,
          title: 'profile_menu_payments'.tr,
          onTap: () => Get.toNamed(AppRoutes.payments),
        ),
        ProfileMenuTile(
          icon: AppIcons.gift,
          iconBackground: AppColors.lavender.withValues(alpha: 0.9),
          iconColor: const Color(0xFF6B5CE0),
          title: 'profile_menu_promo'.tr,
          onTap: () => Get.toNamed(AppRoutes.promo),
        ),
        ProfileMenuTile(
          icon: AppIcons.userAdd,
          iconBackground: AppColors.peach.withValues(alpha: 0.9),
          iconColor: AppColors.secondaryDark,
          title: 'profile_menu_referral'.tr,
          onTap: () => Get.toNamed(AppRoutes.referral),
        ),
      ],
    );
  }
}
