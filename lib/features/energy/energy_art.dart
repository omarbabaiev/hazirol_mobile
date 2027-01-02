import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/features/energy/energy_controller.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

/// Shared color tokens for the Energy icon and screen matching İzi's style.
abstract final class EnergyColors {
  static const pinkLight = Color(0xFFFFA0DA);
  static const pink = Color(0xFFFF70C6);
  static const pinkDeep = Color(0xFFE2499F);
  static const pinkInkDark = Color(0xFFFF78CB);
  static const pinkInkLight = Color(0xFFC92582);

  static const iconSuperStart = Color(0xFF4BF4B5);
  static const iconSuperMid = Color(0xFF4DA6FF);
  static const iconSuperEnd = Color(0xFFD94CF6);

  static const emptyDark = Color(0xFF3B4A53);
  static const emptyLight = Color(0xFFDDE2E7);
  static const boltDark = Color(0xFF152024);
  static const boltLight = Color(0xFF263238);

  static Color pinkInk(Brightness brightness) =>
      brightness == Brightness.dark ? pinkInkDark : pinkInkLight;

  static Color actionBlue(Brightness brightness) =>
      brightness == Brightness.dark ? AppColors.info : const Color(0xFF0077B6);

  static Color emptyFill(Brightness brightness) =>
      brightness == Brightness.dark ? emptyDark : emptyLight;
}

/// Top-bar battery icon with level-colored fill, centered bolt, terminal cap,
/// and optional notification dot.
class EnergyBatteryIcon extends StatelessWidget {
  const EnergyBatteryIcon({
    super.key,
    required this.fraction,
    this.showDot = false,
    this.fillColor,
    this.width = 32,
    this.height = 20,
  });

  final double fraction;
  final bool showDot;
  final Color? fillColor;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isDark = p.brightness == Brightness.dark;
    final clamped = fraction.clamp(0.0, 1.0);

    final levelColor = fillColor ??
        switch (clamped) {
          <= 0.25 => AppColors.error,
          < 0.75 => const Color(0xFFFFD600),
          _ => AppColors.success,
        };

    return SizedBox(
      width: width + (showDot ? 2 : 0),
      height: height + (showDot ? 2 : 0),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: CustomPaint(
              size: Size(width, height),
              painter: _BatteryBoltPainter(
                fraction: clamped,
                fillColor: levelColor,
                emptyColor: EnergyColors.emptyFill(p.brightness),
                boltColor: clamped == 0
                    ? levelColor
                    : (isDark ? EnergyColors.boltDark : EnergyColors.boltLight),
                capColor: clamped >= 1.0
                    ? levelColor
                    : EnergyColors.emptyFill(p.brightness),
              ),
            ),
          ),
          if (showDot)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                key: const Key('energy_notification_dot'),
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: AppColors.error,
                  shape: BoxShape.circle,
                  border: Border.all(color: p.canvas, width: 1.4),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Tappable top-bar Energy badge combining [EnergyBatteryIcon] and tabular count.
class EnergyTopBarBadge extends StatelessWidget {
  const EnergyTopBarBadge({
    super.key,
    required this.current,
    required this.max,
    required this.showDot,
    required this.onTap,
    this.compact = false,
    this.countColor,
    this.buttonKey = const Key('top_bar_energy_button'),
  });

  final int current;
  final int max;
  final bool showDot;
  final VoidCallback onTap;
  final bool compact;
  final Color? countColor;
  final Key buttonKey;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fraction = max <= 0 ? 0.0 : (current / max).clamp(0.0, 1.0);

