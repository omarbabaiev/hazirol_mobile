import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/features/feed/feed_reaction.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

/// Wraps a feed post card (or reaction button) to support:
/// - **Double-tap anywhere** -> quick like (`FeedReaction.love`)
/// - **Long-press + drag without lifting** -> floating reaction bar where
///   sliding across emojis magnifies/highlights the choice and releasing sends
///   that reaction with a chunky 3D burst animation.
class IziReactionRegion extends StatefulWidget {
  const IziReactionRegion({
    super.key,
    required this.child,
    this.enabled = true,
    this.onDoubleTapLike,
    this.onSelectReaction,
    this.currentReaction,
  });

  final Widget child;
  final bool enabled;
  final ValueChanged<Offset>? onDoubleTapLike;
  final void Function(FeedReaction reaction, Offset localPosition)?
      onSelectReaction;
  final FeedReaction? currentReaction;

  @override
  State<IziReactionRegion> createState() => _IziReactionRegionState();
}

class _IziReactionRegionState extends State<IziReactionRegion> {
  static const _barHeight = 64.0;
  static const _itemWidth = 54.0;
  static const _barPaddingH = 10.0;
  static const _barWidth =
      _itemWidth * 5 + _barPaddingH * 2 + 4; // +4 for 2px border on each side

  OverlayEntry? _overlay;
  final _hovered = ValueNotifier<FeedReaction?>(null);
  Rect _barRect = Rect.zero;
  Offset _anchorLocal = Offset.zero;
  Offset _doubleTapLocal = Offset.zero;

  @override
  void dispose() {
    _removeOverlay();
    _hovered.dispose();
    super.dispose();
  }

  void _removeOverlay() {
    _overlay?.remove();
    _overlay = null;
  }

  void _showBar(Offset globalPos) {
    if (!widget.enabled || widget.onSelectReaction == null) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return;
    final overlayState = Overlay.of(context, rootOverlay: true);
    final screen = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);

    _anchorLocal = box.globalToLocal(globalPos);
    final clampedLeft = (globalPos.dx - _barWidth / 2)
        .clamp(12.0, (screen.width - _barWidth - 12.0).clamp(12.0, screen.width));
    final aboveTop = globalPos.dy - _barHeight - 34;
    final showBelow = aboveTop < pad.top + 16;
    final top = showBelow ? globalPos.dy + 28 : aboveTop;
    _barRect = Rect.fromLTWH(clampedLeft, top, _barWidth, _barHeight);

    _hovered.value = _hitTest(globalPos);
    AppHaptics.tap();

    _removeOverlay();
    _overlay = OverlayEntry(
      builder: (_) => _ReactionBarOverlay(
        barRect: _barRect,
        hovered: _hovered,
        current: widget.currentReaction,
        showBelow: showBelow,
      ),
    );
    overlayState.insert(_overlay!);
  }

  FeedReaction? _hitTest(Offset globalPos) {
    final expanded = _barRect.inflate(38);
    if (!expanded.contains(globalPos)) return null;
    final relativeX = (globalPos.dx - (_barRect.left + _barPaddingH))
        .clamp(0.0, _itemWidth * FeedReaction.values.length - 0.1);
    final index = (relativeX ~/ _itemWidth)
        .clamp(0, FeedReaction.values.length - 1);
    return FeedReaction.values[index];
  }

  void _onLongPressMove(LongPressMoveUpdateDetails details) {
    if (_overlay == null) return;
    final next = _hitTest(details.globalPosition);
    if (next != _hovered.value) {
      _hovered.value = next;
      if (next != null) AppHaptics.tap();
    }
  }

  void _onLongPressEnd(LongPressEndDetails details) {
    if (_overlay == null) return;
    final picked = _hovered.value;
    _removeOverlay();
    _hovered.value = null;
    if (picked != null && widget.onSelectReaction != null) {
      AppHaptics.success();
      widget.onSelectReaction!(picked, _anchorLocal);
    }
  }

  void _onLongPressCancel() {
    _removeOverlay();
    _hovered.value = null;
  }

  void _recordDoubleTap(TapDownDetails details) {
    final box = context.findRenderObject() as RenderBox?;
    _doubleTapLocal = box == null
        ? details.localPosition
        : box.globalToLocal(details.globalPosition);
  }

  void _handleDoubleTap() {
    if (!widget.enabled || widget.onDoubleTapLike == null) return;
    AppHaptics.success();
    widget.onDoubleTapLike!(_doubleTapLocal);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onDoubleTapDown: widget.onDoubleTapLike == null ? null : _recordDoubleTap,
      onDoubleTap: widget.onDoubleTapLike == null ? null : _handleDoubleTap,
      onLongPressStart: widget.onSelectReaction == null
          ? null
          : (details) => _showBar(details.globalPosition),
      onLongPressMoveUpdate:
          widget.onSelectReaction == null ? null : _onLongPressMove,
      onLongPressEnd:
          widget.onSelectReaction == null ? null : _onLongPressEnd,
      onLongPressCancel:
          widget.onSelectReaction == null ? null : _onLongPressCancel,
      child: widget.child,
    );
  }
}

