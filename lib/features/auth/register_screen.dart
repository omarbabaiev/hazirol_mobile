import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_back_button.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_text_field.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/features/auth/verify_otp_screen.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    super.key,
    required this.trackId,
    this.diagnosticScorePercent,
    this.dailyGoalQuestions,
    this.experienceLevel,
    this.initialXp,
    this.remindersEnabled,
  });

  final String trackId;
  final int? diagnosticScorePercent;
  final int? dailyGoalQuestions;
  final ExperienceLevel? experienceLevel;
  final int? initialXp;
  final bool? remindersEnabled;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _surnameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _nameError;
  String? _surnameError;
  String? _emailError;
  String? _passwordError;
  String? _serverError;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _surnameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final name = _nameController.text.trim();
    final surname = _surnameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

    setState(() {
      _nameError = name.isEmpty
          ? 'Adını yazmağı unutma'
          : (name.length < 2 || name.length > 50
              ? 'Ad 2-50 simvol arasında olmalıdır'
              : null);
      _surnameError =
          (surname.isNotEmpty && (surname.length < 2 || surname.length > 50))
              ? 'Soyad 2-50 simvol arasında olmalıdır'
              : null;
      _emailError =
          !emailRegex.hasMatch(email) ? 'Düzgün e-poçt ünvanı daxil et' : null;
      _passwordError =
          password.length < 8 ? 'Şifrə ən azı 8 simvol olsun' : null;
      _serverError = null;
    });

    if (_nameError != null ||
        _surnameError != null ||
        _emailError != null ||
        _passwordError != null) {
      return;
    }

    setState(() => _isSubmitting = true);
    final auth = AppScope.of(context).authRepository;
    final error = await auth.registerWithEmail(
      name: name,
      surname: surname,
      email: email,
      password: password,
      trackId: widget.trackId,
      diagnosticScorePercent: widget.diagnosticScorePercent,
      dailyGoalQuestions: widget.dailyGoalQuestions,
      experienceLevel: widget.experienceLevel,
      initialXp: widget.initialXp,
      remindersEnabled: widget.remindersEnabled,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (error != null) {
      setState(() => _serverError = error);
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VerifyOtpScreen(email: email),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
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
              Text(
                'Gəl hesabını açaq!',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Cəmi bir neçə məlumat — sonra e-poçtunu 6 rəqəmli kodla təsdiqləyəcəyik.',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: palette.muted),
              ),
              const SizedBox(height: AppSpacing.xl),
              TactileTextField(
                controller: _nameController,
                label: 'Ad',
                hintText: 'Məsələn: Aysel',
                prefixIcon: PhosphorIconsDuotone.user,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                errorText: _nameError,
                onChanged: (_) {
                  if (_nameError != null || _serverError != null) {
                    setState(() {
                      _nameError = null;
                      _serverError = null;
                    });
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TactileTextField(
                controller: _surnameController,
                label: 'Soyad (opsional)',
                hintText: 'Məsələn: Məmmədova',
                prefixIcon: PhosphorIconsDuotone.user,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                errorText: _surnameError,
                onChanged: (_) {
                  if (_surnameError != null || _serverError != null) {
                    setState(() {
                      _surnameError = null;
                      _serverError = null;
                    });
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TactileTextField(
                controller: _emailController,
                label: 'E-poçt',
                hintText: 'ad@example.com',
                prefixIcon: PhosphorIconsDuotone.envelope,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                errorText: _emailError,
                onChanged: (_) {
                  if (_emailError != null || _serverError != null) {
                    setState(() {
                      _emailError = null;
                      _serverError = null;
                    });
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TactileTextField(
                controller: _passwordController,
                label: 'Şifrə',
                hintText: 'Ən azı 8 simvol',
                prefixIcon: PhosphorIconsDuotone.lock,
                obscureText: true,
                textInputAction: TextInputAction.done,
                errorText: _passwordError,
                onChanged: (_) {
                  if (_passwordError != null || _serverError != null) {
                    setState(() {
                      _passwordError = null;
                      _serverError = null;
                    });
                  }
                },
                onSubmitted: (_) => _submit(),
              ),
              if (_serverError != null) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: palette.errorTint,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Text(
                    _serverError!,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: palette.error),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xxl),
              TactileButton(
                label: 'Davam et',
                fontWeight: FontWeight.w700,
                onPressed: _isSubmitting ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
