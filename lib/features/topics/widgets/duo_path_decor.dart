import 'izi_guide.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/design_system/widgets/streak_chest.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_press.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';

/// Smooth sine-wave horizontal alignment in [-0.46, 0.46] for Duolingo-style
/// winding path items. Curves left first (with İzi standing opposite on the
/// right), then sweeps across center to the right for a true S-curve.
double duoCurveAlignment(int step) {
  if (step <= 0) return 0.0;
  return (math.sin(step * 1.35) * -0.46).clamp(-0.46, 0.46);
}

class PathNodeGlossPainter extends CustomPainter {
  const PathNodeGlossPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 78, size.height / 64);
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      const Rect.fromLTWH(10, 7, 58, 46),
      math.pi * 1.12,
      math.pi * 0.44,
      false,
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(PathNodeGlossPainter oldDelegate) => false;
}

/// Interactive İzi mascot standing on a subtle ground pad beside the path.
class DuoSideMascot extends StatelessWidget {
  const DuoSideMascot({
    super.key,
    required this.mood,
    required this.accent,
    this.size = 82,
    this.earnedStars = 0,
    required this.pathAlignment,
    this.muted = false,
    this.guide = false,
    this.guideOrigin,
  });

  final MascotMood mood;
  final int earnedStars;
  final SubjectAccent accent;
  bool get onRightSide => pathAlignment <= 0;
  final double pathAlignment;
  static const topicLabelWidth = 176.0;
  final double size;
  final bool muted, guide;
  final GlobalKey? guideOrigin;

  String get _pose => switch (mood) {
        MascotMood.sleeping => 'sleep',
        MascotMood.proud || MascotMood.celebrating => 'star',
        MascotMood.focus || MascotMood.excited || MascotMood.reading => 'read',
        _ => 'wave',
      };

  @override
  Widget build(BuildContext context) {
    final dark = context.palette.brightness == Brightness.dark;
    final deps = AppScope.maybeOf(context);
    Widget fox = guide && !muted
        ? (deps == null
            ? IziGuide(size: size, onPath: true)
            : ListenableBuilder(
                listenable: Listenable.merge([
                  deps.rewards,
                  deps.outfitRevision,
                  deps.authRepository.changes
                ]),
                builder: (_, __) => IziGuide(size: size, onPath: true)))
        : Image.asset(
            'assets/images/izi_map_$_pose.png',
            width: size,
            height: size,
            excludeFromSemantics: true,
          );
    if (muted) {
      // Map luminance to a narrow blue-grey range, keeping the eyes visible.
      final base = dark ? 12.0 : 83.0;
      final gain = dark ? 0.22 : 0.5;
      fox = ColorFiltered(
        colorFilter: ColorFilter.matrix([
          for (final offset in [base, base + 15, base + 23]) ...[
            0.21 * gain,
            0.72 * gain,
            0.07 * gain,
            0,
            offset
          ],
          0,
          0,
          0,
          1,
          0,
        ]),
        child: fox,
      );
    }
    final mascot = HazirolMascot(
      idleMotion: !muted,
      mood: mood,
      artwork: SizedBox(
        width: size,
        height: size * 1.22,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            Positioned(
              top: size * 0.81,
              child: Container(
                width: size * 0.78,
                height: size * 0.19,
                decoration: BoxDecoration(
                  color: (muted ? context.palette.muted : accent.primary)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(size),
                ),
              ),
            ),
            Transform.flip(flipX: !onRightSide, child: fox),
            Positioned(
              bottom: 0,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final i in [-1, 0, 1])
                    Transform.translate(
                      offset: Offset(0, i == 0 ? size * 0.05 : 0),
                      child: Transform.rotate(
                        angle: i * 0.22,
                        child: Icon(
                          Icons.star_rounded,
                          size: size * 0.28,
                          color: muted || i + 1 >= earnedStars
                              ? (dark
                                  ? const Color(0xFF394A54)
                                  : const Color(0xFFB2C2CC))
                              : const Color(0xFFFFC52E),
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
    return LayoutBuilder(builder: (context, constraints) {
      // Reserve the topic's full hit area and shrink art on narrow phones.
      final space = (constraints.maxWidth - topicLabelWidth) *
          (1 + pathAlignment.abs()) /
          2;
      if (space < 44) return const SizedBox.shrink();
      return Align(
        alignment: onRightSide ? Alignment.centerRight : Alignment.centerLeft,
        child: SizedBox(
          width: space,
          child: Center(
            child: guideOrigin == null || !guide
                ? FittedBox(fit: BoxFit.scaleDown, child: mascot)
                : _GuideWalk(
                    origin: guideOrigin!,
                    child: FittedBox(fit: BoxFit.scaleDown, child: mascot)),
          ),
        ),
      );
    });
  }
}

/// Measure after layout so chest rows and multi-line labels count toward the hop.
class _GuideWalk extends StatefulWidget {
  const _GuideWalk({required this.origin, required this.child});
  final GlobalKey origin;
  final Widget child;
  @override
  State<_GuideWalk> createState() => _GuideWalkState();
}

class _GuideWalkState extends State<_GuideWalk> {
  Offset? start;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || MediaQuery.disableAnimationsOf(context)) return;
      final from = widget.origin.currentContext?.findRenderObject();
      final to = context.findRenderObject();
      if (from is! RenderBox ||
          to is! RenderBox ||
          !from.hasSize ||
          !to.hasSize) {
        setState(() => start = Offset.zero);
        return;
      }
      final delta =
          to.globalToLocal(from.localToGlobal(from.size.center(Offset.zero))) -
              to.size.center(Offset.zero);
      setState(() => start = delta.isFinite ? delta : Offset.zero);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    if (start == null) return Opacity(opacity: 0, child: widget.child);
    return TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: 920),
        tween: Tween(begin: 0, end: 1),
        child: widget.child,
        builder: (_, v, child) => Transform.translate(
            offset: start! * (1 - Curves.easeInOut.transform(v)),
            child: child));
  }
}

/// Treasure chest placed directly along the winding S-curve path.
class DuoPathChestNode extends StatelessWidget {
  const DuoPathChestNode({
    super.key,
    required this.chest,
    required this.unlocked,
    required this.alignmentX,
    this.accent,
  });

