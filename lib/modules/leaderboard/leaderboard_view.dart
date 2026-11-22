import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_empty_state.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_skeletonizer.dart';
import 'package:hazirol_mobile/core/widgets/floating_bottom_nav.dart';
import 'package:hazirol_mobile/data/models/leaderboard_models.dart';
import 'package:hazirol_mobile/modules/leaderboard/leaderboard_controller.dart';
import 'package:hazirol_mobile/modules/leaderboard/leaderboard_period.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_list_item.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_period_tabs.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_podium.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_user_sheet.dart';

class LeaderboardView extends GetView<LeaderboardController> {
  const LeaderboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            MediaQuery.paddingOf(context).top + AppSpacing.lg,
            AppSpacing.screenHorizontal,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'leaderboard'.tr,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Obx(
                () => Text(
                  controller.subtitleKey.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: secondaryText,
                      ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Obx(
                () => LeaderboardPeriodTabs(
                  selected: controller.selectedPeriod.value,
                  onChanged: controller.setPeriod,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Expanded(
          child: Obx(
            () => _LeaderboardPeriodPage(
              key: ValueKey(controller.selectedPeriod.value),
              period: controller.selectedPeriod.value,
            ),
          ),
        ),
      ],
    );
  }
}

class _LeaderboardPeriodPage extends StatefulWidget {
  final LeaderboardRange period;

  const _LeaderboardPeriodPage({super.key, required this.period});

  @override
  State<_LeaderboardPeriodPage> createState() => _LeaderboardPeriodPageState();
}

class _LeaderboardPeriodPageState extends State<_LeaderboardPeriodPage> {
  static const _placeholders = <LeaderboardEntry>[
    LeaderboardEntry(rank: 1, name: 'Aynur', points: 1280, rankLabel: 'Qızıl'),
    LeaderboardEntry(rank: 2, name: 'Kamran', points: 980, rankLabel: 'Gümüş'),
    LeaderboardEntry(rank: 3, name: 'Lalə', points: 860, rankLabel: 'Bürünc'),
    LeaderboardEntry(rank: 4, name: 'Tural', points: 640),
    LeaderboardEntry(rank: 5, name: 'Nigar', points: 510),
    LeaderboardEntry(rank: 6, name: 'Elvin', points: 420),
  ];

  final _scrollController = ScrollController();
  final _meKey = GlobalKey();

  var _mineVisible = false;
  var _highlightMe = false;
  Timer? _highlightTimer;

  LeaderboardController get controller => Get.find<LeaderboardController>();
  LeaderboardRange get period => widget.period;

