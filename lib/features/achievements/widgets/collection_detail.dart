import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

class CollectionDetail extends StatelessWidget {
  const CollectionDetail({
    super.key,
    required this.category,
    required this.title,
    required this.status,
    required this.earned,
    required this.accent,
    required this.artBuilder,
    required this.progress,
    this.description,
    this.action,
    this.compact = false,
  });

  final String category;
  final String title;
  final String status;
  final bool earned;
  final Color accent;
  final Widget Function(double size, bool spin) artBuilder;
  final String? description;
  final Widget progress;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final inset = compact ? 16.0 : 24.0;
    return Scaffold(
      bottomNavigationBar: action == null
          ? null
          : SafeArea(
              top: false,
              child: Align(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 580),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: inset, vertical: compact ? 8 : 12),
                    child: SizedBox(width: double.infinity, child: action),
                  ),
                ),
              ),
            ),
      backgroundColor: p.canvas,
      appBar: AppBar(
        centerTitle: true,
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(category)),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: CustomScrollView(slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Column(children: [
                  if (action == null) ...[
                    const Spacer(),
                    const SizedBox(height: 16),
                    _art(context),
                    const SizedBox(height: 20),
                  ] else
                    Expanded(
                      // Reserve a minimum for scrolling, then use any spare
                      // height for the medal without shrinking the text.
                      child: SizedBox(
                        height: compact ? 58 : 96,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: _art(context),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Text(title,
                        textAlign: TextAlign.center,
                        style: text.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            fontSize: compact ? AppFontSize.xl : AppFontSize.xxl)),
                  ),
                  SizedBox(height: compact ? 3 : 12),
                  _status(context),
                  if (description != null)
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                          inset, compact ? 3 : 10, inset, 0),
                      child: Text(description!,
                          textAlign: TextAlign.center,
                          style: text.bodyMedium?.copyWith(color: p.muted)),
                    ),
                  SizedBox(
                      height: action == null
                          ? 36
                          : compact
                              ? 4
                              : 14),
                  if (action == null) const Spacer(),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                        inset,
                        0,
                        inset,
                        action == null
                            ? 28
                            : compact
                                ? 0
                                : 8),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Divider(height: 2, thickness: 2, color: p.border),
                          SizedBox(height: compact ? 4 : 18),
                          progress,
                        ]),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _art(BuildContext context) {
    final spin = earned && !MediaQuery.disableAnimationsOf(context);
    final screen = MediaQuery.sizeOf(context);
    final diameter = math.min(
        274.0,
        math.min(screen.width * .64,
            math.max(144.0, screen.height * (action == null ? .32 : .22))));
    return CustomPaint(
      painter: _Spotlight(earned ? accent : context.palette.muted, earned),
      child: SizedBox(
        width: action == null ? double.infinity : diameter * 1.6,
        height: diameter * 1.25,
        child: Center(
          child: artBuilder(diameter, spin),
        ),
      ),
    );
  }

  Widget _status(BuildContext context) {
    final p = context.palette;
    final green =
        p.brightness == Brightness.dark ? p.success : const Color(0xff327808);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: compact ? 4 : 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(40),
        color: earned ? p.successTint : p.surfaceElevated,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(earned ? Icons.check_circle_rounded : Icons.lock_rounded,
            size: 19, color: earned ? p.successShadow : p.muted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(status,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: earned ? green : p.muted)),
        ),
      ]),
    );
  }
}

class _Spotlight extends CustomPainter {
  const _Spotlight(this.color, this.earned);
  final Color color;
  final bool earned;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.height / 2;
    canvas.translate(size.width / 2, r);
    final paint = Paint()..color = color.withValues(alpha: earned ? .19 : .12);
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(0, r * .96), width: r * .94, height: r * .09),
        paint);
    if (!earned) return;

    final bounds = Rect.fromCircle(center: Offset.zero, radius: r * 1.28);
    paint.color = Colors.white;
    paint.shader = RadialGradient(
        colors: [color.withValues(alpha: .15), color.withValues(alpha: 0)],
        stops: const [.45, 1]).createShader(bounds);
    for (var i = 0; i < 16; i++) {
      canvas.drawArc(bounds, i * math.pi / 8, .19, true, paint);
    }
    paint.shader = null;
    for (final (x, y, scale, tint) in [
      (-.95, -.42, .10, AppColors.primary),
      (1.01, .25, .105, color),
      (.81, -.72, .072, AppColors.primary),
      (-.88, .58, .06, color),
    ]) {
      final s = r * scale;
      paint.color = tint;
      canvas.save();
      canvas.translate(r * x, r * y);
      canvas.drawPath(
          Path()
            ..moveTo(0, -s)
            ..quadraticBezierTo(s * .1, -s * .12, s * .82, 0)
            ..quadraticBezierTo(s * .1, s * .12, 0, s)
            ..quadraticBezierTo(-s * .1, s * .12, -s * .82, 0)
            ..quadraticBezierTo(-s * .1, -s * .12, 0, -s),
          paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Spotlight oldDelegate) =>
      oldDelegate.color != color || oldDelegate.earned != earned;
}
