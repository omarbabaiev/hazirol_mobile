import 'package:hazirol_mobile/core/sounds.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/mascot_speech_header.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/features/auth/login_screen.dart';
import 'package:hazirol_mobile/features/onboarding/onboarding_flow_screen.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Sfx.iziHello.play();
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final deps = AppScope.of(context);
    final isDark = palette.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Semantics(
                  button: true,
                  label: isDark ? 'İşıqlı tema' : 'Tünd tema',
                  child: InkWell(
                    key: const Key('welcome_theme_toggle'),
                    onTap: () =>
                        deps.themeController.toggle(palette.brightness),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: palette.borderStrong,
                          width: 1.5,
                        ),
                      ),
                      child: PhosphorIcon(
                        isDark
                            ? PhosphorIconsDuotone.sun
                            : PhosphorIconsDuotone.moon,
                        size: 20,
                        color: palette.ink,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding:
                        const EdgeInsets.symmetric(vertical: AppSpacing.md),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const MascotCenterStage(
                          mascotSize: 168,
                          message:
                              'Salam, mən İziyəm!\nGəl, üç qısa sualla sənə uyğun öyrənmə yolunu tapaq.',
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Hazır Ol!',
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .displayLarge
                              ?.copyWith(
                                color: isDark
                                    ? palette.primary
                                    : AppColors.secondaryDark,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              TactileButton(
                label: 'BAŞLA',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const OnboardingFlowScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TactileButton(
                label: 'ARTIQ HESABIM VAR',
                variant: TactileButtonVariant.neutral,
                foregroundColor:
                    isDark ? palette.primary : AppColors.secondaryDark,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const LoginScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
