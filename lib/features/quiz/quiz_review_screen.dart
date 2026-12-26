import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_back_button.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/features/quiz/widgets/review_question_card.dart';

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
  late _ReviewFilter _filter =
      (widget.result.wrongCount + widget.result.blankCount) > 0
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
    final missedCount = widget.result.wrongCount + widget.result.blankCount;
    final hasBlanks = widget.result.blankCount > 0;
    final visible = _filter == _ReviewFilter.all
        ? entries
        : entries.where((e) => !e.item.isCorrect).toList();

    return Scaffold(
      appBar: AppBar(
        leading: const IziBackButton(),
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
                    label: hasBlanks
                        ? 'Səhv və boş ($missedCount)'
                        : 'Səhvlərim (${widget.result.wrongCount})',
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
                          if (widget.result.blankCount == 0 &&
                              widget.result.answers.length ==
                                  widget.result.totalCount)
                            const AppSvgIcon(
                              AppIconAssets.statusCorrect,
                              size: 48,
                            ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            widget.result.answers.length <
                                    widget.result.totalCount
                                ? 'Sualların tam təhlili əlçatan deyil.'
                                : widget.result.blankCount > 0
                                    ? '${widget.result.blankCount} sual cavabsız qalıb.'
                                    : 'Bütün suallara düzgün cavab vermisən!',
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

    final reduce = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: AnimatedContainer(
          duration: reduce ? Duration.zero : const Duration(milliseconds: 140),
          constraints: const BoxConstraints(minHeight: 48),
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
                  color:
                      selected ? AppColors.onAccent(accentColor) : palette.ink,
                ),
          ),
        ),
      ),
    );
  }
}
