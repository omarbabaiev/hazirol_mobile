import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/otp_digits_controller.dart';
import 'package:hazirol_mobile/modules/auth/widgets/auth_screen.dart';

class AppOtpInput extends StatelessWidget {
  const AppOtpInput({
    super.key,
    required this.controller,
    this.hasError = false,
    this.onSubmit,
  });

  final OtpDigitsController controller;
  final bool hasError;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var index = 0; index < OtpDigitsController.length; index++) ...[
          if (index == 3)
            const SizedBox(width: AppSpacing.md)
          else if (index > 0)
            const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _OtpDigitBox(
              index: index,
              controller: controller,
              hasError: hasError,
              onSubmit: onSubmit,
            ),
          ),
        ],
      ],
    );
  }
}

class _OtpDigitBox extends StatelessWidget {
  const _OtpDigitBox({
    required this.index,
    required this.controller,
    required this.hasError,
    this.onSubmit,
  });

  final int index;
  final OtpDigitsController controller;
  final bool hasError;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    final focusNode = controller.digitFocusNodes[index];
    final field = controller.digitControllers[index];

    return ListenableBuilder(
      listenable: Listenable.merge([focusNode, field]),
      builder: (context, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final focused = focusNode.hasFocus;
        final borderColor = hasError
            ? AppColors.error
            : focused
                ? AppColors.primary
                : AppColors.border(isDark);

        return AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AuthScreen.fieldFillOf(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: borderColor,
              width: hasError || focused ? 1.5 : 1,
            ),
          ),
          child: TextField(
            controller: field,
            focusNode: focusNode,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            textInputAction: index == OtpDigitsController.length - 1
                ? TextInputAction.done
                : TextInputAction.next,
            autofillHints:
                index == 0 ? const [AutofillHints.oneTimeCode] : null,
            enableSuggestions: false,
            autocorrect: false,
            showCursor: true,
            cursorColor: AppColors.primary,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.1,
                  color: AuthScreen.fieldStyle(context).color,
                ),
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(OtpDigitsController.length),
            ],
            decoration: const InputDecoration(
              filled: true,
              fillColor: Colors.transparent,
              isCollapsed: true,
              counterText: '',
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
            ),
            onChanged: (value) => controller.onDigitChanged(index, value),
            onSubmitted: (_) {
              if (index < OtpDigitsController.length - 1) {
                controller.digitFocusNodes[index + 1].requestFocus();
              } else {
                onSubmit?.call();
              }
            },
          ),
        );
      },
    );
  }
}
