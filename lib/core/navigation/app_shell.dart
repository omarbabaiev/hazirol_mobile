import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// Top-level tab destination registered inside [AppShell].
class AppDestination {
  const AppDestination({
    required this.id,
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.builder,
    this.svgAsset,
    this.activeSvgAsset,
    this.showBadge = false,
  });

  final String id;
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String? svgAsset;
  final String? activeSvgAsset;
  final bool showBadge;
  final WidgetBuilder builder;
}

/// Inherited controller exposed by [AppShell] so child screens can jump tabs.
class AppShellScope extends InheritedWidget {
  const AppShellScope({
    super.key,
    required this.selectedIndex,
    this.selectedId,
    required this.selectTab,
    required super.child,
  });

  final int selectedIndex;
  final String? selectedId;
  final ValueChanged<int> selectTab;

  static AppShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppShellScope>();

  @override
  bool updateShouldNotify(AppShellScope oldWidget) =>
      selectedIndex != oldWidget.selectedIndex ||
      selectedId != oldWidget.selectedId;
}

/// Extensible root shell with Duolingo-inspired crisp bordered active tab badge.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.destinations,
    this.initialIndex = 0,
    this.moreItems = const [],
  }) : assert(destinations.length > 0);

  final List<AppDestination> destinations;
  final int initialIndex;
  final List<AppDestination> moreItems;

  /// Requests switching the active root tab by destination `id` (e.g. `'feed'`).
  static final tabRequest = ValueNotifier<String?>(null);

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late int _selectedIndex =
      widget.initialIndex.clamp(0, widget.destinations.length - 1);

  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    AppShell.tabRequest.addListener(_handleTabRequest);
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleTabRequest());
  }

  void _handleTabRequest() {
    final targetId = AppShell.tabRequest.value;
    if (targetId == null || !mounted) return;
    final idx = widget.destinations.indexWhere((d) => d.id == targetId);
    AppShell.tabRequest.value = null;
    if (idx >= 0) _selectTab(idx);
  }

  @override
  void dispose() {
    AppShell.tabRequest.removeListener(_handleTabRequest);
    super.dispose();
  }

  void _closeMenu() => setState(() => _expanded = false);

  void _openMoreItem(int index) {
    final item = widget.moreItems[index];
    AppHaptics.tap();
    _closeMenu();
    Navigator.of(context).push(MaterialPageRoute<void>(
      settings: RouteSettings(name: '/more/${item.id}'),
      builder: (_) => AppShellScope(
        selectedIndex: _selectedIndex,
        selectTab: _selectTab,
        child: Builder(builder: item.builder),
      ),
    ));
  }

  void _selectTab(int index) {
    final clamped = index.clamp(0, widget.destinations.length - 1);
    setState(() {
      _expanded = false;
      _selectedIndex = clamped;
    });
  }

  @override
  Widget build(BuildContext context) {
    final moreIndex = widget.destinations.length;
    final tabs = [
      ...widget.destinations,
      if (widget.moreItems.isNotEmpty)
        AppDestination(
            id: 'more',
            label: 'Daha çox',
            icon: Icons.more_horiz,
            activeIcon: Icons.more_horiz,
            svgAsset: AppIconAssets.navMore,
            builder: (_) => const SizedBox.shrink()),
    ];
    if (tabs.length == 1) {
      return AppShellScope(
        selectedIndex: 0,
        selectTab: _selectTab,
        child: widget.destinations.first.builder(context),
      );
    }

    final palette = context.palette;

    return AppShellScope(
      selectedIndex: _selectedIndex,
      selectedId: _expanded ? 'more' : widget.destinations[_selectedIndex].id,
      selectTab: _selectTab,
      child: Scaffold(
        body: PopScope(
          canPop: !_expanded,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop && _expanded) _closeMenu();
          },
          child: Stack(fit: StackFit.expand, children: [
            IndexedStack(
              index: _selectedIndex,
              children: [
                for (final dest in widget.destinations) dest.builder(context),
              ],
            ),
            if (_expanded)
              _MoreSheet(
                  items: widget.moreItems,
                  onClose: _closeMenu,
                  onSelect: _openMoreItem),
          ]),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.canvas,
            border: Border(top: BorderSide(color: palette.border, width: 1.5)),
          ),
          child: Theme(
            data: Theme.of(context).copyWith(
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
              hoverColor: Colors.transparent,
              splashFactory: NoSplash.splashFactory,
            ),
            child: NavigationBarTheme(
              data: NavigationBarThemeData(
                height: 60,
                backgroundColor: palette.canvas,
                surfaceTintColor: Colors.transparent,
                indicatorColor: Colors.transparent,
                overlayColor: WidgetStateProperty.all(Colors.transparent),
                labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
              ),
              child: NavigationBar(
                selectedIndex: _expanded ? moreIndex : _selectedIndex,
                backgroundColor: palette.canvas,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                onDestinationSelected: (index) {
                  AppHaptics.tap();
                  if (index == moreIndex) {
                    setState(() => _expanded = !_expanded);
                  } else {
                    _selectTab(index);
                  }
                },
                destinations: [
                  for (var i = 0; i < tabs.length; i++)
                    NavigationDestination(
                      tooltip: tabs[i].label,
                      icon: _NavIconBox(
                        key: Key('nav_tab_${tabs[i].id}'),
                        badgeKey: Key('nav_badge_${tabs[i].id}'),
                        icon: tabs[i].icon,
                        svgAsset: tabs[i].svgAsset,
                        color: _unselectedColor(i, palette),
                        selected: false,
                        showBadge: tabs[i].showBadge,
                      ),
                      selectedIcon: _NavIconBox(
                        key: Key('nav_tab_${tabs[i].id}'),
                        badgeKey: Key('nav_badge_${tabs[i].id}'),
                        icon: tabs[i].activeIcon,
                        svgAsset: tabs[i].activeSvgAsset ?? tabs[i].svgAsset,
                        color: AppColors.info,
                        selected: true,
                        showBadge: tabs[i].showBadge,
                      ),
                      label: tabs[i].label,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _unselectedColor(int index, AppPalette palette) {
    return switch (index) {
      0 => AppColors.streak,
      1 => AppColors.info,
      2 => AppColors.secondary,
      _ => palette.muted,
    };
  }
}

class _NavIconBox extends StatelessWidget {
  const _NavIconBox({
    super.key,
    this.badgeKey,
    required this.icon,
    required this.color,
    required this.selected,
    this.svgAsset,
    this.showBadge = false,
  });

  final Key? badgeKey;
  final IconData icon;
  final String? svgAsset;
  final Color color;
  final bool selected;
  final bool showBadge;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = palette.brightness == Brightness.dark;
    const activeAccent = AppColors.info;

    final glyph = svgAsset != null
        ? Opacity(
            opacity: selected ? 1.0 : 0.92,
            child: AppSvgIcon(svgAsset!, size: 28),
          )
        : PhosphorIcon(
            icon,
            size: 24,
            duotoneSecondaryOpacity: 0.28,
            color: selected ? activeAccent : color.withValues(alpha: 0.85),
          );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 48,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected
            ? activeAccent.withValues(alpha: isDark ? 0.20 : 0.13)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: selected ? Border.all(color: activeAccent, width: 2) : null,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          glyph,
          if (showBadge)
            Positioned(
              right: -3,
              bottom: -2,
              child: Container(
                key: badgeKey,
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: AppColors.error,
                  shape: BoxShape.circle,
                  border: Border.all(color: palette.canvas, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MoreSheet extends StatelessWidget {
  const _MoreSheet(
      {required this.items, required this.onClose, required this.onSelect});
  final List<AppDestination> items;
  final VoidCallback onClose;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final rows = Material(
        color: p.canvas,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final (index, item) in items.indexed) ...[
              if (index > 0) Divider(height: 2, thickness: 2, color: p.border),
              InkWell(
                  onTap: () => onSelect(index),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 72),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                    child: Row(children: [
                      if (item.svgAsset != null)
                        AppSvgIcon(item.svgAsset!, size: 28)
                      else
                        Icon(item.icon,
                            size: 29,
                            color: item.icon == Icons.notifications_rounded
                                ? AppColors.iziOrange
                                : AppColors.premium),
                      const SizedBox(width: 20),
                      Expanded(
                          child: Text(item.label,
                              style: Theme.of(context).textTheme.titleLarge)),
                    ]),
                  )),
            ],
          ]),
        ));
    return ClipRect(
        child: Stack(fit: StackFit.expand, children: [
      ModalBarrier(
          color: Colors.black45,
          onDismiss: onClose,
          semanticsLabel:
              MaterialLocalizations.of(context).modalBarrierDismissLabel),
      Align(
          alignment: Alignment.bottomCenter,
          child: SafeArea(
            bottom: false,
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 210),
              curve: Curves.easeOutCubic,
              tween: Tween(begin: 1, end: 0),
              builder: (_, value, child) => FractionalTranslation(
                  translation: Offset(0, value), child: child),
              child: Dismissible(
                  key: const Key('more_sheet'),
                  direction: DismissDirection.down,
                  dismissThresholds: const {DismissDirection.down: .25},
                  resizeDuration: null,
                  onDismissed: (_) => onClose(),
                  child: rows),
            ),
          )),
    ]));
  }
}

/// A route pushed above the tab navigator no longer inherits its scope.
Widget withAppShell(AppShellScope? shell, Widget child) => shell == null
    ? child
    : AppShellScope(
        selectedIndex: shell.selectedIndex,
        selectedId: shell.selectedId,
        selectTab: shell.selectTab,
        child: child,
      );

void returnToSubjects(BuildContext context) {
  final shell = AppShellScope.maybeOf(context);
  Navigator.of(context).popUntil((route) => route.isFirst);
  shell?.selectTab(0);
}
