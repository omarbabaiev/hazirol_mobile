import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_art.dart';
import 'package:hazirol_mobile/core/sounds.dart';

/// Presentation time in seconds. Boosts keep their existing centered XP count.
class ResultTiming {
  const ResultTiming({required this.celebrate, required this.boosted});

  final bool celebrate, boosted;
  double get intro => !celebrate
      ? 0
      : boosted
          ? .78
          : 1.75;
  double get first => boosted ? .46 : intro + .35;
  double get accuracy => boosted ? 1.68 : first + .75;
  double get time => accuracy + .75;
  double get streak => time + .52;
  double duration(bool recap) => recap ? streak + 1.35 : time + .85;
}

/// Drive sound from the same frames as the counters. Removing the row, opening
/// another route or skipping to the summary cannot leave delayed cues behind.
class ResultCues extends StatefulWidget {
  const ResultCues({
    super.key,
    required this.seconds,
    required this.timing,
    required this.hasXp,
    required this.completion,
    required this.child,
  });

  final double seconds;
  final ResultTiming timing;
  final bool hasXp;
  final Sfx completion;
  final Widget child;

  @override
  State<ResultCues> createState() => _ResultCuesState();
}

class _ResultCuesState extends State<ResultCues> {
  @override
  void initState() {
    super.initState();
    Sfx.preload(
        [widget.completion, Sfx.xpCount, Sfx.xpGain, Sfx.star2, Sfx.star3]);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ModalRoute.isCurrentOf(context) != false) {
        widget.completion.play();
      }
    });
  }

  @override
  void didUpdateWidget(ResultCues oldWidget) {
    super.didUpdateWidget(oldWidget);
    final t = widget.seconds;
    if (t <= oldWidget.seconds ||
        t - oldWidget.seconds > .25 ||
        MediaQuery.disableAnimationsOf(context) ||
        ModalRoute.isCurrentOf(context) == false) {
      return;
    }
    bool crossed(double cue) => oldWidget.seconds < cue && t >= cue;
    final timing = widget.timing;
    if (crossed(timing.time + .48)) {
      Sfx.star3.play();
    } else if (crossed(timing.accuracy + .48)) {
      Sfx.star2.play();
    } else if (widget.hasXp) {
      if (crossed(timing.boosted ? 1.35 : timing.first + .48)) {
        Sfx.xpGain.play();
      } else if (crossed(timing.first + .06) ||
          crossed(timing.first + .18) ||
          crossed(timing.first + .30)) {
        Sfx.xpCount.play();
      }
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// A slanted orange ribbon unfurls behind İzi and opens into a golden sunburst.
class IziFinishArt extends CustomPainter {
  const IziFinishArt(this.t, this.viewport);
  final double t;
  final Size viewport;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final enter =
        const Interval(0, .19, curve: Curves.easeOutCubic).transform(t);
    final open =
        const Interval(.5, .74, curve: Curves.easeInOutCubic).transform(t);
    final exit = const Interval(.76, 1, curve: Curves.easeInOut).transform(t);
    final r = size.shortestSide / 2;
    final w = viewport.width;
    final distance = viewport.longestSide;
    final paint = Paint();
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    if (open < 1) {
      canvas.save();
      canvas.rotate(-.145);
      canvas.translate(w * (1 - enter), 0);
      final h = r * (1.28 + .12 * enter);
      final strip = Path()
        ..moveTo(-w, -h)
        ..lineTo(-r * .35, -h)
        ..lineTo(-r * .49, -h + 16)
        ..lineTo(w, -h + 16)
        ..lineTo(w, h)
        ..lineTo(r * .35, h)
        ..lineTo(r * .49, h - 16)
        ..lineTo(-w, h - 16)
        ..close();
      canvas.drawPath(
          strip,
          paint
            ..color = AppColors.primaryLight
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = 18);
      canvas.drawPath(
          strip,
          Paint()
            ..shader = const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xffff7829),
                  AppColors.primary,
                  Color(0xffff9724)
                ]).createShader(
                Rect.fromCenter(center: Offset.zero, width: w, height: 2 * h)));
      canvas.clipPath(strip);
      for (var i = 0; i < 10; i++) {
        final x = ((i * .37 + t * 1.6) % 1 - .5) * 1.5 * w;
        final y = (i / 9 - .5) * h * 1.6;
        canvas.drawLine(
            Offset(x, y),
            Offset(x + w * .27, y),
            paint
              ..strokeCap = StrokeCap.round
              ..strokeWidth = i.isEven ? 5 : 10
              ..color = Colors.white.withValues(alpha: i.isEven ? .42 : .2));
      }
      canvas.restore();
    }
    if (open > 0) {
      canvas.save();
      canvas.clipPath(Path()
        ..fillType = PathFillType.evenOdd
        ..addOval(Rect.fromCircle(center: Offset.zero, radius: distance * open))
        ..addOval(
            Rect.fromCircle(center: Offset.zero, radius: distance * exit)));
      canvas.drawPaint(Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xffffefb1), AppColors.primary, AppColors.iziOrange],
          stops: [0, .42, 1],
        ).createShader(
            Rect.fromCircle(center: Offset.zero, radius: distance * .68)));
      for (var i = 0; i < 12; i++) {
        final angle = i * math.pi / 6 + .35 * t;
        canvas.drawPath(
            Path()
              ..addPolygon([
                Offset.fromDirection(angle, r * .58),
                Offset.fromDirection(angle - .08, distance),
                Offset.fromDirection(angle + .08, distance),
              ], true),
            Paint()
              ..color = Colors.white.withValues(alpha: i.isEven ? .3 : .13));
      }
      canvas.restore();
    }
    for (var i = 0; i < 8; i++) {
      final a = (i.isEven ? 0 : math.pi) + ((i ~/ 2) - 1.5) * .58;
      final pos = Offset.fromDirection(a, r * (1.05 + .35 * t));
      canvas.drawPath(
          star(pos, (i % 3 + 1) * 4 * enter * (1 - exit),
              points: 4, inset: .38),
          Paint()..color = Colors.white);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(IziFinishArt old) =>
      old.t != t || old.viewport != viewport;
}
