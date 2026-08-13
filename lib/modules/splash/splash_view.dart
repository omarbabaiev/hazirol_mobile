import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_logo.dart';
import 'package:hazirol_mobile/modules/splash/splash_controller.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView>
    with TickerProviderStateMixin {
  late final SplashController _controller;
  late final AnimationController _fadeCtrl;
  late final AnimationController _progressCtrl;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = Get.put(SplashController());
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    _fade = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();
    _progressCtrl.forward();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _progressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : Colors.white;
    final titleColor = isDark ? AppColors.darkText : AppColors.lightText;
    final muted = AppColors.textSecondary(isDark);
    final track = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFFE8E8E8);
    final fill = isDark ? AppColors.primaryLight : AppColors.primary;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final topInset = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: bg,
        body: SizedBox.expand(
          child: FadeTransition(
            opacity: _fade,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.xl,
                topInset + AppSpacing.lg,
                AppSpacing.xl,
                bottomInset + AppSpacing.xl,
              ),
              child: Column(
                children: [
                  const Spacer(flex: 3),
                  const AppLogo(size: 112, showRings: true),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    '${'app_name'.tr}.',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: titleColor,
                          letterSpacing: -0.6,
                          fontSize: 34,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(
                    width: 88,
                    height: 2,
                    child: AnimatedBuilder(
                      animation: _progressCtrl,
                      builder: (context, _) {
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(1),
                          child: LinearProgressIndicator(
                            value: Curves.easeInOut.transform(
                              _progressCtrl.value,
                            ),
                            minHeight: 2,
                            backgroundColor: track,
                            color: fill,
                          ),
                        );
                      },
                    ),
                  ),
                  const Spacer(flex: 2),
                  Text(
                    _controller.quoteKey.tr,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: muted,
                          fontWeight: FontWeight.w500,
                          fontStyle: FontStyle.italic,
                          height: 1.5,
                          fontSize: 17,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    '— ${_controller.authorKey.tr}',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: titleColor,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.1,
                        ),
                  ),
                  const Spacer(flex: 3),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
