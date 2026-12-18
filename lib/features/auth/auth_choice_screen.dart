import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/mascot_speech_header.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/exam_track.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/features/auth/login_screen.dart';
import 'package:hazirol_mobile/features/auth/register_screen.dart';
import 'package:hazirol_mobile/features/auth/widgets/social_auth_buttons.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

class AuthChoiceScreen extends StatefulWidget {
  const AuthChoiceScreen({
    super.key,
    required this.track,
    required this.diagnosticScorePercent,
    this.dailyGoalQuestions = 20,
    this.experienceLevel = ExperienceLevel.beginner,
    this.earnedXp = 30,
    this.remindersEnabled = false,
  });

  final ExamTrack track;
  final int diagnosticScorePercent;
  final int dailyGoalQuestions;
  final ExperienceLevel experienceLevel;
  final int earnedXp;
  final bool remindersEnabled;

  @override
  State<AuthChoiceScreen> createState() => _AuthChoiceScreenState();
}

class _AuthChoiceScreenState extends State<AuthChoiceScreen> {
  bool _isBusy = false;

  Future<void> _handleSocial(Future<void> Function() action) async {
    if (_isBusy) return;
    final auth = AppScope.of(context).authRepository;
    setState(() => _isBusy = true);
    try {
      await action();
      if (!mounted) return;
      setState(() => _isBusy = false);
      if (auth.isAuthenticated) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Giriş zamanı xəta baş verdi. Yenidən cəhd et.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final accent = palette.accentFor(widget.track.accentKey);
    final auth = AppScope.of(context).authRepository;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => Navigator.of(context).pop(),
          icon: const PhosphorIcon(PhosphorIconsBold.caretLeft),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.xxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MascotSpeechHeader(
                accent: accent,
                mood: MascotMood.wink,
                message: 'Məşqlərə davam etmək üçün hesab yarat.',
                subtitle: auth.demoOtpHint != null
                    ? 'Bu sınaq versiyasında nəticələr cihazında saxlanır.'
                    : 'Nəticələrin hesabında təhlükəsiz saxlanılır.',
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  _EarnedBadge(
                    svgAsset: AppIconAssets.streakFlame,
                    label: '1 günlük seriya',
                    tint: palette.warningTint,
                  ),
                  _EarnedBadge(
                    svgAsset: AppIconAssets.xpGem,
                    label: '+${widget.earnedXp} XP',
                    tint: accent.tint(palette.brightness),
                  ),
                  _EarnedBadge(
                    svgAsset: AppIconAssets.statusCorrect,
                    label: '${widget.dailyGoalQuestions} sual/gün',
                    tint: palette.successTint,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxl),
              SocialAuthButtons(
                isBusy: _isBusy,
                showApple: auth.supportsAppleSignIn,
                onAppleTap: () => _handleSocial(
                  () => auth.signInWithApple(
                    trackId: widget.track.id,
                    diagnosticScorePercent: widget.diagnosticScorePercent,
                    dailyGoalQuestions: widget.dailyGoalQuestions,
                    experienceLevel: widget.experienceLevel,
                    initialXp: widget.earnedXp,
                    remindersEnabled: widget.remindersEnabled,
                  ),
                ),
                onGoogleTap: () => _handleSocial(
                  () => auth.signInWithGoogle(
                    trackId: widget.track.id,
                    diagnosticScorePercent: widget.diagnosticScorePercent,
                    dailyGoalQuestions: widget.dailyGoalQuestions,
                    experienceLevel: widget.experienceLevel,
                    initialXp: widget.earnedXp,
                    remindersEnabled: widget.remindersEnabled,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(child: Divider(color: palette.borderStrong)),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Text(
                      'və ya',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: palette.muted),
                    ),
                  ),
                  Expanded(child: Divider(color: palette.borderStrong)),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              TactileButton(
                label: 'E-poçt ilə qeydiyyat',
                icon: PhosphorIconsDuotone.envelope,
                backgroundColor: accent.primary,
                shadowColor: accent.shadow,
                onPressed: _isBusy
                    ? null
                    : () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => RegisterScreen(
                              trackId: widget.track.id,
                              diagnosticScorePercent:
                                  widget.diagnosticScorePercent,
                              dailyGoalQuestions: widget.dailyGoalQuestions,
                              experienceLevel: widget.experienceLevel,
                              initialXp: widget.earnedXp,
                              remindersEnabled: widget.remindersEnabled,
                            ),
                          ),
                        );
                      },
              ),
              const SizedBox(height: AppSpacing.xl),
              Center(
                child: TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const LoginScreen(),
                      ),
                    );
                  },
                  child: Text(
                    'Artıq hesabın var? Daxil ol',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: palette.primary,
                        ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EarnedBadge extends StatelessWidget {
  const _EarnedBadge({
    required this.svgAsset,
    required this.label,
    required this.tint,
  });

  final String svgAsset;
  final String label;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppSvgIcon(svgAsset, size: 16),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: context.palette.ink,
                  fontSize: 12,
                ),
          ),
        ],
      ),
    );
  }
}
