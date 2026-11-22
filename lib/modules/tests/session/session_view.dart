import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/remote_image.dart';
import 'package:hazirol_mobile/core/widgets/app_empty_state.dart';
import 'package:hazirol_mobile/core/widgets/app_skeletonizer.dart';
import 'package:hazirol_mobile/data/models/content_models.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/saved/widgets/save_toggle_button.dart';
import 'package:hazirol_mobile/modules/tests/session/session_controller.dart';
import 'package:hazirol_mobile/modules/tests/widgets/question_option_tile.dart';
import 'package:hazirol_mobile/modules/tests/widgets/session_progress_header.dart';

class SessionView extends GetView<SessionController> {
  const SessionView({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) controller.handleBackPress();
      },
      child: Obx(() {
        final isLoading = controller.isLoading.value;
        if (!isLoading && controller.questions.isEmpty) {
          if (!controller.hasNoQuestions.value) return const SizedBox.shrink();
          return Scaffold(
            appBar: AppBar(
              title: Text(controller.args.topicTitle),
              leading: AppBackButton(onPressed: Get.back),
            ),
            body: AppEmptyState(
              icon: AppIcons.document,
              title: 'empty_questions_title'.tr,
              message: 'empty_questions_desc'.tr,
              actionLabel: 'empty_go_back'.tr,
              onAction: Get.back,
              scrollable: false,
            ),
          );
        }

        if (isLoading) {
          return Scaffold(
            appBar: AppBar(
              title: Text(controller.args.topicTitle),
              leading: AppBackButton(onPressed: controller.leaveSession),
            ),
            body: AppSkeletonizer(
              enabled: true,
              child: const _SessionSkeletonBody(),
            ),
          );
        }

        final isStartFresh = controller.args.mode == SessionMode.startFresh;
        final isTransitioning = controller.isTransitioning.value;

        return Scaffold(
          appBar: SessionAppBar(
            title: controller.args.topicTitle,
            current: controller.currentIndex.value + 1,
            total: controller.questions.length,
            mode: controller.args.mode,
            answeredIndices: controller.answeredIndices,
            flaggedIndices: controller.flaggedIndices,
            isCurrentFlagged: controller.isCurrentQuestionFlagged,
            remainingSeconds: controller.remainingSeconds.value,
            onClose: controller.handleBackPress,
            onFlag: isTransitioning ? null : controller.toggleFlag,
            onQuestionTap: isTransitioning ? null : controller.goToQuestion,
            saveAction: SaveToggleButton(
              key: ValueKey('save_${controller.currentQuestion.id}'),
              type: SavedTypes.question,
              targetId: controller.currentQuestion.id,
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child: GestureDetector(
                  onHorizontalDragEnd: isTransitioning
                      ? null
                      : (details) {
                          final velocity = details.primaryVelocity ?? 0;
                          if (velocity < -320) {
                            controller.goNext();
                          } else if (velocity > 320) {
                            controller.goPrevious();
                          }
                        },
                  child: PageView.builder(
                    controller: controller.pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: controller.questions.length,
                    itemBuilder: (context, index) {
                      final question = controller.questions[index];
                      final isActivePage =
                          index == controller.currentIndex.value;

                      return AnimatedOpacity(
                        duration: const Duration(milliseconds: 300),
                        opacity: isActivePage && !isTransitioning ? 1 : 0.92,
                        child: _QuestionPage(
                          question: question,
                          isStartFresh: isStartFresh,
                          pageIndex: index,
                          isActivePage: isActivePage,
                        ),
                      );
                    },
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenHorizontal,
                    AppSpacing.sm,
                    AppSpacing.screenHorizontal,
                    AppSpacing.lg,
                  ),
                  child: _SessionBottomActions(
                    showBack: controller.currentIndex.value > 0,
                    isLastQuestion: controller.isLastQuestion,
                    isTransitioning: isTransitioning,
                    answered: controller.answeredIndices.length,
                    total: controller.questions.length,
                    onBack: controller.goPrevious,
                    onNext: controller.goNext,
                    onOpenNavigator: controller.openQuestionNavigator,
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _SessionBottomActions extends StatelessWidget {
  const _SessionBottomActions({
    required this.showBack,
    required this.isLastQuestion,
    required this.isTransitioning,
    required this.answered,
    required this.total,
    required this.onBack,
    required this.onNext,
    required this.onOpenNavigator,
  });

  final bool showBack;
  final bool isLastQuestion;
  final bool isTransitioning;
  final int answered;
  final int total;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onOpenNavigator;

  static const _duration = Duration(milliseconds: 320);
  static const _curve = Curves.easeOutCubic;
  static const _navSize = 56.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _navSize,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const gap = AppSpacing.sm;
          final available = constraints.maxWidth;
          final halfWidth = (available - _navSize - gap * 2) / 2;
          final nextAloneWidth = available - _navSize - gap;

          final backWidth = showBack ? halfWidth : 0.0;
          final leadingGap = showBack ? gap : 0.0;
          final nextWidth = showBack ? halfWidth : nextAloneWidth;

          return Row(
            children: [
              AnimatedContainer(
                duration: _duration,
                curve: _curve,
                width: backWidth,
                height: _navSize,
                alignment: Alignment.centerLeft,
                child: ClipRect(
                  child: IgnorePointer(
                    ignoring: !showBack || isTransitioning,
                    child: AnimatedOpacity(
                      duration: _duration,
                      curve: _curve,
                      opacity: showBack ? 1 : 0,
                      child: OverflowBox(
                        alignment: Alignment.centerLeft,
                        minWidth: halfWidth,
                        maxWidth: halfWidth,
                        minHeight: _navSize,
                        maxHeight: _navSize,
                        child: SizedBox(
                          width: halfWidth,
                          height: _navSize,
                          child: AppButton(
                            label: 'back'.tr,
                            isOutlined: true,
                            onPressed: isTransitioning ? null : onBack,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              AnimatedContainer(
                duration: _duration,
                curve: _curve,
                width: leadingGap,
                height: _navSize,
              ),
              _SessionProgressNavButton(
                answered: answered,
                total: total,
                onPressed: isTransitioning ? null : onOpenNavigator,
              ),
              const SizedBox(width: gap),
              AnimatedContainer(
                duration: _duration,
                curve: _curve,
                width: nextWidth,
                height: _navSize,
                child: AppButton(
                  label: isLastQuestion
                      ? 'test_finish'.tr
                      : 'test_next_question'.tr,
                  isLoading: isTransitioning,
                  onPressed: isTransitioning ? null : onNext,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SessionProgressNavButton extends StatefulWidget {
  const _SessionProgressNavButton({
    required this.answered,
    required this.total,
    this.onPressed,
  });

  final int answered;
  final int total;
  final VoidCallback? onPressed;

  @override
  State<_SessionProgressNavButton> createState() =>
      _SessionProgressNavButtonState();
}

class _SessionProgressNavButtonState extends State<_SessionProgressNavButton> {
  static const _size = 56.0;

  late double _from;
  late double _to;

  double _progressOf(int answered, int total) =>
      total <= 0 ? 0.0 : (answered / total).clamp(0.0, 1.0);

  @override
  void initState() {
    super.initState();
    _from = 0;
    _to = _progressOf(widget.answered, widget.total);
  }

  @override
  void didUpdateWidget(covariant _SessionProgressNavButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.answered != widget.answered ||
        oldWidget.total != widget.total) {
      _from = _progressOf(oldWidget.answered, oldWidget.total);
      _to = _progressOf(widget.answered, widget.total);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trackColor = isDark ? AppColors.darkInput : AppColors.lightInput;
    final fillColor = isDark ? AppColors.darkSurface : AppColors.lightSurface;

    return SizedBox(
      width: _size,
      height: _size,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onPressed,
          customBorder: const CircleBorder(),
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: _size,
                height: _size,
                child: CircularProgressIndicator(
                  value: 1,
                  strokeWidth: 3.5,
                  color: trackColor,
                ),
              ),
              SizedBox(
                width: _size,
                height: _size,
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(
                    'nav_progress_${widget.answered}_${widget.total}',
                  ),
                  tween: Tween(begin: _from, end: _to),
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return CircularProgressIndicator(
                      value: value,
                      strokeWidth: 3.5,
                      color: AppColors.primary,
                      backgroundColor: Colors.transparent,
                    );
                  },
                ),
              ),
              Container(
                width: _size - 12,
                height: _size - 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: fillColor,
                ),
                alignment: Alignment.center,
                child: Icon(
                  AppIcons.grid,
                  size: 20,
                  color: widget.onPressed == null
                      ? AppColors.textSecondary(isDark)
                      : (isDark ? AppColors.darkText : AppColors.lightText),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuestionPage extends StatelessWidget {
  final QuestionModel question;
  final bool isStartFresh;
  final int pageIndex;
  final bool isActivePage;

  const _QuestionPage({
    required this.question,
    required this.isStartFresh,
    required this.pageIndex,
    required this.isActivePage,
  });

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<SessionController>();

    return ListView(
      key: ValueKey(question.id),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.md,
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
      ),
      children: [
        AnimatedSlide(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
          offset: isActivePage ? Offset.zero : const Offset(0.03, 0),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 350),
            opacity: isActivePage ? 1 : 0.6,
            child: _QuestionCard(
              text: question.text,
              imageUrl: question.imageUrl,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Obx(() {
          final selectedId = controller.currentIndex.value == pageIndex
              ? controller.selectedOptionId.value
              : controller.answers[question.id];
          final disabled = controller.isTransitioning.value;

          return Column(
            children: question.options.map((option) {
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
                child: QuestionOptionTile(
                  label: option.text,
                  imageUrl: option.imageUrl,
                  optionId: option.id,
                  isSelected: selectedId == option.id,
                  onTap: disabled || controller.currentIndex.value != pageIndex
                      ? null
                      : () => controller.selectOption(option.id),
                ),
              );
            }).toList(),
          );
        }),
        if (isStartFresh && isActivePage) ...[
          const SizedBox(height: AppSpacing.sm),
          const _FreshModeHint(),
        ],
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.text,
    this.imageUrl,
  });

  final String text;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final titleColor = isDark ? AppColors.darkText : AppColors.lightText;

    return PremiumCard(
      color: AppColors.accentFillStrong(AppColors.primary, isDark),
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            text,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: titleColor,
              height: 1.35,
              letterSpacing: -0.2,
            ),
          ),
          RemoteImage(url: imageUrl),
        ],
      ),
    );
  }
}

class _FreshModeHint extends StatelessWidget {
  const _FreshModeHint();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mutedColor = AppColors.textSecondary(isDark);

    return PremiumCard(
      color: AppColors.accentFill(AppColors.secondary, isDark),
      showShadow: false,
      borderRadius: BorderRadius.circular(20),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.secondary,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              AppIcons.rocket,
              size: 18,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'test_fresh_mode_hint'.tr,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: mutedColor,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionSkeletonBody extends StatelessWidget {
  const _SessionSkeletonBody();

  static const _placeholderQuestion =
      'Sual mətni burada göstəriləcək və bir neçə sətirdən ibarət ola bilər.';

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.lg,
              AppSpacing.screenHorizontal,
              AppSpacing.lg,
            ),
            children: [
              _QuestionCard(
                text: _placeholderQuestion,
              ),
              const SizedBox(height: AppSpacing.md),
              for (final optionId in ['a', 'b', 'c', 'd'])
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
                  child: QuestionOptionTile(
                    label: 'Cavab variantı $optionId',
                    optionId: optionId,
                    isSelected: false,
                    onTap: null,
                  ),
                ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.sm,
              AppSpacing.screenHorizontal,
              AppSpacing.lg,
            ),
            child: AppButton(
              label: 'test_next_question'.tr,
              onPressed: null,
            ),
          ),
        ),
      ],
    );
  }
}