    return Semantics(
      button: true,
      label: showDot
          ? 'Enerji: $current / $max. Pulsuz enerji mövcuddur'
          : 'Enerji: $current / $max',
      child: InkWell(
        key: buttonKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 2 : 4,
            vertical: compact ? 2 : 4,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                EnergyBatteryIcon(
                  fraction: fraction,
                  showDot: showDot,
                  width: compact ? 24 : 30,
                  height: compact ? 15 : 19,
                ),
                SizedBox(width: compact ? 4 : 5),
                Text(
                  '$current',
                  semanticsLabel: '',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: compact ? AppFontSize.sm : AppFontSize.md,
                    fontWeight: FontWeight.w700,
                    color: countColor ?? EnergyColors.pinkInk(p.brightness),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum EnergyBadgeStyle { superGradient, muted, accentEdge }

/// Card-leading rounded battery badge matching the reference Energy rows.
class EnergyBadgeBattery extends StatelessWidget {
  const EnergyBadgeBattery({
    super.key,
    required this.style,
    required this.label,
    this.width = 48,
    this.height = 34,
  });

  final EnergyBadgeStyle style;
  final String label;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isDark = p.brightness == Brightness.dark;
    const capWidth = 4.5;
    const capGap = 3.0;
    final bodyWidth = width - capWidth - capGap;

    final emptyColor = isDark
        ? (style == EnergyBadgeStyle.muted
            ? const Color(0xFF4F6069)
            : const Color(0xFF3E4E56))
        : const Color(0xFFD5DCE2);

    final capColor = switch (style) {
      EnergyBadgeStyle.superGradient => EnergyColors.iconSuperEnd,
      EnergyBadgeStyle.muted =>
        isDark ? const Color(0xFF3E4E56) : const Color(0xFFDDE2E7),
      EnergyBadgeStyle.accentEdge =>
        isDark ? const Color(0xFF3E4E56) : const Color(0xFFDDE2E7),
    };

    final textColor = switch (style) {
      EnergyBadgeStyle.superGradient => Colors.white,
      EnergyBadgeStyle.muted =>
        isDark ? const Color(0xFF152024) : const Color(0xFF56636C),
      EnergyBadgeStyle.accentEdge =>
        isDark ? Colors.white : AppColors.lightText,
    };

    return SizedBox(
      width: width,
      height: height,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: bodyWidth,
              height: height,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (style == EnergyBadgeStyle.superGradient)
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomLeft,
                          end: Alignment.topRight,
                          colors: [
                            EnergyColors.iconSuperStart,
                            EnergyColors.iconSuperMid,
                            EnergyColors.iconSuperEnd,
                          ],
                        ),
                      ),
                    )
                  else ...[
                    ColoredBox(color: emptyColor),
                    if (style == EnergyBadgeStyle.accentEdge)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: bodyWidth * 0.22,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                EnergyColors.pinkLight,
                                EnergyColors.pink,
                                EnergyColors.pinkDeep,
                              ],
                            ),
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(
                                  left: 2, top: 4, bottom: 4),
                              width: 2.2,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                  Center(
                    child: Padding(
                      padding: EdgeInsets.only(
                        left: style == EnergyBadgeStyle.accentEdge ? 5 : 0,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: label == '∞'
                            ? PhosphorIcon(PhosphorIconsBold.infinity,
                                color: Colors.white, size: height * .85)
                            : Text(
                                label,
                                style: TextStyle(
                                  fontSize: AppFontSize.md,
                                  height: 1.0,
                                  fontWeight: FontWeight.w700,
                                  color: textColor,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: capGap),
          Container(
            width: capWidth,
            height: height * 0.42,
            decoration: BoxDecoration(
              color: capColor,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ],
      ),
    );
  }
}

/// Each cell represents one daily bonus. Partial cells show the exact balance.
class EnergyProgressBar extends StatelessWidget {
  const EnergyProgressBar({
    super.key,
    required this.current,
    required this.max,
  });

  final int current;
  final int max;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    const step = EnergyController.bonusStep;
    final cells = (max / step).ceil();
    final progress = max > 0 ? current / max * cells : 0.0;
    return TweenAnimationBuilder<double>(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 420),
      tween: Tween(end: progress),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => Row(
        children: [
          for (var i = 0; i < cells; i++) ...[
            if (i != 0) const SizedBox(width: 4),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.horizontal(
                  left: Radius.circular(i == 0 ? 14 : 5),
                  right: Radius.circular(i == cells - 1 ? 14 : 5),
                ),
                child: Container(
                  height: 22,
                  color: EnergyColors.emptyFill(p.brightness),
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: (value - i).clamp(0.0, 1.0),
                    child: Container(
                      decoration: const BoxDecoration(
                        color: EnergyColors.pink,
                        border: Border(
                            bottom: BorderSide(
                          color: EnergyColors.pinkDeep,
                          width: 3,
                        )),
                      ),
                      alignment: Alignment.topCenter,
                      child: Container(
                        margin: const EdgeInsets.fromLTRB(7, 4, 7, 0),
                        height: 5,
                        decoration: BoxDecoration(
                          color: const Color(0x77FFFFFF),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// İzi rests on an empty battery and perks up as soon as energy is available.
class EnergyMascot extends StatelessWidget {
  const EnergyMascot({super.key, required this.state, this.size});

  final double? size;

  final EnergyState state;

  @override
  Widget build(BuildContext context) {
    final mood = state.isEmpty
        ? MascotMood.sleeping
        : state.isFull
            ? MascotMood.celebrating
            : MascotMood.happy;
    final height = MediaQuery.sizeOf(context).height;
    final size = this.size ?? ((height - 700) * .36 + 110).clamp(98.0, 176.0);
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: size * 2,
          height: size * 1.1,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(colors: [
                      AppColors.iziOrange.withValues(alpha: .18),
                      AppColors.iziOrange.withValues(alpha: 0),
                    ]),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                child: Container(
                  width: size * .76,
                  height: size * .10,
                  decoration: BoxDecoration(
                    color: context.palette.border.withValues(alpha: .65),
                    borderRadius: BorderRadius.circular(100),
                  ),
                ),
              ),
              if (state.isFull)
                for (final side in [-1, 1])
                  Align(
                    alignment: Alignment(side * .77, side * -.28),
                    child: Transform.rotate(
                      angle: side * .38,
                      child: AppSvgIcon(AppIconAssets.xpBolt, size: size * .19),
                    ),
                  ),
              if (!state.isEmpty)
                for (final (x, y, scale) in const [
                  (-.57, -.63, .13),
                  (.68, .58, .12),
                  (.46, -.81, .08),
                  (-.46, .78, .075),
                ])
                  Align(
                    alignment: Alignment(x, y),
                    child: PhosphorIcon(
                      PhosphorIconsFill.starFour,
                      size: size * scale,
                      color:
                          scale > .10 ? EnergyColors.pink : AppColors.primary,
                    ),
                  ),
              HazirolMascot(
                mood: mood,
                artwork: Image.asset(
                  state.isEmpty
                      ? 'assets/images/izi_energy_empty.png'
                      : 'assets/images/izi_energy.png',
                  width: size,
                  height: size,
                  excludeFromSemantics: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BatteryBoltPainter extends CustomPainter {
  const _BatteryBoltPainter({
    required this.fraction,
    required this.emptyColor,
    required this.boltColor,
    required this.capColor,
    required this.fillColor,
  });

  final double fraction;
  final Color emptyColor;
  final Color boltColor;
  final Color capColor;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    final capWidth = size.width * 0.11;
    final capGap = size.width * 0.06;
    final bodyWidth = size.width - capWidth - capGap;
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, bodyWidth, size.height),
      Radius.circular(size.height * 0.28),
    );

    canvas.save();
    canvas.clipRRect(bodyRect);

    // Base unfilled battery body
    canvas.drawRect(
      Rect.fromLTWH(0, 0, bodyWidth, size.height),
      Paint()..color = emptyColor,
    );

    // Proportional energy fill
    if (fraction > 0) {
      final fillWidth =
          (bodyWidth * fraction).clamp(bodyWidth * 0.18, bodyWidth);
      final fillRect = Rect.fromLTWH(0, 0, fillWidth, size.height);
      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(fillColor, Colors.white, 0.32)!,
            fillColor,
            Color.lerp(fillColor, Colors.black, 0.14)!,
          ],
        ).createShader(fillRect);
      canvas.drawRect(fillRect, fillPaint);

      // Subtle glossy highlight along left edge
      final highlightRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          bodyWidth * 0.07,
          size.height * 0.15,
          bodyWidth * 0.09,
          size.height * 0.70,
        ),
        Radius.circular(bodyWidth * 0.05),
      );
      canvas.drawRRect(
        highlightRect,
        Paint()..color = Colors.white.withValues(alpha: 0.42),
      );
    }

    // Centered crisp lightning bolt silhouette
    final cx = bodyWidth * 0.52;
    final cy = size.height * 0.5;
    final bw = bodyWidth * 0.34;
    final bh = size.height * 0.66;
    final bolt = Path()
      ..moveTo(cx + bw * 0.16, cy - bh * 0.50)
      ..lineTo(cx - bw * 0.52, cy + bh * 0.06)
      ..lineTo(cx - bw * 0.02, cy + bh * 0.06)
      ..lineTo(cx - bw * 0.22, cy + bh * 0.50)
      ..lineTo(cx + bw * 0.52, cy - bh * 0.08)
      ..lineTo(cx + bw * 0.02, cy - bh * 0.08)
      ..close();
    canvas.drawPath(bolt, Paint()..color = boltColor);

    canvas.restore();

    // Terminal cap pill on right
    final capHeight = size.height * 0.44;
    final capRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        bodyWidth + capGap,
        (size.height - capHeight) / 2,
        capWidth,
        capHeight,
      ),
      Radius.circular(capWidth),
    );
    canvas.drawRRect(capRect, Paint()..color = capColor);
  }

  @override
  bool shouldRepaint(_BatteryBoltPainter oldDelegate) =>
      fraction != oldDelegate.fraction ||
      emptyColor != oldDelegate.emptyColor ||
      boltColor != oldDelegate.boltColor ||
      fillColor != oldDelegate.fillColor ||
      capColor != oldDelegate.capColor;
}
