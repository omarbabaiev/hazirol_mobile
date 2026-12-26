import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:hazirol_mobile/features/quiz/widgets/answer_streak_overlay.dart';

/// Slide-up feedback panel revealed immediately after checking an answer.
class FeedbackBannerSheet extends StatelessWidget {
  const FeedbackBannerSheet({
    super.key,
    required this.isCorrect,
    required this.correctOptionId,
    required this.explanation,
    required this.isLastQuestion,
    required this.isSubmitting,
    required this.onContinue,
    this.run = 0,
    this.skipped = false,
    this.continueLabel,
    this.onReport,
    this.onShare,
    this.hideButton = false,
  });

  static const double buttonFontSize = 16;
  static const FontWeight buttonFontWeight = FontWeight.w700;
  static const double buttonLetterSpacing = 0.6;

  static const _correctTitles = <String>[
    'Düz tapdın!',
    'Əla!',
    'Mükəmməl!',
    'Dəqiq!',
    'Afərin!',
  ];

  final bool skipped;
  final int run;
  final bool isCorrect;
  final String correctOptionId;
  final String explanation;
  final bool isLastQuestion;
  final bool isSubmitting;
  final VoidCallback onContinue;
  final String? continueLabel;
  final VoidCallback? onReport;
  final VoidCallback? onShare;

  /// Reserves exact button height inside the sheet while an external anchored
  /// button stays fixed in place above it.
  final bool hideButton;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bgColor = skipped
        ? palette.warningTint
        : isCorrect
            ? palette.successTint
            : palette.errorTint;
    final accentColor = skipped
        ? palette.warning
        : isCorrect
            ? palette.success
            : palette.error;
    final titleColor = skipped
        ? palette.ink
        : palette.brightness == Brightness.dark
            ? accentColor
            : (isCorrect ? const Color(0xFF2F7A00) : const Color(0xFFC62828));
    final badgeIconColor = palette.brightness == Brightness.dark
        ? bgColor
        : AppColors.onAccent(accentColor);
    final combo = isCorrect && AnswerStreakOverlay.isMilestone(run);
    final titleIndex =
        (run + correctOptionId.hashCode.abs()) % _correctTitles.length;
    final title = skipped
        ? 'Sualı keçdin. Sonda yenidən sınayacaqsan.'
        : combo
            ? 'Ardıcıl $run düzgün cavab!'
            : isCorrect
                ? _correctTitles[titleIndex]
                : 'Düzgün cavab $correctOptionId';

    final statusIcon = Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: accentColor,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Icon(
        skipped
            ? Icons.fast_forward_rounded
            : isCorrect
                ? Icons.check_rounded
                : Icons.close_rounded,
        color: badgeIconColor,
        size: skipped ? 17 : 19,
      ),
    );

    final details = Semantics(
      container: true,
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
        Row(
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 450),
              builder: (_, t, child) {
                final pulse = math.sin(t * math.pi);
                return Transform.translate(
                  offset: Offset(
                      isCorrect || skipped
                          ? 0
                          : 5 * pulse * math.sin(t * math.pi * 6),
                      0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: isCorrect
                            ? [
                                BoxShadow(
                                    color: accentColor.withValues(
                                        alpha: (combo ? .65 : .5) * pulse),
                                    blurRadius: combo ? 20 : 16,
                                    spreadRadius: (combo ? 6 : 5) * pulse)
                              ]
                            : null),
                    child: child,
                  ),
                );
              },
              child: statusIcon,
            ),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: titleColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 20,
                    ),
              ),
            ),
            if (onShare != null)
              IconButton(
                onPressed: onShare,
                tooltip: 'Paylaş',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: PhosphorIcon(
                  PhosphorIconsBold.export,
                  color: titleColor,
                  size: 24,
                ),
              ),
            if (onReport != null)
              IconButton(
                onPressed: onReport,
                tooltip: 'Sualı bildir',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: PhosphorIcon(
                  PhosphorIconsBold.flag,
                  color: titleColor,
                  size: 24,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          skipped ? 'Bu sual üçün enerji sərf olunmadı.' : explanation,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: palette.ink,
                fontWeight: FontWeight.w400,
              ),
        ),
      ],
      ),
    );

    final actionButton = TactileButton(
      label: continueLabel ?? (isLastQuestion ? 'NƏTİCƏYƏ BAX' : 'DAVAM ET'),
      variant: skipped
          ? TactileButtonVariant.warning
          : isCorrect
              ? TactileButtonVariant.success
              : TactileButtonVariant.error,
      fontSize: buttonFontSize,
      fontWeight: buttonFontWeight,
      letterSpacing: buttonLetterSpacing,
      onPressed: isSubmitting ? null : onContinue,
    );

    if (hideButton) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.lg,
          AppSpacing.xl,
          AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          border: Border(
            top: BorderSide(color: accentColor, width: 2),
          ),
        ),
        child: SingleChildScrollView(
          primary: false,
          child: details,
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          top: BorderSide(color: accentColor, width: 2),
        ),
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.50),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  primary: false,
                  child: details,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              actionButton,
            ],
          ),
        ),
      ),
    );
  }
}

