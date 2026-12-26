import 'package:hazirol_mobile/features/onboarding/onboarding_controller.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/mascot_speech_header.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/features/auth/login_screen.dart';
import 'package:hazirol_mobile/features/onboarding/onboarding_flow_screen.dart';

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
    final deps = AppScope.maybeOf(context);
    final auth = deps?.authRepository;
    final resume = auth is MockAuthRepository &&
        deps?.profileStore.read<Map>(OnboardingController.draftKey)?['track'] !=
            null;
    final palette = context.palette;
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
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding:
                        const EdgeInsets.symmetric(vertical: AppSpacing.md),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        MascotCenterStage(
                          mascotSize: 168,
                          spans: [
                            const TextSpan(text: 'Salam, mən '),
                            TextSpan(
                              text: 'İzi',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? AppColors.iziOrange
                                    : const Color(0xFF9C4900),
                              ),
                            ),
                            const TextSpan(
                              text:
                                  '\nGəl, üç qısa sualla sənə uyğun öyrənmə yolunu tapaq.',
                            ),
                          ],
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
              if (auth is MockAuthRepository && auth.hasGuest)
                TextButton(
                    onPressed: auth.resumeGuest,
                    child: const Text(
                      'Qonaq kimi davam et',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    )),
              TactileButton(
                label: resume ? 'QALDIĞIN YERDƏN DAVAM ET' : 'BAŞLA',
                fontWeight: FontWeight.w700,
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
                fontWeight: FontWeight.w700,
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
