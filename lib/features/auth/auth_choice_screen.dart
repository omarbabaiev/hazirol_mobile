import 'package:hazirol_mobile/features/auth/widgets/auth_loading_overlay.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_back_button.dart';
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
      showIziNotice(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      showIziNotice(context, 'Giriş zamanı xəta baş verdi. Yenidən cəhd et.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final accent = palette.accentFor(widget.track.accentKey);
    final auth = AppScope.of(context).authRepository;

    return AuthLoadingOverlay(
      isBusy: _isBusy,
      child: Scaffold(
        appBar: AppBar(
          leading: const IziBackButton(),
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
                  message: auth is MockAuthRepository
                      ? 'Necə davam etmək istəyirsən?'
                      : 'İmtahana hazırlaşmaq üçün qeydiyyatdan keç.',
                ),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _EarnedBadge(
                      svgAsset: AppIconAssets.streakFlame,
                      label: 'İlkin yoxlama',
                      tint: palette.warningTint,
                    ),
                    _EarnedBadge(
                      svgAsset: AppIconAssets.xpBolt,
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
                if (auth is MockAuthRepository)
                  Center(
                      child: TextButton(
                    onPressed: _isBusy
                        ? null
                        : () => _handleSocial(() => auth.continueAsGuest(
                            trackId: widget.track.id,
                            dailyGoalQuestions: widget.dailyGoalQuestions,
                            diagnosticScorePercent:
                                widget.diagnosticScorePercent,
                            initialXp: widget.earnedXp,
                            experienceLevel: widget.experienceLevel,
                            remindersEnabled: widget.remindersEnabled)),
                    child: Text(
                      auth.hasGuest
                          ? 'Mövcud qonaq hesabına qayıt'
                          : 'Qonaq kimi davam et · Sonra qeydiyyat',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  )),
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
                  fontWeight: FontWeight.w700,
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
                    onPressed: _isBusy
                        ? null
                        : () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => LoginScreen(
                                    trackId: widget.track.id,
                                    diagnosticScorePercent:
                                        widget.diagnosticScorePercent,
                                    dailyGoalQuestions:
                                        widget.dailyGoalQuestions,
                                    experienceLevel: widget.experienceLevel,
                                    initialXp: widget.earnedXp,
                                    remindersEnabled: widget.remindersEnabled),
                              ),
                            );
                          },
                    child: Text.rich(
                      TextSpan(
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: palette.ink,
                            ),
                        children: [
                          const TextSpan(text: 'Artıq hesabın var? '),
                          TextSpan(
                            text: 'Daxil ol',
                            style: TextStyle(
                              color: palette.brightness == Brightness.dark
                                  ? palette.primary
                                  : const Color(0xFF9C4900),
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
                  fontSize: AppFontSize.xs,
                ),
          ),
        ],
      ),
    );
  }
}
