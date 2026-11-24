import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/modules/onboarding/onboarding_controller.dart';
import 'package:hazirol_mobile/modules/onboarding/onboarding_illustrations.dart';

class OnboardingIntro extends StatefulWidget {
  const OnboardingIntro({super.key, required this.controller});

  final OnboardingController controller;

  @override
  State<OnboardingIntro> createState() => _OnboardingIntroState();
}

class _OnboardingIntroState extends State<OnboardingIntro> {
  final _pageController = PageController();
  var _page = 0;

  static const _lightSlides = [
    _IntroSlide(
      leadKey: 'onboarding_intro_1_lead',
      highlightKey: 'onboarding_intro_1_highlight',
      illustration: OnboardingIllustration.progress,
      gradient: [
        Color(0xFFE8F1F7),
        AppColors.sage,
        AppColors.lightBackground,
      ],
    ),
    _IntroSlide(
      leadKey: 'onboarding_intro_2_lead',
      highlightKey: 'onboarding_intro_2_highlight',
      illustration: OnboardingIllustration.tests,
      gradient: [
        Color(0xFFD4ECF8),
        Color(0xFFC4E8FF),
        AppColors.lightBackground,
      ],
    ),
    _IntroSlide(
      leadKey: 'onboarding_intro_3_lead',
      highlightKey: 'onboarding_intro_3_highlight',
      illustration: OnboardingIllustration.anywhere,
      gradient: [
        Color(0xFFFFF6E8),
        AppColors.sand,
        AppColors.lightBackground,
      ],
    ),
  ];

  static const _darkSlides = [
    _IntroSlide(
      leadKey: 'onboarding_intro_1_lead',
      highlightKey: 'onboarding_intro_1_highlight',
      illustration: OnboardingIllustration.progress,
      gradient: [
        Color(0xFF152433),
        Color(0xFF0E1620),
        AppColors.darkBackground,
      ],
    ),
    _IntroSlide(
      leadKey: 'onboarding_intro_2_lead',
      highlightKey: 'onboarding_intro_2_highlight',
      illustration: OnboardingIllustration.tests,
      gradient: [
        Color(0xFF123044),
        AppColors.primaryDark,
        AppColors.darkBackground,
      ],
    ),
    _IntroSlide(
      leadKey: 'onboarding_intro_3_lead',
      highlightKey: 'onboarding_intro_3_highlight',
      illustration: OnboardingIllustration.anywhere,
      gradient: [
        Color(0xFF2A2418),
        Color(0xFF1A2430),
        AppColors.darkBackground,
      ],
    ),
  ];

  List<_IntroSlide> get _slides {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? _darkSlides : _lightSlides;
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _handleNext() {
    if (_page < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeInOut,
      );
    } else {
      widget.controller.nextPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _pageController,
                builder: (context, _) {
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: _blendedGradient(),
                      ),
                    ),
                  );
                },
              ),
            ),
            PageView.builder(
              controller: _pageController,
              itemCount: _slides.length,
              onPageChanged: (index) => setState(() => _page = index),
              itemBuilder: (context, index) =>
                  _SlidePage(slide: _slides[index]),
            ),
            Positioned(
              top: 0,
              right: 16,
              child: SafeArea(
                child: TextButton(
                  onPressed: widget.controller.nextPage,
                  child: Text(
                    'skip'.tr,
                    style: TextStyle(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _Dots(
                        count: _slides.length,
                        index: _page,
                        isDark: isDark,
                        onTap: (i) => _pageController.animateToPage(
                          i,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppButton(
                        label: _page == _slides.length - 1
                            ? 'onboarding_get_started'.tr
                            : 'next'.tr,
                        onPressed: _handleNext,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppButton(
                        label: 'login'.tr,
                        isOutlined: true,
                        onPressed: () => widget.controller.completeOnboarding(
                          skipped: true,
                          animated: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Color> _blendedGradient() {
    final raw = _pageController.hasClients
        ? (_pageController.page ?? _page.toDouble())
        : _page.toDouble();
    final page = raw.clamp(0.0, (_slides.length - 1).toDouble());
    final from = page.floor();
    final to = page.ceil();
    final t = page - from;

    return [
      for (var i = 0; i < _slides[from].gradient.length; i++)
        Color.lerp(_slides[from].gradient[i], _slides[to].gradient[i], t)!,
    ];
  }
}

class _SlidePage extends StatelessWidget {
  const _SlidePage({required this.slide});

  final _IntroSlide slide;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? AppColors.darkText : AppColors.lightText;

    return Stack(
      fit: StackFit.expand,
      children: [
        Align(
          alignment: const Alignment(0, -0.42),
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.42,
            child: OnboardingIllustrationView(type: slide.illustration),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 210),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                slide.leadKey.tr,
                style: textTheme.headlineMedium?.copyWith(
                  color: titleColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 34,
                  height: 1.05,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 8),
              Transform.rotate(
                angle: -0.04,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.secondary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 2,
                    ),
                    child: Text(
                      slide.highlightKey.tr,
                      style: textTheme.headlineMedium?.copyWith(
                        color: const Color(0xFF0F172A),
                        fontWeight: FontWeight.w700,
                        fontSize: 34,
                        height: 1.15,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'onboarding_intro_subtitle'.tr,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary(isDark),
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({
    required this.count,
    required this.index,
    required this.isDark,
    required this.onTap,
  });

  final int count;
  final int index;
  final bool isDark;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onTap(i),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: i == index ? 10 : 7,
                height: i == index ? 10 : 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (isDark ? Colors.white : AppColors.primary).withValues(
                    alpha: i == index ? 1 : 0.35,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _IntroSlide {
  const _IntroSlide({
    required this.leadKey,
    required this.highlightKey,
    required this.illustration,
    required this.gradient,
  });

  final String leadKey;
  final String highlightKey;
  final OnboardingIllustration illustration;
  final List<Color> gradient;
}
