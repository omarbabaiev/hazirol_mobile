import 'package:hazirol_mobile/core/design_system/widgets/success_gleam.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/network_image_view.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_press.dart';

enum OptionCardState { idle, selected, correct, incorrect, dimmed }

/// Tactile A/B/C/D answer option card with pressable 3D lip and state styling.
class TactileOptionCard extends StatefulWidget {
  const TactileOptionCard({
    super.key,
    required this.labelId,
    required this.text,
    required this.state,
    this.selected,
    this.imageUrl,
    this.onImageLoaded,
    this.accentColor,
    this.onTap,
  });

  final String labelId;
  final String text;
  final OptionCardState state;

  /// A correct answer can be highlighted even when the user chose another.
  final bool? selected;
  final String? imageUrl;
  final VoidCallback? onImageLoaded;
  final Color? accentColor;
  final VoidCallback? onTap;

  @override
  State<TactileOptionCard> createState() => _TactileOptionCardState();
}

class _TactileOptionCardState extends State<TactileOptionCard> {
  static const double _lipHeight = 3;
  late final TactilePressController _press;
  bool _isPressed = false;
  bool _isFocused = false;

  bool get _canTap => widget.onTap != null;

  @override
  void initState() {
    super.initState();
    _press = TactilePressController(onChanged: _setPressed);
  }

  @override
  void didUpdateWidget(covariant TactileOptionCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_canTap && _isPressed) {
      _press.cancel();
    }
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _setPressed(bool next) {
    if (_isPressed == next) return;
    if (mounted) {
      setState(() => _isPressed = next);
    } else {
      _isPressed = next;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: _canTap,
      inMutuallyExclusiveGroup: true,
      selected: widget.selected ?? widget.state == OptionCardState.selected,
      value: switch (widget.state) {
        OptionCardState.correct => 'Düzgün cavab',
        OptionCardState.incorrect => 'Səhv cavab',
        _ => null,
      },
      child: _buildCard(context),
    );
  }

  Widget _buildCard(BuildContext context) {
    final palette = context.palette;
    final style = _resolveStyle(palette);
    final correct = widget.state == OptionCardState.correct;
    final depressed = _isPressed && _canTap;
    final animate = !MediaQuery.disableAnimationsOf(context);
    final celebrate = correct && widget.selected != false && animate;
    final topOffset = depressed ? _lipHeight : 0.0;
    final bottomLip = depressed ? 0.0 : _lipHeight;

    return TweenAnimationBuilder<double>(
        key: ValueKey(celebrate),
        tween: Tween(begin: 0, end: 1),
        duration: celebrate ? const Duration(milliseconds: 560) : Duration.zero,
        builder: (context, t, child) {
          final pulseT = celebrate ? t : 1.0;
          final pulse = pulseT < .32
              ? Curves.easeOut.transform(pulseT / .32)
              : 1 - Curves.easeInOut.transform((pulseT - .32) / .68);
          final showSheen = celebrate && t > 0 && t < 1;
          return Transform.translate(
            offset: Offset(0, -5 * pulse),
            child: Stack(
              children: [
                child!,
                if (showSheen)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Padding(
                        padding: EdgeInsets.only(
                          top: topOffset + 2,
                          bottom: bottomLip + 2,
                          left: 2,
                          right: 2,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.md - 2),
                          child: CustomPaint(
                            painter: SuccessGleam(t, sparkles: true),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
        child: AnimatedOpacity(
          duration: animate
              ? const Duration(milliseconds: 180)
              : Duration.zero,
          opacity: widget.state == OptionCardState.dimmed ? 0.78 : 1,
          child: FocusableActionDetector(
            enabled: _canTap,
            onShowFocusHighlight: (value) {
              if (_isFocused != value) setState(() => _isFocused = value);
            },
            actions: {
              ActivateIntent: CallbackAction<ActivateIntent>(
                onInvoke: (_) {
                  if (_canTap) {
                    Sfx.uiOptionSelect.play();
                    AppHaptics.select();
                    widget.onTap?.call();
                  }
                  return null;
                },
              ),
            },
            child: TactilePressListener(
              controller: _press,
              enabled: _canTap,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapCancel: _canTap ? _press.cancel : null,
                onTap: _canTap
                    ? () {
                        Sfx.uiOptionSelect.play();
                        AppHaptics.select();
                        widget.onTap?.call();
                      }
                    : null,
                child: AnimatedContainer(
                  duration: TactilePressController.animationDuration(
                    pressed: depressed,
                    reduceMotion: !animate,
                    up: const Duration(milliseconds: 110),
                  ),
                  curve: Curves.easeOut,
                margin: EdgeInsets.only(top: topOffset, bottom: bottomLip),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm + 3,
                ),
                decoration: BoxDecoration(
                  color: style.background,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: _isFocused ? palette.ink : style.border,
                    width: _isFocused ? 2.5 : 2,
                  ),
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
                      duration: animate
                          ? const Duration(milliseconds: 140)
                          : Duration.zero,
                      constraints:
                          const BoxConstraints(minWidth: 32, minHeight: 32),
                      decoration: BoxDecoration(
                        color: style.badgeBackground,
                        borderRadius: BorderRadius.circular(10),
                        border:
                            Border.all(color: style.badgeBorder, width: 1.5),
                      ),
                      child: Center(
                          widthFactor: 1,
                          heightFactor: 1,
                          child: Text(
                            widget.labelId,
                            style:
                              Theme.of(context).textTheme.labelLarge?.copyWith(
                                    color: style.badgeForeground,
                                    fontSize: AppFontSize.sm,
                                  ),
                        )),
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
                                          ? FontWeight.w500
                                          : FontWeight.w400,
                                    ),
                          ),
                        if (widget.imageUrl != null &&
                            widget.imageUrl!.trim().isNotEmpty) ...[
                          if (widget.text.isNotEmpty) const SizedBox(height: 6),
                          NetworkImageView(
                            url: widget.imageUrl,
                            onLoaded: widget.onImageLoaded,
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
                              child: AppSvgIcon(style.trailingSvg!, size: 26),
                            )),
                ],
              ),
            ),
            ),
          ),
        )));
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
          background: palette.canvas,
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
          badgeForeground: AppColors.onAccent(activeAccent),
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
          badgeForeground: const Color(0xFF131F23),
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
