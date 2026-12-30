import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';

/// Milestone thresholds for the streak goal bar and calendar flag.
const List<int> kStreakMilestones = [7, 14, 30, 50, 100, 180, 365];

/// Returns the `(start, target)` milestone range for a given streak count.
({int start, int target}) streakMilestoneRange(int streak) {
  if (streak < 7) {
    return (start: 1, target: 7);
  }
  for (var i = 0; i < kStreakMilestones.length - 1; i++) {
    final current = kStreakMilestones[i];
    final next = kStreakMilestones[i + 1];
    if (streak < next) {
      return (start: current, target: next);
    }
  }
  final bucket = (streak ~/ 100) * 100;
  return (start: bucket <= 300 ? 365 : bucket, target: bucket + 100);
}

/// Returns whether [streak] sits directly on a completed milestone threshold.
bool isStreakMilestoneReached(int streak) =>
    streak > 0 && (kStreakMilestones.contains(streak) || (streak > 365 && streak % 100 == 0));

/// Normalized [0, 1] fill for the Streak Goal progress bar.
/// Shows a full bar right on a completed milestone instead of dropping to empty.
double streakGoalProgress(int streak, ({int start, int target}) range) {
  if (streak <= 0) return 0.0;
  if (isStreakMilestoneReached(streak)) return 1.0;
  if (streak < 7) return (streak / 7).clamp(0.0, 1.0);
  final span = math.max(1, range.target - range.start);
  return ((streak - range.start) / span).clamp(0.0, 1.0);
}

/// Keep the fox silhouette visible when the streak is inactive.
class DuoFlameHero extends StatefulWidget {
  const DuoFlameHero({
    super.key,
    required this.active,
    this.days = 0,
    this.size = 114,
  });

  final int days;
  final bool active;
  final double size;

  @override
  State<DuoFlameHero> createState() => _DuoFlameHeroState();
}

class _DuoFlameHeroState extends State<DuoFlameHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant DuoFlameHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (widget.active && !reduce) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      _controller.stop();
      _controller.value = 0.5;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rank = kStreakMilestones.where((d) => widget.days >= d).length;
    final glow = const [
      Color(0xffffa32b),
      Color(0xffff6745),
      Color(0xffff437c),
      Color(0xffbb68ff),
      Color(0xff8279ff),
      Color(0xff39bcff),
      Color(0xff41edcd),
      Color(0xffffce39)
    ][rank];
    final isDark = context.palette.brightness == Brightness.dark;
    return ExcludeSemantics(
      child: SizedBox(
        width: widget.size,
        height: widget.size * 1.12,
        child: Column(children: [
          AnimatedBuilder(
            animation: _controller,
            child: Opacity(
              opacity: widget.active ? 1 : .55,
              child: Stack(alignment: Alignment.center, children: [
                if (rank > 0)
                  for (final sign in [-1, 1])
                    Transform.translate(
                        offset:
                            Offset(sign * widget.size * .24, widget.size * .12),
                        child: Transform.rotate(
                            angle: sign * .38,
                            child: AppSvgIcon(AppIconAssets.streakFlame,
                                size: widget.size * (.35 + .025 * rank),
                                color: glow))),
                AppSvgIcon(AppIconAssets.streakFlame, size: widget.size),
                if (rank > 0)
                  ColorFiltered(
                      colorFilter: ColorFilter.mode(glow, BlendMode.srcIn),
                      child: Opacity(
                          opacity: .28,
                          child: AppSvgIcon(AppIconAssets.streakFlame,
                              size: widget.size))),
                Positioned(
                    bottom: widget.size * .14,
                    child: Icon(
                        !widget.active
                            ? Icons.sentiment_dissatisfied_rounded
                            : rank >= 3
                                ? Icons.sentiment_very_satisfied_rounded
                                : Icons.sentiment_satisfied_alt_rounded,
                        color: const Color(0xff642c26),
                        size: widget.size * .39)),
                if (rank == 7)
                  Align(
                      alignment: Alignment.topCenter,
                      heightFactor: 1,
                      child: Icon(Icons.workspace_premium_rounded,
                          size: widget.size * .32, color: Colors.white)),
              ]),
            ),
            builder: (context, child) {
              final t = Curves.easeInOut.transform(_controller.value) - 0.5;
              return Transform.rotate(
                angle: t * 0.045,
                child: Transform.scale(
                  alignment: Alignment.bottomCenter,
                  scaleX: 1 - t * 0.03,
                  scaleY: 1 + t * 0.055,
                  child: child,
                ),
              );
            },
          ),
          SizedBox(height: widget.size * .025),
          Container(
            width: widget.size * .6,
            height: widget.size * .08,
            decoration: BoxDecoration(
              color: (widget.active
                      ? AppColors.streakAccent
                      : context.palette.muted)
                  .withValues(alpha: isDark ? .14 : .2),
              borderRadius: BorderRadius.all(
                  Radius.elliptical(widget.size * .3, widget.size * .04)),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Two-tone orange & golden overlapping person icon matching the motivation card.
class DuoUsersIcon extends StatelessWidget {
  const DuoUsersIcon({super.key, this.size = 38});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _DuoUsersPainter()),
      ),
    );
  }
}

class _DuoUsersPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final backPaint = Paint()..color = const Color(0xFFFFC800);
    // Right/back person
    canvas.drawCircle(Offset(w * 0.68, h * 0.30), w * 0.17, backPaint);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(w * 0.40, h * 0.50, w * 0.54, h * 0.36),
        topLeft: Radius.circular(w * 0.24),
        topRight: Radius.circular(w * 0.24),
        bottomLeft: Radius.circular(w * 0.12),
        bottomRight: Radius.circular(w * 0.14),
      ),
      backPaint,
    );

    final frontPaint = Paint()..color = AppColors.streak;
    // Left/front person
    canvas.drawCircle(Offset(w * 0.34, h * 0.34), w * 0.17, frontPaint);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(w * 0.06, h * 0.54, w * 0.56, h * 0.36),
        topLeft: Radius.circular(w * 0.25),
        topRight: Radius.circular(w * 0.25),
        bottomLeft: Radius.circular(w * 0.14),
        bottomRight: Radius.circular(w * 0.14),
      ),
      frontPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Small orange-topped calendar icon showing a streak milestone number (e.g. 1, 7).
