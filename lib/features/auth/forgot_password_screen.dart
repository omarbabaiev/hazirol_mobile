import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_back_button.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_text_field.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  String? _error;
  bool _sent = false;
  bool _isBusy = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isBusy) return;
    final email = _emailController.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _error = 'Düzgün e-poçt ünvanı yaz');
      return;
    }

    setState(() {
      _error = null;
      _isBusy = true;
    });
    try {
      await AppScope.of(context).authRepository.requestPasswordReset(email);
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _sent = true;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _error = 'Sorğu göndərilmədi. İnterneti yoxla.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      appBar: AppBar(
        leading: const IziBackButton(),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.sm,
              AppSpacing.xl,
              AppSpacing.xxl,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - AppSpacing.sm - AppSpacing.xxl)
                    .clamp(0.0, double.infinity),
              ),
              child: _sent
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                    Container(
                      width: 80,
                      height: 80,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: palette.successTint,
                        shape: BoxShape.circle,
                      ),
                      child: const AppSvgIcon(
                        AppIconAssets.statusCorrect,
                        size: 42,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Link göndərildi!',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Bərpa təlimatını e-poçtuna göndərdik. Məktub görünməsə, spam qovluğunu da yoxla.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: palette.muted),
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    TactileButton(
                      label: 'Girişə qayıt',
                      fontWeight: FontWeight.w700,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Narahat olma, bərpa edək',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'E-poçt ünvanını yaz, sənə şifrəni yeniləmək üçün link göndərək.',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: palette.muted),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    TactileTextField(
                      controller: _emailController,
                      label: 'E-poçt',
                      hintText: 'ad@example.com',
                      prefixIcon: PhosphorIconsDuotone.envelope,
                      keyboardType: TextInputType.emailAddress,
                      errorText: _error,
                      onChanged: (_) {
                        if (_error != null) setState(() => _error = null);
                      },
                      onSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    TactileButton(
                      label: 'Bərpa linki göndər',
                      fontWeight: FontWeight.w700,
                      icon: PhosphorIconsBold.key,
                      onPressed: _isBusy ? null : _submit,
                    ),
                  ],
                ),
            ),
          ),
        ),
      ),
    );
  }
}
