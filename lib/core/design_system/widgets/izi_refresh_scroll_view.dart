import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';

class IziRefreshScrollView extends StatefulWidget {
  const IziRefreshScrollView({
    super.key,
    required this.onRefresh,
    required this.slivers,
    this.controller,
  });

  IziRefreshScrollView.single({
    super.key,
    required this.onRefresh,
    required EdgeInsetsGeometry padding,
    required Widget child,
    this.controller,
  }) : slivers = [
          SliverToBoxAdapter(child: Padding(padding: padding, child: child))
        ];

  final Future<void> Function() onRefresh;
  final List<Widget> slivers;
  final ScrollController? controller;

  @override
  State<IziRefreshScrollView> createState() => _IziRefreshScrollViewState();
}

class _IziRefreshScrollViewState extends State<IziRefreshScrollView> {
  ScrollController? _ownedScroll;
  ScrollController get _scroll => widget.controller ?? (_ownedScroll ??= ScrollController());
  RefreshIndicatorStatus? _status;

  @override
  void dispose() {
    _ownedScroll?.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    AppHaptics.refresh();
    await Future.wait([
      widget.onRefresh(),
      Future<void>.delayed(const Duration(milliseconds: 650)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final loading = _status == RefreshIndicatorStatus.snap ||
        _status == RefreshIndicatorStatus.refresh;
    final reduce = MediaQuery.disableAnimationsOf(context);
    // CupertinoSliverRefreshControl emits an unconditional system impact.
    // Let AppHaptics own feedback so the user's preference is respected.
    return RefreshIndicator.noSpinner(
      onRefresh: _refresh,
      onStatusChange: (status) {
        if (mounted) setState(() => _status = status);
      },
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: loading ? 68.0 : 0.0),
        duration: reduce ? Duration.zero : const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        child: CustomScrollView(
          controller: _scroll,
          physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics()),
          slivers: widget.slivers,
        ),
        builder: (context, height, child) => AnimatedBuilder(
          animation: _scroll,
          child: child,
          builder: (context, list) {
            final pulled = _scroll.hasClients
                ? (-_scroll.offset).clamp(0.0, double.infinity)
                : 0.0;
            final gap = pulled > height ? pulled : height;
            return ClipRect(
                child: Stack(fit: StackFit.expand, children: [
              Transform.translate(offset: Offset(0, gap - pulled), child: list),
              if (gap > 0)
                Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: gap,
                    child: IgnorePointer(
                        child: Center(
                            child: Semantics(
                      label: loading ? 'Yenilənir' : 'Yeniləmək üçün aşağı çək',
                      liveRegion: loading,
                      child: RewardAnimation(
                        RewardMotion.refresh,
                        size: 60,
                        controller: loading || reduce
                            ? null
                            : AlwaysStoppedAnimation(
                                (pulled / 84).clamp(0.0, 1.0)),
                      ),
                    )))),
            ]));
          },
        ),
      ),
    );
  }
}