class StreakMilestoneBadge extends StatelessWidget {
  const StreakMilestoneBadge({
    super.key,
    required this.value,
    this.reached = false,
    this.size = 34,
  });

  final int value;
  final bool reached;
  final double size;

  @override
  Widget build(BuildContext context) {
    final border = reached ? AppColors.streak : const Color(0xFFFF8C00);
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size + 4,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            // Tiny flame tabs at top
            Positioned(
              top: 0,
              left: size * 0.18,
              child: Transform.rotate(
                angle: -0.25,
                child: Container(
                  width: size * 0.22,
                  height: size * 0.24,
                  decoration: BoxDecoration(
                    color: border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 1,
              right: size * 0.22,
              child: Transform.rotate(
                angle: 0.2,
                child: Container(
                  width: size * 0.20,
                  height: size * 0.20,
                  decoration: BoxDecoration(
                    color: border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            // Calendar body
            Container(
              width: size,
              height: size * 0.90,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: border, width: 2.5),
              ),
              child: Column(
                children: [
                  Container(
                    height: size * 0.21,
                    decoration: BoxDecoration(
                      color: border,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(4),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Text(
                            '$value',
                            style: TextStyle(
                              color: const Color(0xFFE05A00),
                              fontSize: size * 0.44,
                              fontWeight: FontWeight.w700,
                              height: 1.0,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thick rounded Duolingo-style amber progress bar for the Streak Goal card.
class StreakGoalBar extends StatelessWidget {
  const StreakGoalBar({
    super.key,
    required this.progress,
    this.height = 18,
  });

  final double progress;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isDark = p.brightness == Brightness.dark;
    final clamped = progress.clamp(0.0, 1.0);
    final trackColor =
        isDark ? const Color(0xFF33434C) : const Color(0xFFE5E9EC);
    final reduce = MediaQuery.disableAnimationsOf(context);

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(height / 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: clamped),
        duration: reduce ? Duration.zero : const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) {
          if (value <= 0) return const SizedBox.shrink();
          return Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: math.max(value, 0.04),
              heightFactor: 1.0,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.streak,
                  borderRadius: BorderRadius.circular(height / 2),
                ),
                padding: EdgeInsets.fromLTRB(
                  height * 0.35,
                  height * 0.22,
                  height * 0.35,
                  0,
                ),
                alignment: Alignment.topCenter,
                child: Container(
                  height: math.max(3, height * 0.22),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.32),
                    borderRadius: BorderRadius.circular(height),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Chunky rounded padlock (locked) or golden crown badge (unlocked) for HazırOl Elita.
class DuoPadlockBadge extends StatelessWidget {
  const DuoPadlockBadge({
    super.key,
    required this.unlocked,
    this.size = 64,
  });

  final bool unlocked;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isDark = context.palette.brightness == Brightness.dark;
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _DuoPadlockPainter(unlocked: unlocked, isDark: isDark),
        ),
      ),
    );
  }
}

class _DuoPadlockPainter extends CustomPainter {
  const _DuoPadlockPainter({required this.unlocked, required this.isDark});

  final bool unlocked;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bodyColor = unlocked
        ? AppColors.primary
        : (isDark ? const Color(0xFF475760) : const Color(0xFFC6CFD5));
    final shackleColor = unlocked
        ? AppColors.primaryShadow
        : (isDark ? const Color(0xFF394952) : const Color(0xFFB3BEC6));
    final holeColor = unlocked
        ? const Color(0xFF7B4A00)
        : (isDark ? const Color(0xFF28353C) : const Color(0xFF92A0AA));

    // Shackle
    final shacklePaint = Paint()
      ..color = shackleColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.125
      ..strokeCap = StrokeCap.round;
    final shackleOffset = unlocked ? -h * 0.08 : 0.0;
    final shackleRect = Rect.fromLTWH(
      w * 0.28,
      h * 0.12 + shackleOffset,
      w * 0.44,
      h * 0.42,
    );
    canvas.drawArc(shackleRect, math.pi, math.pi, false, shacklePaint);
    canvas.drawLine(
      Offset(w * 0.28, h * 0.33 + shackleOffset),
      Offset(w * 0.28, h * 0.46),
      shacklePaint,
    );
    if (!unlocked) {
      canvas.drawLine(
        Offset(w * 0.72, h * 0.33),
        Offset(w * 0.72, h * 0.46),
        shacklePaint,
      );
    }

    // Body
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.14, h * 0.41, w * 0.72, h * 0.50),
      Radius.circular(w * 0.15),
    );
    canvas.drawRRect(bodyRect, Paint()..color = bodyColor);

    // Subtle sheen on unlocked golden lock
    if (unlocked) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.21, h * 0.47, w * 0.58, h * 0.10),
          Radius.circular(w * 0.06),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.28),
      );
    }

    // Keyhole
    final holePaint = Paint()..color = holeColor;
    canvas.drawCircle(Offset(w * 0.50, h * 0.62), w * 0.085, holePaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.445, h * 0.63, w * 0.11, h * 0.15),
        Radius.circular(w * 0.03),
      ),
      holePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _DuoPadlockPainter old) =>
      old.unlocked != unlocked || old.isDark != isDark;
}

/// Ice-blue streak freeze droplet icon used on the calendar stat pill and cells.
class StreakFreezeDropIcon extends StatelessWidget {
  const StreakFreezeDropIcon({
    super.key,
    this.size = 24,
    this.child,
  });

  final double size;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 1.12,
      child: CustomPaint(
        painter: _FreezeDropPainter(),
        child: child == null
            ? null
            : Align(
                alignment: const Alignment(0, -0.18),
                child: child,
              ),
      ),
    );
  }
}

