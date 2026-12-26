import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

/// 6-digit OTP input rendered as tactile rounded digit boxes backed by one
/// [TextField] so paste, backspace, AutoFill, and widget tests work reliably.
class TactileOtpInput extends StatefulWidget {
  const TactileOtpInput({
    super.key,
    required this.controller,
    this.length = 6,
    this.onChanged,
    this.onCompleted,
  });

  final TextEditingController controller;
  final int length;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;

  @override
  State<TactileOtpInput> createState() => _TactileOtpInputState();
}

class _TactileOtpInputState extends State<TactileOtpInput> {
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextUpdate);
    _focusNode.addListener(_onTextUpdate);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextUpdate);
    _focusNode.removeListener(_onTextUpdate);
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextUpdate() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final code = widget.controller.text;

    return Semantics(
      label: 'Təsdiq kodu',
      value: code,
      textField: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _focusNode.requestFocus(),
        child: Stack(
          alignment: Alignment.center,
          children: [
            ExcludeSemantics(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < widget.length; i++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: i == 0 ? 0 : 4,
                          right: i == widget.length - 1 ? 0 : 4,
                        ),
                        child: _DigitBox(
                          digit: i < code.length ? code[i] : '',
                          isActive: _focusNode.hasFocus &&
                              (i == code.length ||
                                  (code.length == widget.length &&
                                      i == widget.length - 1)),
                          palette: palette,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Opacity(
              opacity: 0,
              child: TextField(
                controller: widget.controller,
                focusNode: _focusNode,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(widget.length),
                ],
                onChanged: (value) {
                  widget.onChanged?.call(value);
                  if (value.length == widget.length) {
                    widget.onCompleted?.call(value);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DigitBox extends StatelessWidget {
  const _DigitBox({
    required this.digit,
    required this.isActive,
    required this.palette,
  });

  final String digit;
  final bool isActive;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final filled = digit.isNotEmpty;
    final borderColor = isActive
        ? palette.primary
        : (filled ? palette.primary.withValues(alpha: 0.55) : palette.borderStrong);

    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 120),
      constraints: const BoxConstraints(minHeight: 56),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: filled ? palette.primaryTint : palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: borderColor,
          width: isActive ? 2.2 : 1.8,
        ),
      ),
      child: Text(
        digit,
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: palette.ink,
            ),
      ),
    );
  }
}
