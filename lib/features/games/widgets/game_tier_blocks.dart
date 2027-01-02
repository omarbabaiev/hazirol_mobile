import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

/// Duolingo `XP Ramp Up`-style 3 stepped rising reward bars (e.g. `+15 | +20 | +25`).
class GameSteppedXpBlocks extends StatelessWidget {
  const GameSteppedXpBlocks({
    super.key,
    required this.rewards,
    this.activeIndex = 0,
    this.completedCount = 0,
    this.dimmed = false,
    this.blockColor = const Color(0xFFFFFFFF),
    this.labelColor = const Color(0xFF5D21B6),
    this.height = 76,
    this.showLabels = true,
  });

  final List<int> rewards;
  final int activeIndex;
  final int completedCount;
  final bool dimmed;
  final Color blockColor;
  final Color labelColor;
  final double height;
  final bool showLabels;

  @override
  Widget build(BuildContext context) {
    final safeRewards = rewards.isEmpty ? const [15, 20, 25] : rewards;
    final count = safeRewards.length;
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: _StepBar(
                xp: safeRewards[i],
                ratio: 0.44 + (0.56 * (i + 1) / count),
                maxHeight: height,
                isActive: !dimmed && i == activeIndex,
                isCompleted: !dimmed && i < completedCount,
                dimmed: dimmed,
                blockColor: blockColor,
                labelColor: labelColor,
                showLabel: showLabels,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StepBar extends StatelessWidget {
  const _StepBar({
    required this.xp,
    required this.ratio,
    required this.maxHeight,
    required this.isActive,
    required this.isCompleted,
    required this.dimmed,
    required this.blockColor,
    required this.labelColor,
    required this.showLabel,
  });

  final int xp;
  final double ratio;
  final double maxHeight;
  final bool isActive;
  final bool isCompleted;
  final bool dimmed;
  final Color blockColor;
  final Color labelColor;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final fillColor = dimmed
        ? Colors.white.withValues(alpha: 0.22)
        : isCompleted
            ? const Color(0xFF58CC02)
            : isActive
                ? blockColor
                : blockColor.withValues(alpha: 0.30);
    final textColor = dimmed
        ? Colors.white60
        : isCompleted
            ? Colors.white
            : isActive
                ? labelColor
                : Colors.white.withValues(alpha: 0.90);
    return Container(
      height: maxHeight * ratio,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fillColor,
        borderRadius: BorderRadius.circular(10),
        border: isActive
            ? Border.all(color: Colors.white, width: 2.5)
            : Border.all(
                color: Colors.white.withValues(alpha: dimmed ? 0.14 : 0.22),
                width: 1.5,
              ),
        boxShadow: isActive
            ? const [
                BoxShadow(
                  color: Colors.black26,
                  offset: Offset(0, 3),
                )
              ]
            : null,
      ),
      child: showLabel
          ? FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  '+$xp',
                  style: TextStyle(
                    color: textColor,
                    fontSize: AppFontSize.sm,
                    fontWeight: FontWeight.w900,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

/// Stacked 3-level card cluster inspired by Duolingo `XP Ramp Up` lobby.
class GameTierCard extends StatelessWidget {
  const GameTierCard({
    super.key,
    required this.tierNumber,
    required this.rewards,
    required this.isActive,
    required this.isCompleted,
    required this.activeStepInTier,
    required this.surfaceColor,
    required this.accentLabelColor,
    this.locked = false,
  });

  final int tierNumber;
  final List<int> rewards;
  final bool isActive;
  final bool isCompleted;
  final int activeStepInTier;
  final Color surfaceColor;
  final Color accentLabelColor;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final bg = isActive
        ? surfaceColor
        : isCompleted
            ? surfaceColor.withValues(alpha: 0.72)
            : Colors.black.withValues(alpha: 0.18);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive
              ? Colors.white.withValues(alpha: 0.85)
              : Colors.white.withValues(alpha: 0.22),
          width: isActive ? 2.5 : 1.5,
        ),
        boxShadow: isActive
            ? const [BoxShadow(color: Colors.black26, offset: Offset(0, 4))]
            : null,
      ),
      child: Stack(
        children: [
          if (isActive)
            Positioned.fill(
              child: IgnorePointer(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: const CustomPaint(painter: _DiagonalSheenPainter()),
                ),
              ),
            ),
          Row(
            children: [
              SizedBox(
                width: 96,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (locked)
                          const Padding(
                            padding: EdgeInsets.only(right: 4),
                            child: Icon(Icons.lock_rounded,
                                size: 14, color: Colors.white70),
                          )
                        else if (isCompleted)
                          const Padding(
                            padding: EdgeInsets.only(right: 4),
                            child: Icon(Icons.check_circle_rounded,
                                size: 15, color: Color(0xFF91E739)),
                          ),
                        Flexible(
                          child: Text(
                            'Səviyyə $tierNumber',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: locked ? Colors.white70 : Colors.white,
                              fontSize: AppFontSize.sm,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${rewards.fold<int>(0, (a, b) => a + b)} XP',
                      style: TextStyle(
                        color: locked
                            ? Colors.white60
                            : const Color(0xFFFFEB89),
                        fontSize: AppFontSize.xs,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GameSteppedXpBlocks(
                  rewards: rewards,
                  height: 52,
                  activeIndex: isActive ? activeStepInTier : -1,
                  completedCount: isCompleted
                      ? rewards.length
                      : isActive
                          ? activeStepInTier
                          : 0,
                  dimmed: locked,
                  labelColor: accentLabelColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DiagonalSheenPainter extends CustomPainter {
  const _DiagonalSheenPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.12);
    final path = Path()
      ..moveTo(size.width * 0.25, 0)
      ..lineTo(size.width * 0.45, 0)
      ..lineTo(size.width * 0.20, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_DiagonalSheenPainter old) => false;
}
