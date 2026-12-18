import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/star_rating_row.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/data/models/topic.dart';

/// Duolingo-inspired circular 3D S-curve node with active ring, floating
/// start callout, side mascot decoration, and inline locked tooltip popover.
class TopicPathNode extends StatefulWidget {
  const TopicPathNode({
    super.key,
    required this.topic,
    required this.index,
    required this.accent,
    required this.isActive,
    required this.isLocked,
    required this.showLockedTooltip,
    this.lockedMessage,
    required this.showConnectorAbove,
    required this.showSideMascot,
    required this.onTap,
  });

  final Topic topic;
  final int index;
  final SubjectAccent accent;
  final bool isActive;
  final bool isLocked;
  final String? lockedMessage;
  final bool showLockedTooltip;
  final bool showConnectorAbove;
  final bool showSideMascot;
  final VoidCallback onTap;

  @override
  State<TopicPathNode> createState() => _TopicPathNodeState();
}

class _TopicPathNodeState extends State<TopicPathNode> {
  static const double _lip = 6;
  bool _pressed = false;

  double get _horizontalAlignment {
    return switch (widget.index % 4) {
      0 => 0.0,
      1 => 0.44,
      2 => 0.0,
      _ => -0.44,
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final topic = widget.topic;
    final isCompleted = topic.isCompleted;
    final isHighlighted = isCompleted || widget.isActive;

    final nodeColor = isHighlighted
        ? widget.accent.primary
        : (widget.isLocked ? palette.surfaceElevated : palette.surface);
    final lipColor =
        isHighlighted ? widget.accent.shadow : palette.borderStrong;
    final iconColor = isHighlighted
        ? Colors.white
        : (widget.isLocked
            ? palette.muted.withValues(alpha: 0.65)
            : palette.muted);
    final borderColor =
        isHighlighted ? widget.accent.shadow : palette.borderStrong;

    final topOffset = _pressed ? _lip : 0.0;
    final bottomLip = _pressed ? 0.0 : _lip;

    return Column(
      children: [
        if (widget.showConnectorAbove)
          Container(
            width: 4,
            height: 22,
            margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            decoration: BoxDecoration(
              color: isCompleted ? widget.accent.primary : palette.borderStrong,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
        Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            if (widget.showSideMascot)
              Align(
                alignment: _horizontalAlignment >= 0
                    ? const Alignment(-0.82, 0)
                    : const Alignment(0.82, 0),
                child: IgnorePointer(
                  child: Opacity(
                    opacity: widget.isLocked ? 0.52 : 0.92,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        HazirolMascot(
                          size: 64,
                          mood: widget.isLocked
                              ? MascotMood.sleeping
                              : isCompleted
                                  ? MascotMood.proud
                                  : MascotMood.focus,
                          accent: widget.accent,
                          showShadowPad: false,
                        ),
                        const SizedBox(height: 2),
                        StarRatingRow(
                          earned: topic.earnedStars,
                          size: 14,
                          spacing: 3,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Align(
              alignment: Alignment(_horizontalAlignment, 0),
              child: Semantics(
                button: true,
                label:
                    widget.isLocked ? '${topic.title} (Kilidli)' : topic.title,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (_) => setState(() => _pressed = true),
                  onTapUp: (_) => setState(() => _pressed = false),
                  onTapCancel: () => setState(() => _pressed = false),
                  onTap: () {
                    AppHaptics.light();
                    widget.onTap();
                  },
                  child: SizedBox(
                    width: 210,
                    child: Column(
                      children: [
                        if (widget.isActive)
                          _StartCallout(accent: widget.accent),
                        Container(
                          padding: widget.isActive
                              ? const EdgeInsets.all(6)
                              : EdgeInsets.zero,
                          decoration: widget.isActive
                              ? BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: widget.accent.primary
                                        .withValues(alpha: 0.42),
                                    width: 3.5,
                                  ),
                                )
                              : null,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 85),
                            curve: Curves.easeOut,
                            width: 76,
                            height: 76,
                            margin: EdgeInsets.only(
                              top: topOffset,
                              bottom: bottomLip,
                            ),
                            decoration: BoxDecoration(
                              color: nodeColor,
                              shape: BoxShape.circle,
                              border: isHighlighted
                                  ? null
                                  : Border.all(color: borderColor, width: 2),
                              boxShadow: bottomLip > 0
                                  ? [
                                      BoxShadow(
                                        color: lipColor,
                                        offset: Offset(0, bottomLip),
                                        blurRadius: 0,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Center(
                              child: widget.isActive &&
                                      widget.index > 0 &&
                                      !isCompleted
                                  ? const RewardAnimation(RewardMotion.topic,
                                      size: 50)
                                  : AppSvgIcon(
                                      isCompleted
                                          ? AppIconAssets.nodeCheck
                                          : (widget.isActive
                                              ? AppIconAssets.nodeStar
                                              : (widget.isLocked
                                                  ? AppIconAssets.nodeLock
                                                  : AppIconAssets.nodeBook)),
                                      size: 32,
                                      color: !isHighlighted && !widget.isLocked
                                          ? iconColor
                                          : null,
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        if (!widget.isLocked)
                          StarRatingRow(
                            earned: topic.earnedStars,
                            size: 16,
                            spacing: 4,
                          ),
                        const SizedBox(height: 5),
                        Text(
                          topic.title,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: widget.isLocked
                                        ? palette.muted
                                        : palette.ink,
                                  ),
                        ),
                        if (topic.bestScorePercent != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            'Ən yaxşı: ${topic.bestScorePercent}%',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: widget.accent.primary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: widget.showLockedTooltip
              ? _LockedTooltipPopover(
                  key: ValueKey('locked_${topic.id}'),
                  title: topic.title,
                  message: widget.lockedMessage,
                  alignmentX: _horizontalAlignment,
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _StartCallout extends StatelessWidget {
  const _StartCallout({required this.accent});

  final SubjectAccent accent;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(
              color: palette.borderStrong,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: palette.border,
                offset: const Offset(0, 2),
                blurRadius: 0,
              ),
            ],
          ),
          child: Text(
            'BAŞLA',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontSize: 12,
                  color: accent.primary,
                  letterSpacing: 0.6,
                ),
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -4),
          child: Transform.rotate(
            angle: 0.785,
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: palette.surface,
                border: Border(
                  right: BorderSide(color: palette.borderStrong, width: 1.5),
                  bottom: BorderSide(color: palette.borderStrong, width: 1.5),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 2),
      ],
    );
  }
}

class _LockedTooltipPopover extends StatelessWidget {
  const _LockedTooltipPopover({
    super.key,
    required this.title,
    this.message,
    required this.alignmentX,
  });

  final String title;
  final String? message;
  final double alignmentX;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        children: [
          Align(
            alignment: Alignment(alignmentX, 0),
            child: Transform.translate(
              offset: const Offset(0, 5),
              child: Transform.rotate(
                angle: 0.785,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: palette.surface,
                    border: Border(
                      top: BorderSide(color: palette.borderStrong, width: 1.5),
                      left: BorderSide(color: palette.borderStrong, width: 1.5),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: palette.borderStrong, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: palette.border,
                  offset: const Offset(0, 4),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: palette.muted,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  message ??
                      'Yuxarıdakı bütün səviyyələri tamamla ki, giriş açılsın!',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: palette.muted,
                      ),
                ),
                const SizedBox(height: AppSpacing.md),
                const TactileButton(
                  label: 'ƏLÇATAN DEYİL',
                  height: 46,
                  onPressed: null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