  final TopicChest chest;
  final bool unlocked;
  final double alignmentX;
  final SubjectAccent? accent;

  static const ColorFilter _greyscaleFilter = ColorFilter.matrix(<double>[
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ]);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final rewards = AppScope.of(context).rewards;
    final claimed = rewards.state.claimed(chest);
    final isDark = palette.brightness == Brightness.dark;

    return Align(
      alignment: Alignment(alignmentX, 0),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Semantics(
          label: claimed
              ? 'Mükafat sandığı alınıb'
              : unlocked
                  ? 'Mövzu sandığını aç'
                  : 'Kilidli sandıq — əvvəlki mövzunu tamamla',
          button: true,
          enabled: true,
          child: FocusableActionDetector(
            actions: {
              ActivateIntent: CallbackAction<ActivateIntent>(
                onInvoke: (_) {
                  AppHaptics.light();
                  if (unlocked) {
                    showStreakChest(context, chest: chest);
                  } else {
                    showIziNotice(
                      context,
                      'Əvvəlki mövzunu tamamla ki, bu sandıq açılsın!',
                    );
                  }
                  return null;
                },
              ),
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                AppHaptics.light();
                if (unlocked) {
                  showStreakChest(context, chest: chest);
                } else {
                  showIziNotice(
                    context,
                    'Əvvəlki mövzunu tamamla ki, bu sandıq açılsın!',
                  );
                }
              },
              onLongPress: unlocked
                  ? () {
                      AppHaptics.select();
                      showStreakChest(context, chest: chest);
                    }
                  : null,
              child: SizedBox(
                width: 96,
                height: 82,
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    if (unlocked && !claimed)
                      Container(
                        width: 72,
                        height: 54,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppRadius.xl),
                          boxShadow: [
                            BoxShadow(
                              color: (accent?.primary ?? AppColors.primary)
                                  .withValues(alpha: isDark ? 0.28 : 0.20),
                              blurRadius: 18,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ),
                    if (!unlocked)
                      Opacity(
                        opacity: isDark ? 0.42 : 0.50,
                        child: ColorFiltered(
                          colorFilter: _greyscaleFilter,
                          child: const AppSvgIcon(
                            AppIconAssets.iziDailyChest,
                            size: 68,
                          ),
                        ),
                      )
                    else if (claimed)
                      const RewardAnimation(
                        RewardMotion.legendaryChest,
                        size: 86,
                        controller: AlwaysStoppedAnimation(1.0),
                      )
                    else
                      const AppSvgIcon(
                        AppIconAssets.iziDailyChest,
                        size: 72,
                      ),
                    if (claimed)
                      Positioned(
                        right: 8,
                        bottom: 6,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: AppColors.success,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: palette.canvas,
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Duolingo-style unit completion trophy cup with laurel wings and unit number.
class DuoPathTrophyNode extends StatefulWidget {
  const DuoPathTrophyNode({
    super.key,
    required this.unitNumber,
    required this.completed,
    required this.accent,
    required this.label,
    this.onTap,
    this.crowned = false,
  });

  final bool crowned;
  final int unitNumber;
  final bool completed;
  final SubjectAccent accent;
  final String label;
  final VoidCallback? onTap;

  @override
  State<DuoPathTrophyNode> createState() => _DuoPathTrophyNodeState();
}

class _DuoPathTrophyNodeState extends State<DuoPathTrophyNode> {
  late final TactilePressController _press;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _press = TactilePressController(onChanged: _setPressed);
  }

  @override
  void didUpdateWidget(covariant DuoPathTrophyNode oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onTap == null && _pressed) {
      _press.cancel();
    }
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _setPressed(bool next) {
    if (_pressed == next) return;
    if (mounted) {
      setState(() => _pressed = next);
    } else {
      _pressed = next;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = palette.brightness == Brightness.dark;

    final bodyColor = widget.completed
        ? widget.accent.primary
        : (isDark ? const Color(0xFF33434B) : const Color(0xFFE5E7EB));
    final shadeColor = widget.completed
        ? widget.accent.shadow
        : (isDark ? const Color(0xFF232F36) : const Color(0xFFCBD5E1));
    final leafColor = widget.completed
        ? widget.accent.primary
        : (isDark ? const Color(0xFF3B4D56) : const Color(0xFFD5DCE3));
    final numberColor = widget.completed
        ? AppColors.onAccent(widget.accent.primary)
        : (isDark ? const Color(0xFF8DA2AD) : const Color(0xFF64748B));

    return Center(
      child: Semantics(
        button: widget.onTap != null,
        label: widget.label,
        child: FocusableActionDetector(
          enabled: widget.onTap != null,
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                if (widget.onTap != null) {
                  AppHaptics.light();
                  widget.onTap!();
                }
                return null;
              },
            ),
          },
          child: TactilePressListener(
            controller: _press,
            enabled: widget.onTap != null,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapCancel: widget.onTap == null ? null : _press.cancel,
              onTap: widget.onTap == null
                  ? null
                  : () {
                      AppHaptics.light();
                      widget.onTap!();
                    },
              child: AnimatedContainer(
                duration: TactilePressController.animationDuration(
                  pressed: _pressed,
                  reduceMotion: MediaQuery.disableAnimationsOf(context),
                ),
                curve: Curves.easeOut,
              margin: EdgeInsets.only(
                  top: _pressed ? 3 : 0, bottom: _pressed ? 0 : 3),
              width: 132,
              height: 86,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: const Size(132, 86),
                    painter: _UnitTrophyPainter(
                      bodyColor: bodyColor,
                      shadeColor: shadeColor,
                      leafColor: leafColor,
                      highlighted: widget.completed,
                    ),
                  ),
                  Positioned(
                    top: 23,
                    child: widget.crowned
                        ? const AppSvgIcon(AppIconAssets.crown, size: 26)
                        : Text(
                            '${widget.unitNumber}',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  color: numberColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: AppFontSize.lg,
                                ),
                          ),
                  ),
                ],
              ),
            ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UnitTrophyPainter extends CustomPainter {
  const _UnitTrophyPainter({
    required this.bodyColor,
    required this.shadeColor,
    required this.leafColor,
    required this.highlighted,
  });

  final Color bodyColor;
  final Color shadeColor;
  final Color leafColor;
  final bool highlighted;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;

    // Laurel branches on left and right sides
    final leafPaint = Paint()..color = leafColor;
    for (final dir in [-1.0, 1.0]) {
      for (var i = 0; i < 3; i++) {
        canvas.save();
        final y = 32.0 + i * 12.0;
        final x = cx + dir * (33.0 + (1 - i).abs() * 4.0);
        canvas.translate(x, y);
        canvas.rotate(dir * (-0.55 + i * 0.22));
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 15, height: 8),
          leafPaint,
        );
        canvas.restore();
      }
    }

    // Stem + pedestal base (shadow then body)
    final shadePaint = Paint()..color = shadeColor;
    final bodyPaint = Paint()..color = bodyColor;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, 66), width: 34, height: 14),
        const Radius.circular(7),
      ),
      shadePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, 62), width: 34, height: 11),
        const Radius.circular(6),
      ),
      bodyPaint,
    );
    canvas.drawRect(
      Rect.fromCenter(center: Offset(cx, 54), width: 14, height: 12),
      shadePaint,
    );

    // Rounded trophy cup shadow lip
    final cupShadowPath = Path()
      ..moveTo(cx - 25, 18)
      ..quadraticBezierTo(cx, 10, cx + 25, 18)
      ..lineTo(cx + 22, 43)
      ..quadraticBezierTo(cx + 18, 57, cx, 57)
      ..quadraticBezierTo(cx - 18, 57, cx - 22, 43)
      ..close();
    canvas.drawPath(cupShadowPath, shadePaint);

    // Main cup face
    final cupPath = Path()
      ..moveTo(cx - 25, 15)
      ..quadraticBezierTo(cx, 7, cx + 25, 15)
      ..lineTo(cx + 22, 39)
      ..quadraticBezierTo(cx + 18, 52, cx, 52)
      ..quadraticBezierTo(cx - 18, 52, cx - 22, 39)
      ..close();
    canvas.drawPath(cupPath, bodyPaint);

    // Subtle specular sheen
    if (highlighted) {
      final sheenPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromLTWH(cx - 18, 17, 22, 18),
        math.pi * 1.08,
        math.pi * 0.45,
        false,
        sheenPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_UnitTrophyPainter oldDelegate) =>
      oldDelegate.bodyColor != bodyColor ||
      oldDelegate.shadeColor != shadeColor ||
      oldDelegate.leafColor != leafColor ||
      oldDelegate.highlighted != highlighted;
}
