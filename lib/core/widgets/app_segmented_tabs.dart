import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';

/// Segmented tabs with the same liquid pill motion as the floating bottom nav.
///
/// Set [scrollable] when labels may overflow (e.g. many subjects).
class AppSegmentedTabs extends StatefulWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final List<Widget>? trailing;
  final bool scrollable;

  /// Matches [FloatingBottomNav] timing / overshoot curve.
  static const animDuration = Duration(milliseconds: 480);
  static const animCurve = Cubic(0.22, 1.15, 0.36, 1);

  const AppSegmentedTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    this.trailing,
    this.scrollable = false,
  });

  @override
  State<AppSegmentedTabs> createState() => _AppSegmentedTabsState();
}

class _AppSegmentedTabsState extends State<AppSegmentedTabs>
    with SingleTickerProviderStateMixin {
  late final AnimationController _liquid;
  late final Animation<double> _t;

  int _fromIndex = 0;
  int _toIndex = 0;

  final _scrollController = ScrollController();
  final _stackKey = GlobalKey();
  final _tabKeys = <GlobalKey>[];
  var _lefts = const <double>[];
  var _widths = const <double>[];
  var _measureScheduled = false;

  @override
  void initState() {
    super.initState();
    _fromIndex = widget.selectedIndex;
    _toIndex = widget.selectedIndex;
    _liquid = AnimationController(
      vsync: this,
      duration: AppSegmentedTabs.animDuration,
    );
    _t = CurvedAnimation(
      parent: _liquid,
      curve: AppSegmentedTabs.animCurve,
    );
    _syncKeys();
    _scheduleMeasure();
  }

  @override
  void didUpdateWidget(covariant AppSegmentedTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncKeys();

    final last = math.max(widget.labels.length - 1, 0);
    final oldIndex = oldWidget.selectedIndex.clamp(0, last).toInt();
    final newIndex = widget.selectedIndex.clamp(0, last).toInt();

    if (oldIndex != newIndex) {
      _fromIndex = oldIndex;
      _toIndex = newIndex;
      _liquid.forward(from: 0);
      if (widget.scrollable) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _scrollToSelected();
        });
      }
    }

    if (oldWidget.labels.length != widget.labels.length ||
        oldWidget.scrollable != widget.scrollable ||
        !_listEquals(oldWidget.labels, widget.labels)) {
      _lefts = const [];
      _widths = const [];
      _scheduleMeasure();
    }
  }

  bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _syncKeys() {
    while (_tabKeys.length < widget.labels.length) {
      _tabKeys.add(GlobalKey());
    }
    if (_tabKeys.length > widget.labels.length) {
      _tabKeys.removeRange(widget.labels.length, _tabKeys.length);
    }
  }

  void _scheduleMeasure() {
    if (!widget.scrollable || _measureScheduled) return;
    _measureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureScheduled = false;
      if (!mounted) return;
      _measureTabs();
      _scrollToSelected(animate: false);
    });
  }

  void _measureTabs() {
    if (!widget.scrollable || _tabKeys.isEmpty) return;

    final lefts = <double>[];
    final widths = <double>[];

    final stackBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (stackBox == null || !stackBox.hasSize) return;

    for (final key in _tabKeys) {
      final ctx = key.currentContext;
      final box = ctx?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return;
      final offset = box.localToGlobal(Offset.zero, ancestor: stackBox);
      lefts.add(offset.dx);
      widths.add(box.size.width);
    }

    if (lefts.length != widget.labels.length) return;
    if (_listEqualsD(_lefts, lefts) && _listEqualsD(_widths, widths)) return;

    setState(() {
      _lefts = lefts;
      _widths = widths;
    });
  }

  bool _listEqualsD(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if ((a[i] - b[i]).abs() > 0.5) return false;
    }
    return true;
  }

  Future<void> _scrollToSelected({bool animate = true}) async {
    if (!mounted || !widget.scrollable || !_scrollController.hasClients) return;

    final last = math.max(_tabKeys.length - 1, 0);
    final index = widget.selectedIndex.clamp(0, last).toInt();
    final duration = animate ? AppSegmentedTabs.animDuration : Duration.zero;
    final curve = AppSegmentedTabs.animCurve;

    if (index == 0) {
      await _scrollController.animateTo(0, duration: duration, curve: curve);
      return;
    }
    if (index >= last) {
      await _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: duration,
        curve: curve,
      );
      return;
    }

    final ctx = _tabKeys[index].currentContext;
    if (ctx == null) return;
    await Scrollable.ensureVisible(
      ctx,
      alignment: 0.5,
      duration: duration,
      curve: curve,
    );
  }

  @override
  void dispose() {
    _liquid.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final count = widget.labels.length;
    if (count == 0) return const SizedBox.shrink();

    final index = widget.selectedIndex.clamp(0, count - 1).toInt();

    return Container(
      padding: const EdgeInsets.all(4),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkInput : AppColors.lightInput,
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        border: isDark
            ? Border.all(color: Colors.white.withValues(alpha: 0.08))
            : null,
      ),
      child: widget.scrollable
          ? _buildScrollable(isDark, index)
          : _buildFixed(isDark, index, count),
    );
  }

  Widget _buildFixed(bool isDark, int index, int count) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 3.0;
        final itemWidth = constraints.maxWidth / count;
        final pillWidth = itemWidth - gap;

        return Stack(
          children: [
            AnimatedBuilder(
              animation: _t,
              builder: (context, _) {
                final progress = _liquid.isAnimating ? _t.value : 1.0;
                final fromLeft = _fromIndex * itemWidth + gap / 2;
                final toLeft = _toIndex * itemWidth + gap / 2;
                final travel = (toLeft - fromLeft).abs();
                final stretch = math.sin(progress * math.pi) * travel * 0.38;
                final left =
                    fromLeft + (toLeft - fromLeft) * progress - stretch / 2;
                final width = pillWidth + stretch;
                final squash = 1 - (math.sin(progress * math.pi) * 0.08);

                // top/bottom — works when maxHeight is unbounded (Column).
                return Positioned(
                  left: left,
                  top: 0,
                  bottom: 0,
                  width: width.clamp(0, constraints.maxWidth),
                  child: Transform.scale(
                    scaleY: squash,
                    child: _LiquidPill(isDark: isDark, progress: progress),
                  ),
                );
              },
            ),
            Row(
              children: [
                for (var i = 0; i < count; i++)
                  Expanded(
                    child: _SegmentTab(
                      label: widget.labels[i],
                      trailing: widget.trailing != null &&
                              i < widget.trailing!.length
                          ? widget.trailing![i]
                          : null,
                      isSelected: index == i,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        widget.onChanged(i);
                      },
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildScrollable(bool isDark, int index) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.radiusXl - 4),
      child: SingleChildScrollView(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Stack(
          key: _stackKey,
          children: [
            AnimatedBuilder(
              animation: _t,
              builder: (context, _) {
                if (_lefts.length != widget.labels.length ||
                    _widths.length != widget.labels.length) {
                  return const SizedBox.shrink();
                }

                final progress = _liquid.isAnimating ? _t.value : 1.0;
                final fromI = _fromIndex.clamp(0, _lefts.length - 1).toInt();
                final toI = _toIndex.clamp(0, _lefts.length - 1).toInt();
                final fromLeft = _lefts[fromI];
                final toLeft = _lefts[toI];
                final fromW = _widths[fromI];
                final toW = _widths[toI];
                final travel = (toLeft - fromLeft).abs();
                final stretch = math.sin(progress * math.pi) * travel * 0.38;
                final width = fromW + (toW - fromW) * progress + stretch;
                final left =
                    fromLeft + (toLeft - fromLeft) * progress - stretch / 2;
                final squash = 1 - (math.sin(progress * math.pi) * 0.08);

                return Positioned(
                  left: left,
                  top: 0,
                  bottom: 0,
                  width: width,
                  child: Transform.scale(
                    scaleY: squash,
                    child: _LiquidPill(isDark: isDark, progress: progress),
                  ),
                );
              },
            ),
            Row(
              children: [
                for (var i = 0; i < widget.labels.length; i++)
                  KeyedSubtree(
                    key: _tabKeys[i],
                    child: _SegmentTab(
                      label: widget.labels[i],
                      trailing: widget.trailing != null &&
                              i < widget.trailing!.length
                          ? widget.trailing![i]
                          : null,
                      isSelected: index == i,
                      expand: false,
                      padded: true,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        widget.onChanged(i);
                      },
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Visual match for the floating nav selection blob.
class _LiquidPill extends StatelessWidget {
  final bool isDark;
  final double progress;

  const _LiquidPill({
    required this.isDark,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary.withValues(alpha: isDark ? 0.55 : 0.85),
            AppColors.primaryDark.withValues(alpha: isDark ? 0.4 : 0.7),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: isDark ? 0.12 : 0.28),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(
              alpha: 0.22 + math.sin(progress * math.pi) * 0.12,
            ),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  final String label;
  final Widget? trailing;
  final bool isSelected;
  final VoidCallback onTap;
  final bool expand;
  final bool padded;

  const _SegmentTab({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.trailing,
    this.expand = true,
    this.padded = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: 10,
          horizontal: padded ? 12 : 4,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (expand)
              Flexible(child: _label(isSelected, secondaryText))
            else
              _label(isSelected, secondaryText),
            if (trailing != null) ...[
              const SizedBox(width: 6),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }

  Widget _label(bool isSelected, Color secondaryText) {
    return AnimatedDefaultTextStyle(
      duration: AppSegmentedTabs.animDuration,
      curve: Curves.easeOutCubic,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: isSelected ? Colors.white : secondaryText,
      ),
      child: Text(
        label,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