enum _DockSlot { body, barBg, sheetBg, sheet, button }

/// Lays out a quiz screen body with a stationary bottom action button while
/// sliding the feedback sheet up from behind the button.
class QuizDockLayout extends StatefulWidget {
  const QuizDockLayout({
    super.key,
    required this.body,
    required this.isChecked,
    required this.actionButton,
    this.leadingAction,
    this.feedback,
  });

  final Widget body;
  final bool isChecked;
  final Widget actionButton;
  final Widget? leadingAction;
  final FeedbackBannerSheet? feedback;

  @override
  State<QuizDockLayout> createState() => _QuizDockLayoutState();
}

class _QuizDockLayoutState extends State<QuizDockLayout>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curve;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: widget.isChecked ? 1.0 : 0.0,
    );
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void didUpdateWidget(QuizDockLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isChecked && widget.isChecked) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0);
      }
    } else if (oldWidget.isChecked && !widget.isChecked) {
      _controller.value = 0.0;
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  Color _feedbackBackground(AppPalette palette, FeedbackBannerSheet sheet) {
    if (sheet.skipped) return palette.warningTint;
    return sheet.isCorrect ? palette.successTint : palette.errorTint;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final feedback = widget.isChecked ? widget.feedback : null;

    return ClipRect(
      child: CustomMultiChildLayout(
        delegate: _QuizDockLayoutDelegate(
          progress: _curve,
          hasFeedback: feedback != null,
        ),
        children: [
          LayoutId(
            id: _DockSlot.body,
            child: widget.body,
          ),
          LayoutId(
            id: _DockSlot.barBg,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: palette.canvas,
                border: Border(
                  top: BorderSide(color: palette.border, width: 1),
                ),
              ),
              child: const SizedBox.expand(),
            ),
          ),
          if (feedback != null) ...[
            LayoutId(
              id: _DockSlot.sheetBg,
              child: ColoredBox(
                color: _feedbackBackground(palette, feedback),
                child: const SizedBox.expand(),
              ),
            ),
            LayoutId(
              id: _DockSlot.sheet,
              child: feedback,
            ),
          ],
          LayoutId(
            id: _DockSlot.button,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.md,
                  AppSpacing.xl,
                  AppSpacing.lg,
                ),
                child: !widget.isChecked && widget.leadingAction != null
                    ? (MediaQuery.textScalerOf(context).scale(16) > 20
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              widget.leadingAction!,
                              const SizedBox(height: AppSpacing.sm),
                              widget.actionButton,
                            ],
                          )
                        : Row(
                            children: [
                              widget.leadingAction!,
                              const SizedBox(width: AppSpacing.md),
                              Expanded(child: widget.actionButton),
                            ],
                          ))
                    : widget.actionButton,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuizDockLayoutDelegate extends MultiChildLayoutDelegate {
  _QuizDockLayoutDelegate({
    required this.progress,
    required this.hasFeedback,
  }) : super(relayout: progress);

  final Animation<double> progress;
  final bool hasFeedback;

  @override
  void performLayout(Size size) {
    final buttonSize = layoutChild(
      _DockSlot.button,
      BoxConstraints.tightFor(width: size.width),
    );
    final buttonTop = size.height - buttonSize.height;
    positionChild(_DockSlot.button, Offset(0, buttonTop));

    layoutChild(
      _DockSlot.body,
      BoxConstraints.tight(Size(size.width, math.max(0, buttonTop))),
    );
    positionChild(_DockSlot.body, Offset.zero);

    layoutChild(
      _DockSlot.barBg,
      BoxConstraints.tight(buttonSize),
    );
    positionChild(_DockSlot.barBg, Offset(0, buttonTop));

    if (hasFeedback &&
        hasChild(_DockSlot.sheet) &&
        hasChild(_DockSlot.sheetBg)) {
      final maxSheetContentHeight =
          math.max(0.0, size.height * 0.55 - buttonSize.height);
      final sheetSize = layoutChild(
        _DockSlot.sheet,
        BoxConstraints(
          minWidth: size.width,
          maxWidth: size.width,
          maxHeight: maxSheetContentHeight,
        ),
      );
      final totalSheetHeight = sheetSize.height + buttonSize.height;
      final settledTop = size.height - totalSheetHeight;
      final slideTop = settledTop + (1.0 - progress.value) * totalSheetHeight;

      positionChild(_DockSlot.sheet, Offset(0, slideTop));

      final bgTop = slideTop + math.max(0.0, sheetSize.height - 1.0);
      final bgHeight = buttonSize.height + 1.0;
      layoutChild(
        _DockSlot.sheetBg,
        BoxConstraints.tight(Size(size.width, bgHeight)),
      );
      positionChild(_DockSlot.sheetBg, Offset(0, bgTop));
    }
  }

  @override
  bool shouldRelayout(_QuizDockLayoutDelegate oldDelegate) =>
      oldDelegate.hasFeedback != hasFeedback ||
      oldDelegate.progress != progress;
}
