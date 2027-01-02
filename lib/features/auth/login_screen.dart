import 'package:hazirol_mobile/features/auth/widgets/auth_loading_overlay.dart';
import 'package:hazirol_mobile/features/onboarding/onboarding_flow_screen.dart';
import 'package:hazirol_mobile/features/auth/register_screen.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_back_button.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/features/auth/forgot_password_screen.dart';
import 'package:hazirol_mobile/features/auth/verify_otp_screen.dart';
import 'package:hazirol_mobile/features/auth/widgets/legal_document_sheet.dart';
import 'package:hazirol_mobile/features/auth/widgets/social_auth_buttons.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen(
      {super.key,
      this.email = '',
      this.trackId,
      this.diagnosticScorePercent,
      this.dailyGoalQuestions,
      this.experienceLevel,
      this.initialXp,
      this.remindersEnabled});
  final String email;
  final String? trackId;
  final int? diagnosticScorePercent, dailyGoalQuestions, initialXp;
  final ExperienceLevel? experienceLevel;
  final bool? remindersEnabled;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;

  String? _emailError;
  String? _passwordError;
  String? _authError;
  bool _obscurePassword = true;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _emailController.text = widget.email;
    _termsRecognizer = TapGestureRecognizer()
      ..onTap = () => _openLegal('TERMS', 'İstifadə qaydaları');
    _privacyRecognizer = TapGestureRecognizer()
      ..onTap = () => _openLegal('PRIVACY', 'Məxfilik siyasəti');
  }

  @override
  void dispose() {
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _openLegal(String type, String title) {
    if (_isBusy) return;
    showLegalDocumentSheet(
      context,
      type: type,
      title: title,
      extras: AppScope.maybeOf(context)?.extrasRepository,
    );
  }

  bool get _canSubmit =>
      !_isBusy &&
      _emailController.text.trim().isNotEmpty &&
      _passwordController.text.isNotEmpty;

  Future<void> _submitEmail() async {
    if (_isBusy) return;
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final looksLikeEmail = !email.contains('@') ||
        RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);

    setState(() {
      _emailError = email.length < 3 || !looksLikeEmail
          ? 'E-poçt və ya istifadəçi adını yoxla'
          : null;
      _passwordError = password.isEmpty ? 'Şifrəni daxil et' : null;
      _authError = null;
    });

    if (_emailError != null || _passwordError != null) return;

    setState(() => _isBusy = true);
    try {
      final error = await AppScope.of(context).authRepository.loginWithEmail(
            email: email,
            password: password,
          );

      if (!mounted) return;
      setState(() => _isBusy = false);

      if (error != null) {
        setState(() => _authError = error);
        return;
      }

      Navigator.of(context).popUntil((route) => route.isFirst);
    } on UnverifiedAccountException catch (e) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => VerifyOtpScreen(email: e.email),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _authError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _authError = 'Giriş zamanı xəta baş verdi. Yenidən cəhd et.';
      });
    }
  }

  Future<void> _handleSocial(Future<void> Function() action) async {
    if (_isBusy) return;
    final auth = AppScope.of(context).authRepository;
    setState(() {
      _isBusy = true;
      _authError = null;
    });
    try {
      await action();
      if (!mounted) return;
      setState(() => _isBusy = false);
      if (auth.isAuthenticated) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _authError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _authError = 'Giriş zamanı xəta baş verdi. Yenidən cəhd et.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = palette.brightness == Brightness.dark;
    final linkColor = isDark ? AppColors.info : const Color(0xFF0369A1);
    final auth = AppScope.of(context).authRepository;
    final validationMessages = [
      if (_emailError != null) _emailError!,
      if (_passwordError != null) _passwordError!,
    ];

    return AuthLoadingOverlay(
      isBusy: _isBusy,
      child: Scaffold(
        appBar: AppBar(
          centerTitle: true,
          leading: const IziBackButton(),
          title: const FittedBox(
              fit: BoxFit.scaleDown, child: Text('Məlumatları daxil et')),
        ),
        body: SafeArea(
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.md,
                    AppSpacing.xl,
                    AppSpacing.xl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (MediaQuery.textScalerOf(context).scale(16) > 20)
                        const Padding(
                            padding: EdgeInsets.only(bottom: 8),
                            child: Text('E-poçt və ya istifadəçi adı')),
                      _GroupedCredentialsCard(
                        emailController: _emailController,
                        passwordController: _passwordController,
                        obscurePassword: _obscurePassword,
                        hasError: validationMessages.isNotEmpty,
                        accentColor: linkColor,
                        onToggleObscure: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        onEmailChanged: (_) => setState(() {
                          _emailError = null;
                          _authError = null;
                        }),
                        onPasswordChanged: (_) => setState(() {
                          _passwordError = null;
                          _authError = null;
                        }),
                        onSubmitted: (_) => _submitEmail(),
                      ),
                      if (validationMessages.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.sm),
                        for (final msg in validationMessages)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Text(
                              msg,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: palette.brightness == Brightness.dark
                                        ? palette.error
                                        : const Color(0xFFC62828),
                                    fontSize: AppFontSize.sm,
                                    fontWeight: FontWeight.w400,
                                  ),
                            ),
                          ),
                      ],
                      if (_authError != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: palette.errorTint,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: Text(
                            _authError!,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: palette.brightness == Brightness.dark
                                      ? palette.error
                                      : const Color(0xFFC62828),
                                ),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      TactileButton(
                        label: 'DAXİL OL',
                        fontWeight: FontWeight.w700,
                        onPressed: _canSubmit ? _submitEmail : null,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Center(
                        child: TextButton(
                          onPressed: _isBusy
                              ? null
                              : () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          const ForgotPasswordScreen(),
                                    ),
                                  );
                                },
                          child: Text(
                            'ŞİFRƏNİ UNUTMUSAN?',
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  fontSize: AppFontSize.sm,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                  color: linkColor,
                                ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Center(
                          child: TextButton(
                              onPressed: _isBusy
                                  ? null
                                  : () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                          builder: (_) => widget.trackId == null
                                              ? const OnboardingFlowScreen()
                                              : RegisterScreen(
                                                  trackId: widget.trackId!,
                                                  dailyGoalQuestions:
                                                      widget.dailyGoalQuestions,
                                                  diagnosticScorePercent: widget
                                                      .diagnosticScorePercent,
                                                  initialXp: widget.initialXp,
                                                  experienceLevel:
                                                      widget.experienceLevel,
                                                  remindersEnabled: widget
                                                      .remindersEnabled))),
                              child: const Text(
                                'Hesab yarat',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ))),
                      const Spacer(),
                      SocialAuthButtons(
                        isBusy: _isBusy,
                        showApple: auth.supportsAppleSignIn,
                        outlinedStyle: true,
                        googleFirst: true,
                        googleLabel: 'GOOGLE İLƏ DAXİL OL',
                        appleLabel: 'APPLE İLƏ DAXİL OL',
                        onAppleTap: () => _handleSocial(() =>
                            auth.signInWithApple(
                                trackId: widget.trackId,
                                diagnosticScorePercent:
                                    widget.diagnosticScorePercent,
                                dailyGoalQuestions: widget.dailyGoalQuestions,
                                experienceLevel: widget.experienceLevel,
                                initialXp: widget.initialXp,
                                remindersEnabled: widget.remindersEnabled)),
                        onGoogleTap: () => _handleSocial(() =>
                            auth.signInWithGoogle(
                                trackId: widget.trackId,
                                diagnosticScorePercent:
                                    widget.diagnosticScorePercent,
                                dailyGoalQuestions: widget.dailyGoalQuestions,
                                experienceLevel: widget.experienceLevel,
                                initialXp: widget.initialXp,
                                remindersEnabled: widget.remindersEnabled)),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                        ),
                        child: Text.rich(
                          TextSpan(
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: palette.muted,
                                  fontSize: AppFontSize.sm,
                                  height: 1.45,
                                ),
                            children: [
                              const TextSpan(
                                text: 'İzi hesabına daxil olmaqla ',
                              ),
                              TextSpan(
                                text: 'İstifadə qaydaları',
                                style: TextStyle(
                                  color: palette.ink,
                                  fontWeight: FontWeight.w500,
                                ),
                                recognizer: _termsRecognizer,
                              ),
                              const TextSpan(text: ' və '),
                              TextSpan(
                                text: 'Məxfilik siyasəti',
                                style: TextStyle(
                                  color: palette.ink,
                                  fontWeight: FontWeight.w500,
                                ),
                                recognizer: _privacyRecognizer,
                              ),
                              const TextSpan(text: ' ilə razılaşırsan.'),
                            ],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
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

class _GroupedCredentialsCard extends StatelessWidget {
  const _GroupedCredentialsCard({
    required this.emailController,
    required this.passwordController,
    required this.obscurePassword,
    required this.hasError,
    required this.accentColor,
    required this.onToggleObscure,
    required this.onEmailChanged,
    required this.onPasswordChanged,
    required this.onSubmitted,
  });

  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final bool hasError;
  final Color accentColor;
  final VoidCallback onToggleObscure;
  final ValueChanged<String> onEmailChanged;
  final ValueChanged<String> onPasswordChanged;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final borderColor = hasError ? palette.error : palette.borderStrong;
    final dividerColor =
        hasError ? palette.error.withValues(alpha: 0.45) : palette.borderStrong;
    final hintStyle = Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: palette.muted,
          fontWeight: FontWeight.w500,
        );
    final inputStyle = Theme.of(context).textTheme.bodyLarge;

    InputDecoration decoration(String hint, {Widget? suffixIcon}) {
      return InputDecoration(
        hintText: hint,
        hintStyle: hintStyle,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        filled: false,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 15,
        ),
        suffixIcon: suffixIcon,
        suffixIconConstraints: suffixIcon != null
            ? const BoxConstraints(minWidth: 48, minHeight: 48)
            : null,
      );
    }

    return AutofillGroup(
      child: Material(
        color: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: borderColor, width: 1.6),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('login_identifier_field'),
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              autofillHints: const [
                AutofillHints.username,
                AutofillHints.email,
              ],
              textAlignVertical: TextAlignVertical.center,
              cursorColor: accentColor,
              style: inputStyle,
              onChanged: onEmailChanged,
              decoration: decoration('E-poçt və ya istifadəçi adı'),
            ),
            Divider(height: 1.6, thickness: 1.6, color: dividerColor),
            TextField(
              key: const Key('login_password_field'),
              controller: passwordController,
              obscureText: obscurePassword,
              enableSuggestions: false,
              autocorrect: false,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              textAlignVertical: TextAlignVertical.center,
              cursorColor: accentColor,
              style: inputStyle,
              onChanged: onPasswordChanged,
              onSubmitted: onSubmitted,
              decoration: decoration(
                'Şifrə',
                suffixIcon: IconButton(
                  tooltip:
                      obscurePassword ? 'Şifrəni göstər' : 'Şifrəni gizlət',
                  onPressed: onToggleObscure,
                  icon: PhosphorIcon(
                    obscurePassword
                        ? PhosphorIconsBold.eye
                        : PhosphorIconsBold.eyeSlash,
                    size: 22,
                    color: accentColor,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
