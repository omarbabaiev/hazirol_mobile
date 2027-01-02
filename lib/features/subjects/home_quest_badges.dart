import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_press.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

class HomeQuestBadges extends StatelessWidget {
  const HomeQuestBadges({
    super.key,
    required this.streakDays,
    required this.dailySolved,
    required this.dailyGoal,
    required this.goalReady,
    required this.onStreakTap,
    required this.onGoalTap,
  });

  final int streakDays;
  final int dailySolved;
  final int dailyGoal;
  final bool goalReady;
  final VoidCallback onStreakTap;
  final VoidCallback onGoalTap;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width < 345 ? 50.0 : 56.0;
    final complete = dailySolved >= dailyGoal && dailyGoal > 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _QuestBadge(
          key: const Key('home_floating_streak'),
          width: width,
          semantics: 'Gündəlik seriya: $streakDays gün',
          label: '$streakDays gün',
          icon: AppIconAssets.streakFlame,
          color: AppColors.streakAccent,
          shadow: AppColors.streakShadow,
          onTap: onStreakTap,
        ),
        const SizedBox(height: 10),
        _QuestBadge(
          key: const Key('home_floating_goal'),
          width: width,
          semantics: goalReady
              ? 'Gündəlik hədəf tamamlandı. Mükafatı al'
              : 'Gündəlik hədəf: $dailySolved/$dailyGoal',
          label: goalReady ? 'Hazır!' : '$dailySolved/$dailyGoal',
          icon: goalReady ? AppIconAssets.iziGoalChest : AppIconAssets.iziGoal,
          color: complete ? const Color(0xFF91E739) : const Color(0xFF46CEFF),
          shadow: complete ? const Color(0xFF409707) : const Color(0xFF087DB9),
          progress:
              dailyGoal > 0 ? (dailySolved / dailyGoal).clamp(0.0, 1.0) : 0,
          onTap: onGoalTap,
        ),
      ],
    );
  }
}

class _QuestBadge extends StatefulWidget {
  const _QuestBadge({
    super.key,
    required this.width,
    required this.semantics,
    required this.label,
    required this.icon,
    required this.color,
    required this.shadow,
    required this.onTap,
    this.progress,
  });

  final double width;
  final String semantics;
  final String label;
  final String icon;
  final Color color;
  final Color shadow;
  final VoidCallback onTap;
  final double? progress;

  @override
  State<_QuestBadge> createState() => _QuestBadgeState();
}

class _QuestBadgeState extends State<_QuestBadge> {
  late final TactilePressController _pressController;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _pressController = TactilePressController(onChanged: _press);
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  void _press(bool value) {
    if (_pressed == value) return;
    if (mounted) {
      setState(() => _pressed = value);
    } else {
      _pressed = value;
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.width;
    final color = widget.color;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final face = Theme.of(context).brightness == Brightness.dark
        ? AppColors.darkBackground
        : Colors.white;
    final shadows = [
      if (!_pressed)
        BoxShadow(color: widget.shadow, offset: const Offset(0, 3)),
    ];
    final medallion = Container(
      width: width,
      height: width,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.alphaBlend(color.withValues(alpha: .22), face), face],
        ),
        boxShadow: shadows,
      ),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: widget.progress ?? 1),
        duration:
            reduceMotion ? Duration.zero : const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
        builder: (_, value, child) => CustomPaint(
          painter: _BadgeRing(color,
              Color.alphaBlend(color.withValues(alpha: .35), face), value),
          child: child,
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: Center(
            child: AnimatedSwitcher(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 250),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: AppSvgIcon(widget.icon,
                  key: ValueKey(widget.icon), size: width * .66),
            ),
          ),
        ),
      ),
    );

    final counter = Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: color,
        boxShadow: shadows,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          widget.label,
          maxLines: 1,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            fontSize: AppFontSize.sm,
            height: 1.15,
            fontWeight: FontWeight.w700,
            color: AppColors.darkBackground,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      label: widget.semantics,
      child: FocusableActionDetector(
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              AppHaptics.light();
              widget.onTap();
              return null;
            },
          ),
        },
        child: TactilePressListener(
          controller: _pressController,
          enabled: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapCancel: _pressController.cancel,
            onTap: () {
              AppHaptics.light();
              widget.onTap();
            },
            child: ExcludeSemantics(
              child: SizedBox(
                width: width,
                height: width + 15,
                child: AnimatedSlide(
                  offset: Offset(0, _pressed ? 3 / (width + 15) : 0),
                  duration: TactilePressController.animationDuration(
                    pressed: _pressed,
                    reduceMotion: reduceMotion,
                    up: const Duration(milliseconds: 80),
                  ),
                  curve: Curves.easeOut,
                  child: Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      medallion,
                      Positioned(
                        top: width - 10,
                        left: 1,
                        right: 1,
                        height: 22,
                        child: counter,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Only the visible arc above the counter contributes to progress.
class _BadgeRing extends CustomPainter {
  const _BadgeRing(this.color, this.track, this.progress);

  final Color color;
  final Color track;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 4.0;
    final radius = (size.width - stroke) / 2;
    final gap = math.acos((size.height / 2 - 10) / radius);
    final start = math.pi / 2 + gap;
    final sweep = 2 * (math.pi - gap);
    final bounds = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(bounds, start, sweep, false, paint);
    if (progress > 0) {
      canvas.drawArc(
          bounds, start, sweep * progress, false, paint..color = color);
    }
  }

  @override
  bool shouldRepaint(_BadgeRing old) =>
      color != old.color || track != old.track || progress != old.progress;
}
