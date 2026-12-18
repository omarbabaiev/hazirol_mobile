import 'package:hazirol_mobile/core/sounds.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/network_image_view.dart';

enum OptionCardState { idle, selected, correct, incorrect, dimmed }

/// Tactile A/B/C/D answer option card with pressable 3D lip and state styling.
class TactileOptionCard extends StatefulWidget {
  const TactileOptionCard({
    super.key,
    required this.labelId,
    required this.text,
    required this.state,
    this.imageUrl,
    this.accentColor,
    this.onTap,
  });

  final String labelId;
  final String text;
  final OptionCardState state;
  final String? imageUrl;
  final Color? accentColor;
  final VoidCallback? onTap;

  @override
  State<TactileOptionCard> createState() => _TactileOptionCardState();
}

class _TactileOptionCardState extends State<TactileOptionCard> {
  static const double _lipHeight = 3;
  bool _isPressed = false;

  bool get _canTap => widget.onTap != null;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final style = _resolveStyle(palette);
    final correct = widget.state == OptionCardState.correct;
    final depressed = _isPressed && _canTap;
    final animate = !MediaQuery.disableAnimationsOf(context);
    final topOffset = depressed ? _lipHeight : 0.0;
    final bottomLip = depressed ? 0.0 : _lipHeight;

    return TweenAnimationBuilder<double>(
        key: ValueKey(correct),
        tween: Tween(begin: 0, end: 1),
        duration: correct && animate
            ? const Duration(milliseconds: 380)
            : Duration.zero,
        builder: (context, t, child) {
          final pulse = t < .32
              ? Curves.easeOut.transform(t / .32)
              : 1 - Curves.easeInOut.transform((t - .32) / .68);
          return Transform.scale(scale: 1 + .025 * pulse, child: child);
        },
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 180),
          opacity: widget.state == OptionCardState.dimmed ? 0.55 : 1,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown:
                _canTap ? (_) => setState(() => _isPressed = true) : null,
            onTapUp: _canTap ? (_) => setState(() => _isPressed = false) : null,
            onTapCancel:
                _canTap ? () => setState(() => _isPressed = false) : null,
            onTap: _canTap
                ? () {
                    Sfx.uiOptionSelect.play();
                    AppHaptics.select();
                    widget.onTap?.call();
                  }
                : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              curve: Curves.easeOut,
              margin: EdgeInsets.only(top: topOffset, bottom: bottomLip),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm + 3,
              ),
              decoration: BoxDecoration(
                color: style.background,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: style.border, width: 2),
                boxShadow: bottomLip > 0
                    ? [
                        BoxShadow(
                          color: style.border,
                          offset: Offset(0, bottomLip),
                          blurRadius: 0,
                          spreadRadius: 0,
                        ),
                      ]
                    : null,
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: style.badgeBackground,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: style.badgeBorder, width: 1.5),
                    ),
                    child: Text(
                      widget.labelId,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: style.badgeForeground,
                            fontSize: 14,
                          ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.text.isNotEmpty)
                          Text(
                            widget.text,
                            style:
                                Theme.of(context).textTheme.bodyLarge?.copyWith(
                                      color: style.textColor,
                                      fontWeight: correct
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                    ),
                          ),
                        if (widget.imageUrl != null &&
                            widget.imageUrl!.trim().isNotEmpty) ...[
                          if (widget.text.isNotEmpty) const SizedBox(height: 6),
                          NetworkImageView(
                            url: widget.imageUrl,
                            maxHeight: 84,
                            borderRadius: AppRadius.sm,
                            enableZoom: false,
                            semanticLabel: 'Variant ${widget.labelId} şəkli',
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  SizedBox.square(
                      dimension: 26,
                      child: style.trailingSvg == null
                          ? null
                          : TweenAnimationBuilder<double>(
                              tween: Tween(begin: .4, end: 1),
                              duration: animate
                                  ? const Duration(milliseconds: 320)
                                  : Duration.zero,
                              curve: Curves.easeOutBack,
                              builder: (_, scale, child) =>
                                  Transform.scale(scale: scale, child: child),
                              child: AppSvgIcon(style.trailingSvg!,
                                  size: 26,
                                  semanticLabel:
                                      correct ? 'Düzgün cavab' : 'Səhv cavab'),
                            )),
                ],
              ),
            ),
          ),
        ));
  }

  _OptionStyle _resolveStyle(AppPalette palette) {
    final activeAccent = widget.accentColor ?? palette.primary;
    final isDark = palette.brightness == Brightness.dark;
    // An opaque fill keeps the raised edge from showing through the card.
    final selectedBg = Color.alphaBlend(
      activeAccent.withValues(alpha: isDark ? 0.16 : 0.12),
      palette.surface,
    );

    return switch (widget.state) {
      OptionCardState.idle || OptionCardState.dimmed => _OptionStyle(
          background: palette.surface,
          border: palette.borderStrong,
          badgeBackground: palette.canvas,
          badgeBorder: palette.borderStrong,
          badgeForeground: palette.muted,
          textColor: palette.ink,
        ),
      OptionCardState.selected => _OptionStyle(
          background: selectedBg,
          border: activeAccent,
          badgeBackground: activeAccent,
          badgeBorder: activeAccent,
          badgeForeground: activeAccent.computeLuminance() > .18
              ? AppColors.darkBackground
              : Colors.white,
          textColor: palette.ink,
        ),
      OptionCardState.correct => _OptionStyle(
          background: palette.successTint,
          border: palette.success,
          badgeBackground: palette.success,
          badgeBorder: palette.success,
          badgeForeground: const Color(0xFF153505),
          textColor: isDark ? const Color(0xFFB2F77B) : const Color(0xFF255D03),
          trailingSvg: AppIconAssets.statusCorrect,
        ),
      OptionCardState.incorrect => _OptionStyle(
          background: palette.errorTint,
          border: palette.error,
          badgeBackground: palette.error,
          badgeBorder: palette.error,
          badgeForeground: Colors.white,
          textColor: palette.ink,
          trailingSvg: AppIconAssets.statusWrong,
        ),
    };
  }
}

class _OptionStyle {
  const _OptionStyle({
    required this.background,
    required this.border,
    required this.badgeBackground,
    required this.badgeBorder,
    required this.badgeForeground,
    required this.textColor,
    this.trailingSvg,
  });

  final Color background;
  final Color border;
  final Color badgeBackground;
  final Color badgeBorder;
  final Color badgeForeground;
  final Color textColor;
  final String? trailingSvg;
}