class _FreezeDropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bodyColor = const Color(0xFF6DD4FF);
    final shadowColor = const Color(0xFF2FA8E8);
    final rimColor = const Color(0xFFCFF2FF);

    final mainR = w * 0.49;
    final cx = w * 0.50;
    final cy = w * 0.47;

    // Slight drip icicles at bottom matching Duolingo reference
    final drips = Path()
      ..moveTo(cx - mainR * 0.72, cy + mainR * 0.45)
      ..lineTo(cx - mainR * 0.55, h * 0.92)
      ..quadraticBezierTo(
          cx - mainR * 0.42, h * 1.02, cx - mainR * 0.28, h * 0.90)
      ..lineTo(cx - mainR * 0.14, cy + mainR * 0.85)
      ..lineTo(cx + mainR * 0.18, cy + mainR * 0.84)
      ..lineTo(cx + mainR * 0.34, h * 0.95)
      ..quadraticBezierTo(
          cx + mainR * 0.48, h * 1.04, cx + mainR * 0.60, h * 0.90)
      ..lineTo(cx + mainR * 0.72, cy + mainR * 0.42)
      ..close();
    canvas.drawPath(drips, Paint()..color = bodyColor);

    // Shadow ring base
    canvas.drawCircle(
      Offset(cx, cy + h * 0.03),
      mainR,
      Paint()..color = shadowColor,
    );

    // Main circular ice face
    canvas.drawCircle(
      Offset(cx, cy),
      mainR,
      Paint()..color = bodyColor,
    );

    // Crisp pale icy ring highlight
    canvas.drawCircle(
      Offset(cx, cy),
      mainR * 0.84,
      Paint()
        ..color = rimColor.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, w * 0.065),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Small amber pennant flag drawn behind the upcoming milestone date on calendar.
class MilestoneFlagIcon extends StatelessWidget {
  const MilestoneFlagIcon({super.key, this.size = 34});

  final double size;

  @override
  Widget build(BuildContext context) {
    final isDark = context.palette.brightness == Brightness.dark;
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _MilestoneFlagPainter(isDark: isDark)),
      ),
    );
  }
}

class _MilestoneFlagPainter extends CustomPainter {
  const _MilestoneFlagPainter({required this.isDark});
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final poleColor =
        isDark ? const Color(0xFF7D5A22) : const Color(0xFFC58A2B);
    final flagColor = isDark
        ? AppColors.streak.withValues(alpha: 0.28)
        : AppColors.streak.withValues(alpha: 0.24);

    // Flagpole
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.08, h * 0.14, w * 0.08, h * 0.74),
        Radius.circular(w * 0.04),
      ),
      Paint()..color = poleColor,
    );

    // Pennant body
    final flag = Path()
      ..moveTo(w * 0.15, h * 0.16)
      ..lineTo(w * 0.92, h * 0.16)
      ..lineTo(w * 0.84, h * 0.42)
      ..lineTo(w * 0.92, h * 0.68)
      ..lineTo(w * 0.15, h * 0.68)
      ..close();
    canvas.drawPath(flag, Paint()..color = flagColor);
  }

  @override
  bool shouldRepaint(covariant _MilestoneFlagPainter old) =>
      old.isDark != isDark;
}
