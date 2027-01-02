import 'package:hazirol_mobile/features/auth/login_screen.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_back_button.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_otp_input.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';

class VerifyOtpScreen extends StatefulWidget {
  const VerifyOtpScreen({
    super.key,
    required this.email,
  });

  final String email;

  @override
  State<VerifyOtpScreen> createState() => _VerifyOtpScreenState();
}

class _VerifyOtpScreenState extends State<VerifyOtpScreen> {
  final _otpController = TextEditingController();
  String? _error;
  String? _infoMessage;
  bool _isVerifying = false;
  bool _isResending = false;
  int _resendCooldownSeconds = 0;
  Timer? _resendTimer;

  @override
  void initState() {
    super.initState();
    _startResendCooldown(notify: false);
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  void _startResendCooldown({bool notify = true}) {
    _resendTimer?.cancel();
    if (notify) {
      setState(() => _resendCooldownSeconds = 60);
    } else {
      _resendCooldownSeconds = 60;
    }
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _resendCooldownSeconds = 0);
      } else {
        setState(() => _resendCooldownSeconds--);
      }
    });
  }

  Future<void> _verify() async {
    if (_isVerifying || _isResending) return;
    final code = _otpController.text.trim();
    if (code.length < 6) {
      setState(() => _error = 'Zəhmət olmasa 6 rəqəmli kodu tam daxil et.');
      return;
    }

    final auth = AppScope.of(context).authRepository;
    final demoHint = auth.demoOtpHint;

    setState(() {
      _error = null;
      _infoMessage = null;
      _isVerifying = true;
    });

    try {
      final ok = await auth.verifyOtp(
        email: widget.email,
        code: code,
      );

      if (!mounted) return;
      setState(() => _isVerifying = false);

      if (ok) {
        AppHaptics.success();
        Navigator.of(context).popUntil((route) => route.isFirst);
      } else {
        AppHaptics.error();
        setState(
          () => _error = demoHint != null
              ? 'Kod uyğun gəlmədi, bir də yoxla (demo: $demoHint).'
              : 'Kod uyğun gəlmədi, bir də yoxla.',
        );
      }
    } on OtpVerifiedLoginRequiredException catch (e) {
      if (!mounted) return;
      setState(() {
        _isVerifying = false;
        _error = null;
        _infoMessage = e.message;
      });
      showIziNotice(context, e.message);
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
            builder: (_) => LoginScreen(email: widget.email)),
        (route) => route.isFirst,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isVerifying = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isVerifying = false;
        _error = 'Təsdiq zamanı xəta baş verdi. Yenidən cəhd et.';
      });
    }
  }

  Future<void> _resend() async {
    if (_isVerifying || _isResending || _resendCooldownSeconds > 0) return;
    final auth = AppScope.of(context).authRepository;
    final demoHint = auth.demoOtpHint;

    setState(() {
      _isResending = true;
      _error = null;
      _infoMessage = null;
    });

    try {
      await auth.resendOtp(widget.email);
      if (!mounted) return;
      setState(() {
        _isResending = false;
        _infoMessage = demoHint != null
            ? 'Yeni kod göndərildi! (Demo: $demoHint)'
            : 'Yeni təsdiq kodu e-poçtuna göndərildi!';
      });
      _startResendCooldown();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isResending = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isResending = false;
        _error = 'Kod göndərilmədi. İnterneti yoxla.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final demoHint = AppScope.of(context).authRepository.demoOtpHint;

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
                'E-poçtunu yoxla',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${widget.email} ünvanına 6 rəqəmli təsdiq kodu göndərdik.',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: palette.muted),
              ),
              if (demoHint != null) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: palette.primaryTint,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AppSvgIcon(
                        AppIconAssets.shieldVerify,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                          child: Text(
                        'Demo təsdiq kodu: $demoHint',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: palette.brightness == Brightness.dark
                                  ? palette.primary
                                  : const Color(0xFF9C4900),
                              fontSize: AppFontSize.sm,
                            ),
                      )),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              TactileOtpInput(
                controller: _otpController,
                onCompleted: (_) => _verify(),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
              ),
              TextButton(
                  onPressed: _isVerifying || _isResending
                      ? null
                      : () => Navigator.of(context).pop(),
                  child: const Text(
                    'E-poçtu dəyiş',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  )),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  _error!,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: palette.brightness == Brightness.dark
                            ? palette.error
                            : const Color(0xFFC62828),
                      ),
                ),
              ],
              if (_infoMessage != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  _infoMessage!,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: palette.brightness == Brightness.dark
                            ? palette.success
                            : const Color(0xFF2F7A00),
                      ),
                ),
              ],
              const SizedBox(height: AppSpacing.xxl),
              TactileButton(
                label: 'Təsdiqlə',
                fontWeight: FontWeight.w700,
                onPressed: _isVerifying || _isResending ? null : _verify,
              ),
              const SizedBox(height: AppSpacing.md),
              Center(
                child: TextButton(
                  onPressed: (_isVerifying ||
                          _isResending ||
                          _resendCooldownSeconds > 0)
                      ? null
                      : _resend,
                  child: Text(
                    _resendCooldownSeconds > 0
                        ? 'Yenidən göndər ($_resendCooldownSeconds s)'
                        : 'Kod gəlmədi? Yenidən göndər',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: (_isVerifying ||
                                  _isResending ||
                                  _resendCooldownSeconds > 0)
                              ? palette.muted
                              : (palette.brightness == Brightness.dark
                                  ? palette.primary
                                  : const Color(0xFF9C4900)),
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
