import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';

/// Shared bottom inset so scrollable screens clear the glass nav bar.
///
/// Note: `glass_bottom_navigation` requires Dart SDK ^3.11; this widget
/// provides the same frosted / liquid-glass look for SDK 3.9.
class FloatingBottomNav extends StatefulWidget {
  static const clearanceHeight = 100.0;
  static const _barHeight = 64.0;
  static const _animDuration = Duration(milliseconds: 480);

  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<FloatingNavItem> items;

  const FloatingBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  State<FloatingBottomNav> createState() => _FloatingBottomNavState();
}

class _FloatingBottomNavState extends State<FloatingBottomNav>
    with SingleTickerProviderStateMixin {
  late final AnimationController _liquid;
  late Animation<double> _t;

  int _fromIndex = 0;
  int _toIndex = 0;

  @override
  void initState() {
    super.initState();
    _fromIndex = widget.currentIndex;
    _toIndex = widget.currentIndex;
    _liquid = AnimationController(
      vsync: this,
      duration: FloatingBottomNav._animDuration,
    );
    _t = CurvedAnimation(
      parent: _liquid,
      curve: const Cubic(0.22, 1.15, 0.36, 1),
    );
  }

  @override
  void didUpdateWidget(covariant FloatingBottomNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex == widget.currentIndex) return;
    _fromIndex = oldWidget.currentIndex;
    _toIndex = widget.currentIndex;
    _liquid.forward(from: 0);
  }

  @override
  void dispose() {
    _liquid.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inactiveColor =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final surface = (isDark ? const Color(0xFF1A2430) : Colors.white)
        .withValues(alpha: isDark ? 0.72 : 0.78);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      child: FractionallySizedBox(
        widthFactor: 0.92,
        child: SizedBox(
          height: FloatingBottomNav._barHeight,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.1)
                        : Colors.white.withValues(alpha: 0.75),
                    width: 1.1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary
                          .withValues(alpha: isDark ? 0.16 : 0.1),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                      spreadRadius: -6,
                    ),
                    BoxShadow(
                      color:
                          Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final itemWidth =
                          constraints.maxWidth / widget.items.length;
                      const gap = 3.0;
                      final pillWidth = itemWidth - gap;

                      return AnimatedBuilder(
                        animation: _t,
                        builder: (context, _) {
                          final progress =
                              _liquid.isAnimating ? _t.value : 1.0;
                          final fromLeft =
                              _fromIndex * itemWidth + gap / 2;
                          final toLeft = _toIndex * itemWidth + gap / 2;
                          final travel = (toLeft - fromLeft).abs();
                          final stretch =
                              math.sin(progress * math.pi) * travel * 0.38;
                          final left = fromLeft +
                              (toLeft - fromLeft) * progress -
                              stretch / 2;
                          final width = pillWidth + stretch;
                          final squash =
                              1 - (math.sin(progress * math.pi) * 0.08);
                          final pillHeight =
                              constraints.maxHeight * squash;
                          final top =
                              (constraints.maxHeight - pillHeight) / 2;

                          return Stack(
                            children: [
                              Positioned(
                                left: left,
                                top: top,
                                width: width,
                                height: pillHeight,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        AppColors.primary.withValues(
                                          alpha: isDark ? 0.55 : 0.5,
                                        ),
                                        AppColors.primaryDark.withValues(
                                          alpha: isDark ? 0.4 : 0.35,
                                        ),
                                      ],
                                    ),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: isDark ? 0.12 : 0.28,
                                      ),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primary.withValues(
                                          alpha: 0.22 +
                                              math.sin(progress * math.pi) *
                                                  0.12,
                                        ),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Row(
                                children: List.generate(widget.items.length,
                                    (index) {
                                  final item = widget.items[index];
                                  final selected =
                                      widget.currentIndex == index;
                                  return Expanded(
                                    child: _NavItemButton(
                                      item: item,
                                      isSelected: selected,
                                      inactiveColor: inactiveColor,
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        widget.onTap(index);
                                      },
                                    ),
                                  );
                                }),
                              ),
                            ],
                          );
                        },
                      );
                    },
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

class _NavItemButton extends StatelessWidget {
  final FloatingNavItem item;
  final bool isSelected;
  final Color inactiveColor;
  final VoidCallback onTap;

  const _NavItemButton({
    required this.item,
    required this.isSelected,
    required this.inactiveColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: AnimatedScale(
          scale: isSelected ? 1.08 : 1,
          duration: FloatingBottomNav._animDuration,
          curve: Curves.easeOutCubic,
          child: Icon(
            isSelected ? (item.activeIcon ?? item.icon) : item.icon,
            size: isSelected ? 24 : 22,
            color: isSelected ? Colors.white : inactiveColor,
          ),
        ),
      ),
    );
  }
}

class FloatingNavItem {
  final IconData icon;
  final IconData? activeIcon;
  final String? label;

  const FloatingNavItem({
    required this.icon,
    this.activeIcon,
    this.label,
  });
}
