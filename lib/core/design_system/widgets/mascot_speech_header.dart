import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';

/// Shared clock for a question and its answer cards.
class SpeechStep extends InheritedWidget {
  const SpeechStep({super.key, required this.animation, required super.child});
  final Animation<double> animation;
  static Animation<double>? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SpeechStep>()?.animation;
  @override
  bool updateShouldNotify(SpeechStep oldWidget) =>
      animation != oldWidget.animation;
}

class MascotSpeechHeader extends StatelessWidget {
  const MascotSpeechHeader(
      {super.key,
      required this.message,
      this.subtitle,
      this.accent,
      this.mood = MascotMood.happy});
  final String message;
  final String? subtitle;
  final SubjectAccent? accent;
  final MascotMood mood;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final clock = SpeechStep.of(context);
    final mascot = HazirolMascot(
        size: 76, mood: mood, accent: accent, showShadowPad: false);
    final count = message.characters.length;
    final total = count + (subtitle?.characters.length ?? 0);
    Widget frame(double t, bool leaving) {
      final open = leaving
          ? const Interval(.55, 1).transform(t)
          : const Interval(.25, .43, curve: Curves.easeOutCubic).transform(t);
      final shown = leaving
          ? total
          : (total * const Interval(.43, .80).transform(t)).floor();
      return Row(children: [
        Visibility(
            visible: !leaving,
            maintainSize: true,
            maintainState: true,
            maintainAnimation: true,
            child: mood == MascotMood.examReady &&
                    clock != null &&
                    !MediaQuery.disableAnimationsOf(context)
                ? Hero(tag: 'izi-intro', child: mascot)
                : mascot),
        const SizedBox(width: 2),
        Flexible(
            child: Opacity(
                opacity: open,
                child: Transform.scale(
                    scale: .68 + .32 * open,
                    alignment: Alignment.centerLeft,
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      SizedBox(
                          width: 10,
                          height: 18,
                          child: CustomPaint(
                              painter: _SpeechTailPainter(
                                  direction: _TailDirection.left,
                                  fillColor: palette.surface,
                                  borderColor: palette.borderStrong))),
                      Flexible(
                          child: _BubbleCard(
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                            _typed(
                                message,
                                shown,
                                Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700)),
                            if (subtitle != null) ...[
                              const SizedBox(height: 4),
                              _typed(
                                  subtitle!,
                                  shown - count,
                                  Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                          color: palette.muted, fontSize: 13))
                            ],
                          ])))
                    ]))))
      ]);
    }

    if (MediaQuery.disableAnimationsOf(context)) return frame(1, false);
    if (clock != null) {
      return AnimatedBuilder(
          animation: clock,
          builder: (_, child) =>
              frame(clock.value, clock.status == AnimationStatus.reverse));
    }
    return TweenAnimationBuilder<double>(
        key: ValueKey((message, subtitle)),
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: (total * 17 + 320).clamp(600, 1400)),
        builder: (_, t, child) => frame(t, false));
  }
}

// Keep the entire line laid out, including its unrevealed suffix.
Widget _typed(String text, int visible, TextStyle? style, {TextAlign? align}) {
  final letters = text.characters;
  if (visible >= letters.length) {
    return Text(text, style: style, textAlign: align);
  }
  final cut = letters.take(visible.clamp(0, letters.length)).toString().length;
  return Text.rich(
      TextSpan(text: text.substring(0, cut), children: [
        TextSpan(
            text: text.substring(cut),
            style: const TextStyle(color: Colors.transparent))
      ]),
      style: style,
      textAlign: align,
      semanticsLabel: text);
}

/// Centered speech bubble above a large mascot with a downward-pointing tail
/// (matches Duolingo interstitial greeting/teaser/lesson-intro screens).
class MascotCenterStage extends StatelessWidget {
  const MascotCenterStage({
    super.key,
    this.message,
    this.spans,
    this.mood = MascotMood.happy,
    this.accent,
    this.mascotSize = 118,
  }) : assert(message != null || spans != null);

