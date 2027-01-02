import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// Rounded, friendly input field matching the Hazırol tactile design system.
class TactileTextField extends StatefulWidget {
  const TactileTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hintText,
    this.prefixIcon,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.textCapitalization = TextCapitalization.none,
  });

  final TextEditingController controller;
  final String label;
  final String? hintText;
  final IconData? prefixIcon;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final TextCapitalization textCapitalization;

  @override
  State<TactileTextField> createState() => _TactileTextFieldState();
}

class _TactileTextFieldState extends State<TactileTextField> {
  late bool _obscured = widget.obscureText;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hasError =
        widget.errorText != null && widget.errorText!.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Text(
            widget.label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontSize: AppFontSize.sm,
                  color: palette.ink,
                ),
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          label: widget.label,
          textField: true,
          child: TextField(
          controller: widget.controller,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          textCapitalization: widget.textCapitalization,
          obscureText: _obscured,
          enableSuggestions: !widget.obscureText,
          autocorrect: !widget.obscureText &&
              widget.keyboardType != TextInputType.emailAddress,
          autofocus: widget.autofocus,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          style: Theme.of(context).textTheme.bodyLarge,
          decoration: InputDecoration(
            hintText: widget.hintText,
            hintStyle: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: palette.muted),
            filled: true,
            fillColor: palette.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md + 2,
            ),
            prefixIcon: widget.prefixIcon != null
                ? PhosphorIcon(
                    widget.prefixIcon!,
                    size: 20,
                    color: palette.muted,
                  )
                : null,
            suffixIcon: widget.obscureText
                ? IconButton(
                    onPressed: () => setState(() => _obscured = !_obscured),
                    tooltip: _obscured ? 'Şifrəni göstər' : 'Şifrəni gizlət',
                    icon: PhosphorIcon(
                      _obscured
                          ? PhosphorIconsBold.eye
                          : PhosphorIconsBold.eyeSlash,
                      size: 20,
                      color: palette.muted,
                    ),
                  )
                : null,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              borderSide: BorderSide(
                color: hasError ? palette.error : palette.borderStrong,
                width: 1.8,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              borderSide: BorderSide(
                color: hasError ? palette.error : palette.primary,
                width: 2.2,
              ),
            ),
          ),
        ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Text(
              widget.errorText!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: palette.error,
                    fontSize: AppFontSize.xs,
                    fontWeight: FontWeight.w400,
                  ),
            ),
          ),
        ],
      ],
    );
  }
}
