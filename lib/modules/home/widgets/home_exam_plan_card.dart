import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_bottom_sheet.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/app_text_field.dart';
import 'package:hazirol_mobile/data/models/progress_api_models.dart';
import 'package:hazirol_mobile/modules/home/home_controller.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';

/// Server-backed exam target and the last-14-days preparation schedule.
/// The card deliberately has no local countdown state: goal, remaining days,
/// and plan all come from `/progress/goal` and `/progress/exam-prep`.
class HomeExamPlanCard extends GetView<HomeController> {
  const HomeExamPlanCard({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Obx(() {
      final goal = controller.examGoal;
      final prep = controller.examPrep;
      final hasGoal = goal.examDate != null;
      final date = goal.examDate;

      return PremiumCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        onTap: !hasGoal ? () => _openEditor(context, goal) : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                  child: const Icon(
                    AppIcons.target,
                    color: AppColors.secondaryDark,
                    size: 21,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    hasGoal ? 'exam_goal_title'.tr : 'exam_goal_empty_title'.tr,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
                TextButton(
                  onPressed: () => _openEditor(context, goal),
                  child: Text(hasGoal ? 'edit'.tr : 'exam_goal_set'.tr),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (!hasGoal)
              Text(
                'exam_goal_empty_desc'.tr,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary(isDark),
                      height: 1.35,
                    ),
              )
            else ...[
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withValues(
                        alpha: isDark ? 0.22 : 0.14,
                      ),
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusPill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          AppIcons.clock,
                          size: 14,
                          color: AppColors.secondaryDark,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _prepLabel(prep, goal),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.secondaryDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'exam_goal_date_target'.trParams({
                      'date': _dateLabel(date!),
                      'target': goal.targetScorePct == null
                          ? '—'
                          : '${goal.targetScorePct}%',
                    }),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary(isDark),
                        ),
                  ),
                ],
              ),
              if (prep?.active == true && prep!.days.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                for (final item in prep.days.first.items.take(2))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      children: [
                        Icon(
                          item.done ? AppIcons.check : AppIcons.forward,
                          size: 15,
                          color: item.done
                              ? AppColors.primary
                              : AppColors.textSecondary(isDark),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      decoration: item.done
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ],
        ),
      );
    });
  }

  String _prepLabel(ExamPrep? prep, ExamGoal goal) =>
      prepExamGoalLabel(prep, goal);

  void _openEditor(BuildContext context, ExamGoal goal) =>
      showExamGoalEditor(context, goal);
}

void showExamGoalEditor(BuildContext context, ExamGoal goal) {
  showAppSheet<void>(
    context: context,
    builder: (_) => _ExamGoalEditor(initialGoal: goal),
  );
}

String prepExamGoalLabel(ExamPrep? prep, ExamGoal goal) {
  if (prep?.active == true) {
    return 'exam_prep_days'.trParams({'days': '${prep!.daysLeft}'});
  }
  if (prep?.startsOn != null) {
    return 'exam_prep_starts'.trParams({
      'date': formatExamGoalDate(prep!.startsOn!),
    });
  }
  final days = goal.daysUntilExam;
  return days == null
      ? 'exam_goal_schedule_waiting'.tr
      : 'exam_goal_days_left'.trParams({'days': '$days'});
}

String formatExamGoalDate(DateTime value) {
  return '${value.day.toString().padLeft(2, '0')}.'
      '${value.month.toString().padLeft(2, '0')}.${value.year}';
}

class _ExamGoalEditor extends StatefulWidget {
  const _ExamGoalEditor({required this.initialGoal});

  final ExamGoal initialGoal;

  @override
  State<_ExamGoalEditor> createState() => _ExamGoalEditorState();
}

class _ExamGoalEditorState extends State<_ExamGoalEditor> {
  late final TextEditingController _scoreController;
  DateTime? _date;
  String? _error;

  @override
  void initState() {
    super.initState();
    _date = widget.initialGoal.examDate;
    _scoreController = TextEditingController(
      text: widget.initialGoal.targetScorePct?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _scoreController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now.add(const Duration(days: 90)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365 * 3)),
      helpText: 'exam_goal_date_picker'.tr,
      cancelText: 'cancel'.tr,
      confirmText: 'save'.tr,
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final score = int.tryParse(_scoreController.text.trim());
    if (_date == null || score == null || score < 1 || score > 100) {
      setState(() => _error = 'exam_goal_validation'.tr);
      return;
    }
    final saved = await Get.find<HomeController>().saveExamGoal(
      examDate: _date!,
      targetScorePct: score,
    );
    if (saved && mounted) Get.back();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.lg,
          AppSpacing.screenHorizontal,
          MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'exam_goal_editor_title'.tr,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(AppIcons.clock, size: 18),
              label: Text(
                _date == null ? 'exam_goal_pick_date'.tr : _dateLabel(_date!),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: _scoreController,
              label: 'exam_goal_score_label'.tr,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(3),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                _error!,
                style: const TextStyle(color: AppColors.error),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Obx(
              () => AppButton(
                label: 'save'.tr,
                isLoading: Get.find<HomeController>().isSavingExamGoal.value,
                onPressed: _save,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _dateLabel(DateTime value) => formatExamGoalDate(value);