  final String? message;
  final List<InlineSpan>? spans;
  final MascotMood mood;
  final SubjectAccent? accent;
  final double mascotSize;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final baseStyle = Theme.of(context).textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          height: 1.35,
          color: palette.ink,
        );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(
              begin: MediaQuery.disableAnimationsOf(context) ? 1 : 0.68,
              end: 1.0),
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          builder: (context, scale, child) {
            return Transform.scale(
                alignment: Alignment.bottomCenter, scale: scale, child: child);
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: _BubbleCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                    vertical: AppSpacing.lg,
                  ),
                  child: spans != null
                      ? RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(style: baseStyle, children: spans),
                        )
                      : TweenAnimationBuilder<double>(
                          key: ValueKey(message),
                          tween: Tween(
                              begin: MediaQuery.disableAnimationsOf(context)
                                  ? 1
                                  : 0,
                              end: 1),
                          duration: const Duration(milliseconds: 1100),
                          builder: (_, t, child) => _typed(
                              message!,
                              (message!.characters.length *
                                      const Interval(.22, 1).transform(t))
                                  .floor(),
                              baseStyle,
                              align: TextAlign.center),
                        ),
                ),
              ),
              SizedBox(
                width: 20,
                height: 11,
                child: CustomPaint(
                  painter: _SpeechTailPainter(
                    direction: _TailDirection.down,
                    fillColor: palette.surface,
                    borderColor: palette.borderStrong,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        HeroMode(
            enabled: !MediaQuery.disableAnimationsOf(context),
            child: Hero(
                tag: 'izi-intro',
                child: HazirolMascot(
                  size: mascotSize,
                  mood: mood,
                  accent: accent,
                ))),
      ],
    );
  }
}

/// Playful right-edge mascot peek with left speech bubble used on mistake
/// encouragement screens.
class MascotPeekEncouragement extends StatelessWidget {
  const MascotPeekEncouragement({
    super.key,
    required this.message,
    this.accent,
  });

  final String message;
  final SubjectAccent? accent;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            builder: (context, t, child) {
              return Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset((1 - t) * -14, 0),
                  child: child,
                ),
              );
            },
            child: _BubbleCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                message,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.4,
                    ),
              ),
            ),
          ),
        ),
        SizedBox(
          width: 11,
          height: 18,
          child: CustomPaint(
            painter: _SpeechTailPainter(
              direction: _TailDirection.right,
              fillColor: palette.surface,
              borderColor: palette.borderStrong,
            ),
          ),
        ),
        const SizedBox(width: 4),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 28, end: 0),
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutBack,
          builder: (context, dx, child) {
            return Transform.translate(offset: Offset(dx, 0), child: child);
          },
          child: HazirolMascot(
            size: 102,
            mood: MascotMood.encouraging,
            accent: accent,
            tiltAngle: -0.20,
            showShadowPad: false,
          ),
        ),
      ],
    );
  }
}

class _BubbleCard extends StatelessWidget {
  const _BubbleCard({
    required this.child,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.md,
    ),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: palette.borderStrong, width: 1.8),
        boxShadow: [
          BoxShadow(
            color: palette.border,
            offset: const Offset(0, 2),
            blurRadius: 0,
          ),
        ],
      ),
      child: child,
    );
  }
}

enum _TailDirection { left, right, down }

class _SpeechTailPainter extends CustomPainter {
  const _SpeechTailPainter({
    required this.direction,
    required this.fillColor,
    required this.borderColor,
  });

  final _TailDirection direction;
  final Color fillColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final fillPath = Path();
    final strokePath = Path();

    switch (direction) {
      case _TailDirection.left:
        fillPath
          ..moveTo(size.width + 2, 0)
          ..lineTo(0, size.height / 2)
          ..lineTo(size.width + 2, size.height)
          ..close();
        strokePath
          ..moveTo(size.width, 1)
          ..lineTo(1, size.height / 2)
          ..lineTo(size.width, size.height - 1);
      case _TailDirection.right:
        fillPath
          ..moveTo(-2, 0)
          ..lineTo(size.width, size.height / 2)
          ..lineTo(-2, size.height)
          ..close();
        strokePath
          ..moveTo(0, 1)
          ..lineTo(size.width - 1, size.height / 2)
          ..lineTo(0, size.height - 1);
      case _TailDirection.down:
        fillPath
          ..moveTo(0, -2)
          ..lineTo(size.width / 2, size.height)
          ..lineTo(size.width, -2)
          ..close();
        strokePath
          ..moveTo(1, 0)
          ..lineTo(size.width / 2, size.height - 1)
          ..lineTo(size.width - 1, 0);
    }

    canvas.drawPath(
      fillPath,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      strokePath,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SpeechTailPainter oldDelegate) {
    return oldDelegate.direction != direction ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.borderColor != borderColor;
  }
}
