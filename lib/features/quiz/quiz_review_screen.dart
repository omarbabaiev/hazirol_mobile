import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/features/quiz/widgets/review_question_card.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

enum _ReviewFilter { all, wrongOnly }

class QuizReviewScreen extends StatefulWidget {
  const QuizReviewScreen({
    super.key,
    required this.result,
    required this.subject,
  });

  final QuizAttemptResult result;
  final Subject subject;

  @override
  State<QuizReviewScreen> createState() => _QuizReviewScreenState();
}

class _QuizReviewScreenState extends State<QuizReviewScreen> {
  late _ReviewFilter _filter = widget.result.wrongCount > 0
      ? _ReviewFilter.wrongOnly
      : _ReviewFilter.all;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final accent = palette.accentFor(widget.subject.accentKey);
    final entries = [
      for (var i = 0; i < widget.result.answers.length; i++)
        (index: i + 1, item: widget.result.answers[i]),
    ];
    final isServerResult = widget.result.serverWrongCount != null;
    final visible = _filter == _ReviewFilter.all
        ? entries
        : entries
            .where((e) => isServerResult ? e.item.isWrong : !e.item.isCorrect)
            .toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => Navigator.of(context).pop(),
          icon: const PhosphorIcon(PhosphorIconsBold.caretLeft),
        ),
        title: Text(
          'Sual təhlili',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: HazirolMascot(
              size: 48,
              showShadowPad: false,
              mood: _filter == _ReviewFilter.wrongOnly
                  ? MascotMood.review
                  : MascotMood.reading,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.sm,
              AppSpacing.xl,
              AppSpacing.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: _FilterChipButton(
                    label: 'Hamısı (${widget.result.totalCount})',
                    selected: _filter == _ReviewFilter.all,
                    accentColor: accent.primary,
                    onTap: () => setState(() => _filter = _ReviewFilter.all),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _FilterChipButton(
                    label: 'Səhvlərim (${widget.result.wrongCount})',
                    selected: _filter == _ReviewFilter.wrongOnly,
                    accentColor: palette.error,
                    onTap: () =>
                        setState(() => _filter = _ReviewFilter.wrongOnly),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: visible.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xxl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const AppSvgIcon(
                            AppIconAssets.statusCorrect,
                            size: 48,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Bütün suallara düzgün cavab vermisən!',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      AppSpacing.sm,
                      AppSpacing.xl,
                      AppSpacing.xxxl,
                    ),
                    itemCount: visible.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, i) {
                      final entry = visible[i];
                      return ReviewQuestionCard(
                        number: entry.index,
                        answered: entry.item,
                        accent: accent,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.accentColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? accentColor : palette.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selected ? accentColor : palette.borderStrong,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontSize: 13,
                color: selected ? Colors.white : palette.ink,
              ),
        ),
      ),
    );
  }
}