  double get _bottomPad =>
      FloatingBottomNav.clearanceHeight +
      MediaQuery.paddingOf(context).bottom +
      AppSpacing.md;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_syncMineVisibility);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncMineVisibility());
  }

  @override
  void didUpdateWidget(covariant _LeaderboardPeriodPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.period != widget.period) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _syncMineVisibility());
    }
  }

  @override
  void dispose() {
    _highlightTimer?.cancel();
    _scrollController.removeListener(_syncMineVisibility);
    _scrollController.dispose();
    super.dispose();
  }

  bool _isMineOnBoard(LeaderboardData data) =>
      data.entries.any((e) => e.isCurrentUser);

  bool _computeMineVisible() {
    final ctx = _meKey.currentContext;
    if (ctx == null) return false;
    final renderObject = ctx.findRenderObject();
    if (renderObject == null || !renderObject.attached) return false;
    final viewport = RenderAbstractViewport.maybeOf(renderObject);
    if (viewport == null || !_scrollController.hasClients) return false;

    final revealTop = viewport.getOffsetToReveal(renderObject, 0).offset;
    final revealBottom = viewport.getOffsetToReveal(renderObject, 1).offset;
    final pixels = _scrollController.position.pixels;
    final viewBottom = pixels + _scrollController.position.viewportDimension;
    return revealBottom > pixels + 8 && revealTop < viewBottom - 8;
  }

  void _syncMineVisibility() {
    if (!mounted) return;
    final visible = _computeMineVisible();
    if (visible == _mineVisible) return;
    setState(() => _mineVisible = visible);
  }

  Future<void> _scrollToMe(LeaderboardEntry me) async {
    final ctx = _meKey.currentContext;
    if (ctx == null) {
      openLeaderboardProfile(me);
      return;
    }

    setState(() => _highlightMe = true);
    await Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      alignment: 0.28,
    );
    if (!mounted) return;
    _syncMineVisibility();
    _highlightTimer?.cancel();
    _highlightTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() => _highlightMe = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => AppRefreshIndicator(
        onRefresh: () => controller.refreshPeriod(period),
        child: _body(),
      ),
    );
  }

  Widget _body() {
    if (controller.showSkeletonFor(period)) {
      return _skeleton();
    }
    if (controller.showErrorFor(period)) {
      return AppEmptyState(
        icon: AppIcons.warning,
        title: 'error_generic'.tr,
        actionLabel: 'retry'.tr,
        onAction: () => controller.refreshPeriod(period),
        bottomPadding: _bottomPad,
      );
    }

    final data = controller.dataFor(period);
    if (data.entries.isEmpty) {
      return AppEmptyState(
        icon: AppIcons.ranking,
        title: 'empty_leaderboard_title'.tr,
        message: 'empty_leaderboard_desc'.tr,
        bottomPadding: _bottomPad,
      );
    }
    return _buildList(data);
  }

  Widget _skeleton() {
    return AppSkeletonizer(
      enabled: true,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          0,
          AppSpacing.screenHorizontal,
          _bottomPad,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LeaderboardPodium(
              topThree: _placeholders.take(3).toList(),
              initialFor: controller.initialFor,
            ),
            const SizedBox(height: AppSpacing.lg),
            _Board(
              entries: _placeholders.skip(3).toList(),
              initialFor: controller.initialFor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(LeaderboardData data) {
    final podium = controller.topThreeFor(period);
    final rest = controller.restFor(period);
    final me = data.currentUser;
    final onBoard = _isMineOnBoard(data);
    final showMineBar = me.rank > 0 && (!onBoard || !_mineVisible);

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              0,
              AppSpacing.screenHorizontal,
              showMineBar ? AppSpacing.md : _bottomPad,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (podium.isNotEmpty) ...[
                  LeaderboardPodium(
                    topThree: podium,
                    initialFor: controller.initialFor,
                    currentUserKey: _meKey,
                    highlightCurrentUser: _highlightMe,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                _Board(
                  entries: rest,
                  initialFor: controller.initialFor,
                  currentUserKey: podium.any((e) => e.isCurrentUser)
                      ? null
                      : _meKey,
                  highlightCurrentUser: _highlightMe,
                ),
              ],
            ),
          ),
        ),
        if (showMineBar)
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              0,
              AppSpacing.screenHorizontal,
              FloatingBottomNav.clearanceHeight +
                  MediaQuery.paddingOf(context).bottom +
                  AppSpacing.xs,
            ),
            child: LeaderboardMineBar(
              entry: me,
              entries: data.entries,
              initial: controller.initialFor(me.label),
              onTap: onBoard ? () => _scrollToMe(me) : null,
            ),
          ),
      ],
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({
    required this.entries,
    required this.initialFor,
    this.currentUserKey,
    this.highlightCurrentUser = false,
  });

  final List<LeaderboardEntry> entries;
  final String Function(String name) initialFor;
  final Key? currentUserKey;
  final bool highlightCurrentUser;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        for (var i = 0; i < entries.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          Builder(
            builder: (context) {
              final entry = entries[i];
              final item = LeaderboardListItem(
                entry: entry,
                initial: initialFor(entry.label),
                highlighted: entry.isCurrentUser && highlightCurrentUser,
              );
              if (entry.isCurrentUser && currentUserKey != null) {
                return KeyedSubtree(key: currentUserKey, child: item);
              }
              return item;
            },
          ),
        ],
      ],
    );
  }
}
