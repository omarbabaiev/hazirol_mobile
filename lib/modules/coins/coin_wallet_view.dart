import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_empty_state.dart';
import 'package:hazirol_mobile/core/widgets/app_loading_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/data/models/billing_models.dart';
import 'package:hazirol_mobile/modules/coins/coin_wallet_controller.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';

class CoinWalletView extends GetView<CoinWalletController> {
  const CoinWalletView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: Text('coin_wallet_title'.tr),
        leading: AppBackButton(onPressed: Get.back),
      ),
      body: Obx(() {
        if (!controller.hasAccount) {
          return AppEmptyState(
            icon: AppIcons.lock,
            title: 'coin_wallet_title'.tr,
            message: 'catalog_login_required'.tr,
            actionLabel: 'login'.tr,
            onAction: () => Get.toNamed(AppRoutes.login),
          );
        }
        if (controller.isLoading.value && controller.transactions.isEmpty) {
          return const Center(child: AppLoadingIndicator());
        }
        if (controller.loadError.value && controller.transactions.isEmpty) {
          return AppRefreshIndicator(
            onRefresh: controller.refreshWallet,
            child: AppEmptyState(
              icon: AppIcons.danger,
              title: 'coin_wallet_error'.tr,
              message: 'coin_wallet_error_desc'.tr,
              actionLabel: 'store_retry'.tr,
              onAction: controller.refreshWallet,
            ),
          );
        }

        final wallet = controller.wallet;
        return AppRefreshIndicator(
          onRefresh: controller.refreshWallet,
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
              _WalletHero(wallet: wallet, isDark: isDark),
              if (wallet.nearWalletCap) ...[
                const SizedBox(height: AppSpacing.md),
                _WalletNotice(isDark: isDark),
              ],
              const SizedBox(height: AppSpacing.lg),
              _EarnProgress(wallet: wallet, isDark: isDark),
              const SizedBox(height: AppSpacing.lg),
              _SpendOptions(wallet: wallet, isDark: isDark),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'coin_transactions_title'.tr,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (controller.transactions.isEmpty)
                _EmptyTransactions(isDark: isDark)
              else ...[
                for (final transaction in controller.transactions) ...[
                  _TransactionTile(
                    transaction: transaction,
                    date: controller.formatDate(transaction.occurredAt),
                    isDark: isDark,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                if (controller.hasMore.value)
                  TextButton(
                    onPressed: controller.isLoadingMore.value
                        ? null
                        : controller.loadMore,
                    child: controller.isLoadingMore.value
                        ? const AppLoadingIndicator(size: 20)
                        : Text('coin_transactions_more'.tr),
                  ),
              ],
            ],
          ),
        );
      }),
    );
  }
}

class _WalletHero extends StatelessWidget {
  const _WalletHero({required this.wallet, required this.isDark});

  final CoinWallet wallet;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return PremiumCard(
      glow: true,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: const Icon(
                  AppIcons.coin,
                  color: AppColors.secondaryDark,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'coin_wallet_balance'.tr,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            '${wallet.balance}',
            style: textTheme.displaySmall?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'coin_wallet_cap'.trParams({'cap': '${wallet.walletCap}'}),
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary(isDark),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: wallet.fillRatio,
              minHeight: 8,
              color: AppColors.primary,
              backgroundColor: AppColors.primary.withValues(alpha: 0.12),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'coin_wallet_not_money'.tr,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary(isDark),
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletNotice extends StatelessWidget {
  const _WalletNotice({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(AppIcons.warning, color: AppColors.secondaryDark),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'coin_wallet_near_cap'.tr,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.secondaryDark,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EarnProgress extends StatelessWidget {
  const _EarnProgress({required this.wallet, required this.isDark});

  final CoinWallet wallet;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'coin_earn_title'.tr,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'coin_earn_description'.trParams({
              'remaining': '${wallet.xpToNextCoin}',
            }),
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary(isDark),
              height: 1.35,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('coin_monthly_xp'.tr),
              Text(
                '${wallet.xpCoinsThisMonth} / ${wallet.monthlyXpCoinCap}',
                style: textTheme.labelLarge?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: wallet.monthlyXpRatio,
              minHeight: 7,
              color: AppColors.primary,
              backgroundColor: AppColors.primary.withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpendOptions extends StatelessWidget {
  const _SpendOptions({required this.wallet, required this.isDark});

  final CoinWallet wallet;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'coin_spend_title'.tr,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.sm),
          _SpendRow(
            icon: AppIcons.flash,
            title: 'coin_spend_subject_mock'.tr,
            cost: wallet.subjectMockCost,
            isDark: isDark,
          ),
          const SizedBox(height: AppSpacing.sm),
          _SpendRow(
            icon: AppIcons.clipboard,
            title: 'coin_spend_general_mock'.tr,
            cost: wallet.generalMockCost,
            isDark: isDark,
          ),
        ],
      ),
    );
  }
}

class _SpendRow extends StatelessWidget {
  const _SpendRow({
    required this.icon,
    required this.title,
    required this.cost,
    required this.isDark,
  });

  final IconData icon;
  final String title;
  final int cost;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(title)),
        Text(
          'coin_cost'.trParams({'count': '$cost'}),
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: AppColors.secondaryDark,
                fontWeight: FontWeight.w800,
              ),
        ),
      ],
    );
  }
}

class _EmptyTransactions extends StatelessWidget {
  const _EmptyTransactions({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) => PremiumCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Text(
          'coin_transactions_empty'.tr,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary(isDark),
              ),
        ),
      );
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({
    required this.transaction,
    required this.date,
    required this.isDark,
  });

  final CoinTransaction transaction;
  final String date;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final positive = transaction.amount >= 0;
    final amountColor = positive ? AppColors.primary : AppColors.error;
    final sourceKey = 'coin_source_${transaction.source}';
    final source =
        sourceKey.tr == sourceKey ? transaction.source : sourceKey.tr;
    final note = transaction.note?.trim();
    final detail = [
      if (note?.isNotEmpty ?? false) note!,
      if (date.isNotEmpty) date,
    ].join(' · ');
    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: amountColor.withValues(alpha: isDark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Icon(
              positive ? AppIcons.coin : AppIcons.flash,
              color: amountColor,
              size: 21,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  source,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary(isDark),
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${positive ? '+' : ''}${transaction.amount}',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: amountColor,
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                'coin_transaction_balance'.trParams({
                  'count': '${transaction.balanceAfter}',
                }),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textSecondary(isDark),
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
