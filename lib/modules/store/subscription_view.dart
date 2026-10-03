import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/widgets/app_bottom_sheet.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/models/billing_models.dart';
import 'package:hazirol_mobile/data/models/catalog_models.dart';
import 'package:hazirol_mobile/data/models/entitlement_models.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/store/store_controller.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/catalog_service.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';

class SubscriptionView extends StatefulWidget {
  const SubscriptionView({super.key});

  @override
  State<SubscriptionView> createState() => _SubscriptionViewState();
}

class _SubscriptionViewState extends State<SubscriptionView> {
  final SubscriptionService _sub = Get.find<SubscriptionService>();
  final _isCanceling = false.obs;
  final _isChangingSubject = false.obs;
  List<CatalogSubject> _subjects = const [];

  @override
  void initState() {
    super.initState();
    if (Get.find<AuthService>().hasAccount) {
      _sub.syncRemote();
      if (Get.isRegistered<CatalogService>()) {
        Get.find<CatalogService>().loadSubjects().then((list) {
          if (mounted) setState(() => _subjects = list);
        }).catchError((_) => null);
      }
    }
  }

  Future<void> _changeSubject(BillingSubscription subscription) async {
    HapticHelper.selection();
    final currentId = subscription.subjectId ?? _sub.planSubjectId;
    final options = _subjects.where((s) => s.id != currentId).toList();
    if (options.isEmpty) {
      SnackbarHelper.showError('subscription_subject_none'.tr);
      return;
    }

    final picked = await showAppSheet<CatalogSubject>(
      builder: (_) => _SubjectPickerSheet(subjects: options),
    );
    if (picked == null) return;

    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: Text('subscription_subject_change'.tr),
        content: Text(
          'subscription_subject_confirm'.trParams({'subject': picked.name}),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text('cancel'.tr),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: Text('subscription_subject_confirm_btn'.tr),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    _isChangingSubject.value = true;
    try {
      await _sub.changeSubject(picked.id);
      SnackbarHelper.showSuccess(
        'subscription_subject_changed'.trParams({'subject': picked.name}),
      );
    } on ApiException catch (e) {
      SnackbarHelper.showError(
        e.status == 429
            ? 'subscription_subject_limit'.tr
            : (e.message.isNotEmpty ? e.message : 'error_generic'.tr),
      );
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      _isChangingSubject.value = false;
    }
  }

  String _subjectChangeBlockedLabel(PaywallDecision decision) =>
      switch (decision.reason) {
        'MONTHLY_LIMIT_REACHED' => 'subscription_subject_limit'.tr,
        'NOT_A_SINGLE_SUBJECT_PLAN' => 'subscription_subject_not_single'.tr,
        _ => 'subscription_subject_unavailable'.tr,
      };

  String _optionTimingLabel(SubscriptionChangeOption option) {
    final effective = option.effectiveAt;
    return switch (option.timing) {
      'IMMEDIATE' => 'subscription_option_immediate'.tr,
      'AT_PERIOD_END' => effective == null
          ? 'subscription_option_period_end'.tr
          : 'subscription_option_from'.trParams({'date': _fmt(effective)}),
      _ => 'subscription_option_not_allowed'.tr,
    };
  }

  String? _subjectName(String? id) {
    if (id == null || !Get.isRegistered<CatalogService>()) return null;
    return Get.find<CatalogService>().subjectById(id)?.name;
  }

  Future<void> _cancel() async {
    HapticHelper.selection();
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: Text('subscription_cancel_title'.tr),
        content: Text('subscription_cancel_confirm'.tr),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text('close'.tr),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: Text('subscription_cancel'.tr),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    _isCanceling.value = true;
    try {
      final result = await _sub.cancelSubscription();
      _showCancelResult(result);
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      _isCanceling.value = false;
    }
  }

  void _showCancelResult(CancelSubscriptionResult result) {
    if (result.requiresStoreAction) {
      final url = result.manageUrl;
      SnackbarHelper.showInfo(
        'subscription_cancel_title'.tr,
        url == null || url.isEmpty
            ? 'subscription_store_action_nourl'.tr
            : 'subscription_store_action'.trParams({'url': url}),
      );
      return;
    }
    if (result.canceled) {
      final until = result.accessUntil;
      SnackbarHelper.showSuccess(
        until == null
            ? 'subscription_canceled_ok'.tr
            : 'subscription_canceled_until'.trParams({'date': _fmt(until)}),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: Text('subscription_title'.tr)),
      body: Obx(() {
        final subscription = _sub.subscription.value;
        final plan = _sub.plan;
        final expires = _sub.expiresAt;
        final period = _sub.billingPeriod;
        final subjectName =
            _subjectName(subscription?.subjectId ?? _sub.planSubjectId);
        final isCanceled = subscription?.status == 'CANCELED';
        final canCancel = plan != SubscriptionPlan.free &&
            subscription != null &&
            subscription.status == 'ACTIVE';
        final isSingleSubject = subscription?.isActive == true &&
            subscription?.tier == PlanTier.singleSubject;
        final subjectChange = subscription?.subjectChange;
        final changeOptions = subscription?.isActive == true
            ? subscription!.changeOptions
            : const <SubscriptionChangeOption>[];

        return ListView(
          padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
          children: [
            PremiumCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'subscription_plan_label'.trParams({
                      'plan': plan.labelKey.tr,
                    }),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  if (subjectName != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'subscription_subject'.trParams({
                        'subject': subjectName,
                      }),
                    ),
                  ],
                  if (expires != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      (subscription?.autoRenew == true && !isCanceled
                              ? 'subscription_renews'
                              : 'subscription_until')
                          .trParams({'date': _fmt(expires)}),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary(isDark),
                          ),
                    ),
                  ],
                  if (period != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      period == BillingPeriod.yearly
                          ? 'store_yearly'.tr
                          : 'store_monthly'.tr,
                    ),
                  ],
                  if (isCanceled) ...[
                    const SizedBox(height: 6),
                    Text(
                      'subscription_status_canceled'.tr,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.secondaryDark,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: () {
                HapticHelper.light();
                Get.toNamed(AppRoutes.store);
              },
              child: Text(
                plan == SubscriptionPlan.free
                    ? 'subscription_upgrade'.tr
                    : 'subscription_change'.tr,
              ),
            ),
            if (canCancel) ...[
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton(
                onPressed: _isCanceling.value ? null : _cancel,
                child: Text('subscription_cancel'.tr),
              ),
            ],
            if (isSingleSubject && subscription != null) ...[
              const SizedBox(height: AppSpacing.xl),
              _SectionTitle(text: 'subscription_subject_change'.tr),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'subscription_subject_change_desc'.tr,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary(isDark),
                    ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (subjectChange != null && !subjectChange.allowed)
                Text(
                  _subjectChangeBlockedLabel(subjectChange),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.secondaryDark,
                        fontWeight: FontWeight.w700,
                      ),
                )
              else
                OutlinedButton.icon(
                  onPressed: _isChangingSubject.value || _subjects.isEmpty
                      ? null
                      : () => _changeSubject(subscription),
                  icon: const Icon(AppIcons.books, size: 18),
                  label: Text('subscription_subject_change'.tr),
                ),
            ],
            if (changeOptions.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xl),
              _SectionTitle(text: 'subscription_options_title'.tr),
              const SizedBox(height: AppSpacing.sm),
              for (final option in changeOptions)
                _LinkRow(
                  title: productLabel(option.target),
                  subtitle: [
                    _optionTimingLabel(option),
                    if ((option.credit ?? 0) > 0)
                      'subscription_option_credit'.trParams({
                        'amount': formatAzn(option.credit!),
                      }),
                    if ((option.creditDays ?? 0) > 0)
                      'subscription_option_credit_days'.trParams({
                        'days': '${option.creditDays}',
                      }),
                  ].join(' · '),
                  icon: AppIcons.statusUp,
                  isDark: isDark,
                  onTap: option.timing == 'NOT_ALLOWED'
                      ? null
                      : () {
                          HapticHelper.light();
                          Get.toNamed(AppRoutes.store);
                        },
                ),
            ],
            const SizedBox(height: AppSpacing.xl),
            _LinkRow(
              title: 'payments_title'.tr,
              subtitle: 'subscription_payments_hint'.tr,
              icon: AppIcons.document,
              isDark: isDark,
              onTap: () {
                HapticHelper.light();
                Get.toNamed(AppRoutes.payments);
              },
            ),
          ],
        );
      }),
    );
  }

  String _fmt(DateTime d) {
    final local = d.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    return '$day.$month.${local.year}';
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isDark;
  final VoidCallback? onTap;

  const _LinkRow({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isDark,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: AppColors.surface(isDark),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Icon(icon, color: AppColors.primary),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary(isDark),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (onTap != null)
                  Icon(
                    AppIcons.chevronRight,
                    color: AppColors.textSecondary(isDark),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SubjectPickerSheet extends StatelessWidget {
  final List<CatalogSubject> subjects;

  const _SubjectPickerSheet({required this.subjects});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.7,
      ),
      child: Material(
        color: isDark ? AppColors.darkSurface : Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSpacing.radiusXl),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.md),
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
              Padding(
                padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
                child: Text(
                  'subscription_subject_pick'.tr,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final s in subjects)
                      ListTile(
                        title: Text(s.name),
                        trailing: const Icon(AppIcons.chevronRight),
                        onTap: () => Get.back(result: s),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        ),
      ),
    );
  }
}
