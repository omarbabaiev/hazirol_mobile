import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

/// The modal barrier, sheet and progress fill share the route's clock.
/// Popping early starts recovery at the actual angle of the falling fill.
class QuizExitRoute extends PopupRoute<bool> {
  QuizExitRoute(BuildContext context, {required this.message})
      : barrierLabel =
            MaterialLocalizations.of(context).modalBarrierDismissLabel,
        reduced = MediaQuery.disableAnimationsOf(context);

  final String message;
  final bool reduced;

  @override
  final String barrierLabel;
  @override
  bool get barrierDismissible => true;
  @override
  Color get barrierColor => const Color(0xAD000000);
  @override
  Curve get barrierCurve => const Interval(0, .36, curve: Curves.easeInOut);
  @override
  Duration get transitionDuration =>
      reduced ? Duration.zero : const Duration(milliseconds: 960);
  @override
  Duration get reverseTransitionDuration =>
      reduced ? Duration.zero : const Duration(milliseconds: 820);

  double? _popAt;
  bool _leaving = false;

  @override
  bool didPop(bool? result) {
    _popAt = animation!.value;
    _leaving = result == true;
    if (!reduced) {
      // Flutter scales reverse time by the remaining fraction. Keep the
      // snap and its sound synchronized even on a quick dismissal.
      controller!.reverseDuration = _leaving
          ? const Duration(milliseconds: 180)
          : reverseTransitionDuration * (1 / math.max(.001, _popAt!));
    }
    return super.didPop(result);
  }

  double get _closing => _popAt == null
      ? 0
      : (1 - animation!.value / math.max(.001, _popAt!)).clamp(0.0, 1.0);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation) {
    void close(bool leave) {
      if (isCurrent) Navigator.pop(context, leave);
    }

    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: AnimatedBuilder(
          animation: animation,
          builder: (_, child) {
            final enter = const Interval(.26, .64, curve: Curves.easeOutCubic)
                .transform(_popAt ?? animation.value);
            final exit = _leaving ? _closing : (_closing * 5).clamp(0.0, 1.0);
            return FractionalTranslation(
              translation:
                  Offset(0, 1 - enter * (1 - Curves.easeIn.transform(exit))),
              child: child,
            );
          },
          child: Dismissible(
            key: const ValueKey('quiz_exit_sheet'),
            direction: DismissDirection.down,
            resizeDuration: null,
            onDismissed: (_) => close(false),
            child: _QuizExitSheet(message: message, onClose: close),
          ),
        ),
      ),
    );
  }

  // Damped swing around the left cap, then a shorter spring back into place.
  static double _fall(double t) {
    const damping = 4.2, frequency = 10.5;
    final phase = frequency * t;
    final swing = math.cos(phase) + damping / frequency * math.sin(phase);
    return math.pi / 2 * (1 - math.exp(-damping * t) * swing);
  }

  Widget wrapFill(Widget fill) {
    if (reduced) return fill;
    return AnimatedBuilder(
      animation: animation!,
      child: fill,
      builder: (context, child) {
        final start = _popAt ?? animation!.value;
        final back = _leaving ? 0.0 : _closing;
        final lift = const Interval(.05, .52, curve: Curves.easeInOutBack)
            .transform(back);
        final angle = _fall(start) * (1 - lift);
        final gray =
            (start * 7).clamp(0.0, 1.0) * (1 - (back * 5).clamp(0.0, 1.0));
        return CustomPaint(
          foregroundPainter: back >= .5 ? _Sparkles((back - .5) * 2) : null,
          child: Transform.rotate(
            key: const ValueKey('quiz_exit_fill'),
            alignment: Alignment.centerLeft,
            origin: const Offset(7, 0),
            angle: angle,
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(
                  context.palette.borderStrong.withValues(alpha: .94 * gray),
                  BlendMode.srcATop),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

class _QuizExitSheet extends StatelessWidget {
  const _QuizExitSheet({required this.message, required this.onClose});

  final String message;
  final ValueChanged<bool> onClose;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final compact = MediaQuery.sizeOf(context).height < 570;
    return Material(
      color: p.canvas,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 12),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 7),
              Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: p.borderStrong,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              SizedBox(height: compact ? 10 : 25),
              HazirolMascot(
                mood: MascotMood.pleading,
                size: compact ? 84 : 128,
                showShadowPad: false,
                repeat: true,
                decorative: true,
              ),
              SizedBox(height: compact ? 6 : 14),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Semantics(
                  namesRoute: true,
                  header: true,
                  child: Text(
                    message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: p.ink,
                          fontSize: compact ? AppFontSize.lg : AppFontSize.xl,
                          height: 1.32,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
              ),
              SizedBox(height: compact ? 16 : 32),
              TactileButton(
                label: 'DAVAM ET',
                backgroundColor: AppColors.iziOrange,
                shadowColor: const Color(0xFFD56809),
                playDefaultTapSound: false,
                onPressed: () => onClose(false),
              ),
              const SizedBox(height: 4),
              TactileButton(
                variant: TactileButtonVariant.ghost,
                foregroundColor: p.error,
                label: 'ÇIX',
                onPressed: () => onClose(true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sparkles extends CustomPainter {
  const _Sparkles(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final tip = Offset(size.width - size.height / 2, size.height / 2);
    final distance = Curves.easeOutCubic.transform(t);
    final paint = Paint();
    for (final (dx, dy, radius) in [
      (13.0, -23.0, 10.0),
      (-24.0, -31.0, 6.0),
      (-5.0, 25.0, 7.0),
      (28.0, 9.0, 5.0),
    ]) {
      final center = tip + Offset(dx, dy) * distance;
      final r = radius * math.sin(math.pi * t * t);
      paint.color = dy < 0 ? AppColors.primary : AppColors.iziOrange;
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(distance * .55);
      canvas.drawPath(
          Path()
            ..moveTo(0, -r)
            ..quadraticBezierTo(.14 * r, -.14 * r, r, 0)
            ..quadraticBezierTo(.14 * r, .14 * r, 0, r)
            ..quadraticBezierTo(-.14 * r, .14 * r, -r, 0)
            ..quadraticBezierTo(-.14 * r, -.14 * r, 0, -r),
          paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Sparkles oldDelegate) => oldDelegate.t != t;
}