class _ReactionBarOverlay extends StatelessWidget {
  const _ReactionBarOverlay({
    required this.barRect,
    required this.hovered,
    required this.current,
    required this.showBelow,
  });

  final Rect barRect;
  final ValueNotifier<FeedReaction?> hovered;
  final FeedReaction? current;
  final bool showBelow;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned.fill(
            child: ColoredBox(color: Colors.black.withValues(alpha: 0.14)),
          ),
          Positioned(
            left: barRect.left,
            top: barRect.top,
            width: barRect.width,
            height: barRect.height,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.72, end: 1.0),
              curve: Curves.easeOutBack,
              duration: reduced
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              builder: (_, scale, child) => Transform.scale(
                scale: scale,
                alignment: showBelow
                    ? Alignment.topCenter
                    : Alignment.bottomCenter,
                child: child,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: p.surfaceElevated,
                  borderRadius: BorderRadius.circular(34),
                  border: Border.all(color: p.border, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                    BoxShadow(
                      color: p.border,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ValueListenableBuilder<FeedReaction?>(
                  valueListenable: hovered,
                  builder: (context, active, _) => Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final reaction in FeedReaction.values)
                        Expanded(
                          child: _ReactionItem(
                            reaction: reaction,
                            active: active == reaction,
                            selected: current == reaction,
                            showBelow: showBelow,
                            reduced: reduced,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReactionItem extends StatelessWidget {
  const _ReactionItem({
    required this.reaction,
    required this.active,
    required this.selected,
    required this.showBelow,
    required this.reduced,
  });

  final FeedReaction reaction;
  final bool active;
  final bool selected;
  final bool showBelow;
  final bool reduced;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final dur = reduced ? Duration.zero : const Duration(milliseconds: 140);
    return SizedBox(
      width: 54,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          if (active)
            Positioned(
              top: showBelow ? null : -34,
              bottom: showBelow ? -34 : null,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: reaction.faceColor,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: reaction.edgeColor,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  reaction.label,
                  maxLines: 1,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: AppFontSize.xs,
                    fontWeight: FontWeight.w800,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            ),
          AnimatedContainer(
            duration: dur,
            curve: Curves.easeOutBack,
            width: active ? 48 : 42,
            height: active ? 48 : 42,
            transform: Matrix4.translationValues(
              0,
              active ? (showBelow ? 10 : -14) : 0,
              0,
            ),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active
                  ? reaction.topColor.withValues(alpha: 0.25)
                  : selected
                      ? reaction.faceColor.withValues(alpha: 0.14)
                      : Colors.transparent,
              border: selected || active
                  ? Border.all(
                      color: reaction.faceColor.withValues(
                        alpha: active ? 0.9 : 0.45,
                      ),
                      width: 2,
                    )
                  : null,
            ),
            child: AnimatedScale(
              scale: active ? 1.32 : 1.0,
              duration: dur,
              curve: Curves.easeOutBack,
              child: Text(
                reaction.emoji,
                style: const TextStyle(
                  fontSize: AppFontSize.xl,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          ),
          if (selected && !active)
            Positioned(
              bottom: 2,
              child: Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: reaction.faceColor == Colors.transparent
                      ? p.primary
                      : reaction.faceColor,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Compact stacked circular emoji badges matching Duolingo's reaction summary.
class ReactionSummaryPills extends StatelessWidget {
  const ReactionSummaryPills({super.key, required this.reactions});
  final List<FeedReaction> reactions;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final items = reactions.take(3).toList();
    if (items.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 26,
      width: 24.0 + (items.length - 1) * 16.0,
      child: Stack(
        children: [
          for (var i = 0; i < items.length; i++)
            Positioned(
              left: i * 16.0,
              child: Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.surfaceElevated,
                  border: Border.all(color: p.canvas, width: 1.8),
                ),
                child: Text(
                  items[i].emoji,
                  style: const TextStyle(fontSize: AppFontSize.xs),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
