import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';

/// LeoBank-style card: soft surface, hairline highlight edge, quiet shadow.
class PremiumCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final Color? color;
  final Gradient? gradient;
  final VoidCallback? onTap;
  final bool glow;
  final bool showShadow;

  /// When set, replaces the default Leo hairline edge (e.g. [AppColors.border]).
  final Color? borderColor;
  final double borderWidth;

  const PremiumCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius,
    this.color,
    this.gradient,
    this.onTap,
    this.glow = false,
    this.showShadow = true,
    this.borderColor,
    this.borderWidth = 1,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = borderRadius ?? BorderRadius.circular(AppSpacing.radiusXl);
    final surface = color ?? AppColors.surface(isDark);
    final edge = borderColor ??
        (isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.white.withValues(alpha: 0.9));

    final card = Container(
      padding: padding ?? const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: gradient == null ? surface : null,
        gradient: gradient,
        borderRadius: radius,
        border: Border.all(
          color: edge,
          width: borderWidth,
        ),
        boxShadow: showShadow
            ? [
                if (glow)
                  BoxShadow(
                    color: AppColors.primary.withValues(
                      alpha: isDark ? 0.18 : 0.12,
                    ),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                    spreadRadius: -8,
                  ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.06),
                  blurRadius: isDark ? 18 : 16,
                  offset: const Offset(0, 8),
                  spreadRadius: -4,
                ),
              ]
            : null,
      ),
      child: child,
    );

    if (onTap == null) return card;

    return ScalePress(
      onTap: onTap!,
      child: card,
    );
  }
}

/// Soft press scale — Leo-like tactile feedback.
class ScalePress extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final double scale;

  const ScalePress({
    super.key,
    required this.child,
    required this.onTap,
    this.scale = 0.97,
  });

  @override
  State<ScalePress> createState() => _ScalePressState();
}

class _ScalePressState extends State<ScalePress> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.deferToChild,
      onTapDown: (_) => _setPressed(true),
      onTapCancel: () => _setPressed(false),
      onTapUp: (_) => _setPressed(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        alignment: Alignment.center,
        child: widget.child,
      ),
    );
  }
}

/// Animated integer for balance/XP style counters.
class CountUpText extends StatelessWidget {
  final int value;
  final TextStyle? style;
  final Duration duration;

  const CountUpText({
    super.key,
    required this.value,
    this.style,
    this.duration = const Duration(milliseconds: 700),
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, animated, _) {
        return Text('${animated.round()}', style: style);
      },
    );
  }
}

/// Soft glass pill used for XP / streak chips in header.
class GlassPill extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  const GlassPill({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pill = ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: (isDark ? AppColors.darkSurface : Colors.white)
                .withValues(alpha: isDark ? 0.72 : 0.78),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.1)
                  : Colors.white.withValues(alpha: 0.85),
            ),
          ),
          child: child,
        ),
      ),
    );

    if (onTap == null) return pill;
    return ScalePress(onTap: onTap!, child: pill);
  }
}
