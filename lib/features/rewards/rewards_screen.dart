import 'package:hazirol_mobile/features/shop/diamond_sheet.dart';
import 'package:hazirol_mobile/core/design_system/widgets/diamond_count.dart';
import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/features/rewards/xp_boost_badge.dart';
import 'dart:math' as math;
import 'package:hazirol_mobile/features/rewards/highlights.dart';
import 'package:hazirol_mobile/features/rewards/highlight_player.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:flutter/services.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_refresh_scroll_view.dart';
import 'package:hazirol_mobile/core/design_system/widgets/streak_chest.dart';
import 'package:hazirol_mobile/core/design_system/widgets/weekly_streak_strip.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/data/api/api_progress_repository.dart';
import 'package:hazirol_mobile/features/streak/streak_screen.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

class RewardsScreen extends StatefulWidget {
  const RewardsScreen({super.key});

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen>
    with WidgetsBindingObserver {
  late Timer _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleMinute();
  }

  void _scheduleMinute() {
    final now = BakuClock.now();
    _timer = Timer(Duration(seconds: 60 - now.second), () {
      if (!mounted) return;
      setState(() {});
      _scheduleMinute();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _timer.cancel();
      _scheduleMinute();
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer.cancel();
    super.dispose();
  }

  String get _countdown {
    final now = BakuClock.now();
    final minutes = (DateTime.utc(now.year, now.month, now.day + 1)
                .difference(now)
                .inMilliseconds /
            60000)
        .ceil();
    return minutes < 60
        ? '$minutes dəq'
        : minutes % 60 == 0
            ? '${minutes ~/ 60} saat'
            : '${minutes ~/ 60} saat ${minutes % 60} dəq';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final deps = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    final section = text.labelLarge?.copyWith(
        fontSize: AppFontSize.sm,
        letterSpacing: .8,
        fontWeight: FontWeight.w500,
        color: palette.muted);
    final accent = palette.brightness == Brightness.dark
        ? AppColors.primary
        : const Color(0xFF9C4900);
    return Scaffold(
      body: ListenableBuilder(
        listenable: Listenable.merge([
          deps.rewards,
          deps.progressRepository.changes,
          deps.authRepository.changes,
        ]),
        builder: (context, _) {
          final wallet = deps.rewards.state;
          final goal = wallet
              .goalFor(
                  deps.authRepository.currentUser?.dailyGoalQuestions ?? 10)
              .clamp(1, 200);
          final solved = deps.progressRepository.getDailySolvedCount();
          final claimed = wallet.dailyClaimed;
          void openChest() => showStreakChest(context);
          final hasGoalChest = deps.rewards is GoalRewardRepository;
          final ready = solved >= goal;
          final collected = wallet.goalClaimed;
          final complete = claimed && (hasGoalChest ? collected : ready);
          final milestone = switch (wallet.streak) {
            7 => Highlight.week,
            30 => Highlight.month,
            100 => Highlight.hundred,
            365 => Highlight.year,
            _ => null
          };
          return Column(children: [
            _Header(wallet: wallet, streak: wallet.streak, complete: complete),
            Expanded(
                child: IziRefreshScrollView(
              onRefresh: () async {
                final progress = deps.progressRepository;
                await Future.wait([
                  deps.rewards.refreshDiamonds(),
                  if (progress is ApiProgressRepository)
                    progress.refreshDailySolved(),
                ]);
              },
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
                  sliver: SliverList.list(children: [
                    Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        runSpacing: 6,
                        children: [
                          Text('Gündəlik tapşırıqlar', style: section),
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.timelapse_rounded,
                                size: 17, color: palette.muted),
                            const SizedBox(width: 5),
                            Text(_countdown,
                                style: text.labelLarge
                                    ?.copyWith(color: palette.muted))
                          ])
                        ]),
                    const SizedBox(height: 16),
                    _Quest(
                      title: hasGoalChest && collected
                          ? 'Hədəf sandığı açıldı'
                          : '$goal suala cavab ver',
                      value: solved.clamp(0, goal),
                      target: goal,
                      collected: collected,
                      color: const Color(0xFF49D7C6),
                      icon: AppSvgIcon(
                          hasGoalChest
                              ? AppIconAssets.iziGoalChest
                              : AppIconAssets.iziGoal,
                          size: 62),
                      available: hasGoalChest && ready && !collected,
                      onTap: hasGoalChest && (ready || collected)
                          ? () => showStreakChest(context, goal: true)
                          : () => AppShellScope.maybeOf(context)?.selectTab(0),
                    ),
                    const SizedBox(height: 12),
                    _Quest(
                      title: claimed
                          ? 'Gündəlik sandıq açıldı'
                          : 'Gündəlik sandığı aç',
                      value: claimed ? 1 : 0,
                      target: 1,
                      available: !claimed,
                      collected: claimed,
                      color: AppColors.primary,
                      icon: const AppSvgIcon(AppIconAssets.iziDailyChest,
                          size: 62),
                      onTap: openChest,
                    ),
                    Divider(height: 42, thickness: 1.5, color: palette.border),
                    InkWell(
                      onTap: () => showStreakScreen(context),
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(children: [
                          Expanded(
                              child: Text('HƏFTƏLİK SERİYA', style: section)),
                          const AppSvgIcon(AppIconAssets.streakFlame, size: 22),
                          const SizedBox(width: 4),
                          Text('${wallet.streak} gün',
                              style: text.titleMedium?.copyWith(color: accent)),
                          const SizedBox(width: 4),
                          Icon(Icons.chevron_right_rounded,
                              size: 20, color: palette.muted),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                        'Hər gün bir test bitirərək seriyanı davam etdir.'),
                    const SizedBox(height: 12),
                    WeeklyStreakStrip(
                        activeDays: wallet.streak,
                        dates: wallet.practiceDays,
                        repairs: {...wallet.repairs, ...wallet.frozenDays}),
                    AutoHighlight(
                      [
                        if (complete)
                          const HighlightItem(Highlight.tasks, sample: false),
                        if (wallet.frozenDays.contains(wallet.day))
                          const HighlightItem(Highlight.freeze, sample: false),
                        if (wallet.repairs.contains(wallet.day))
                          const HighlightItem(Highlight.restore, sample: false),
                        if (hasGoalChest && ready && !collected)
                          const HighlightItem(Highlight.ready, sample: false),
                        if (wallet.xpBoostRemaining(BakuClock.now()) >
                                Duration.zero &&
                            wallet.xpBoostRemaining(BakuClock.now()) <=
                                const Duration(seconds: 60))
                          const HighlightItem(Highlight.warning, sample: false),
                        if (wallet.xpBoostUntil != null &&
                            !wallet.isXpBoostActive(BakuClock.now()) &&
                            BakuClock.now()
                                    .difference(wallet.xpBoostUntil!) <
                                const Duration(hours: 2))
                          const HighlightItem(Highlight.expired, sample: false),
                        if (milestone != null &&
                            wallet.practiceDays.contains(wallet.day))
                          HighlightItem(milestone, sample: false),
                      ],
                      enabled: (AppShellScope.maybeOf(context)?.selectedIndex ??
                              1) ==
                          1,
                      store: deps.profileStore,
                      scopeKey:
                          '${deps.authRepository.currentUser?.accountKey ?? "guest"}:${wallet.day}',
                    ),
                    if (wallet.canRepair)
                      TextButton(
                          onPressed: () =>
                              showStreakChest(context, repair: true),
                          child: const Text('Seriyanı bərpa et')),
                    Divider(height: 42, thickness: 1.5, color: palette.border),
                    Text('SABAH', style: section),
                    const SizedBox(height: 12),
                    _Quest(
                      title: 'Yeni gündəlik sandıq',
                      value: 0,
                      target: 1,
                      color: palette.border,
                      icon: const ColorFiltered(
                        colorFilter: ColorFilter.matrix([
                          .15,
                          .35,
                          0,
                          0,
                          0,
                          .16,
                          .40,
                          0,
                          0,
                          8,
                          .17,
                          .44,
                          0,
                          0,
                          12,
                          0,
                          0,
                          0,
                          1,
                          0,
                        ]),
                        child:
                            AppSvgIcon(AppIconAssets.iziDailyChest, size: 58),
                      ),
                    ),
                  ]),
                ),
              ],
            )),
          ]);
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(
      {required this.wallet, required this.streak, required this.complete});
  final RewardState wallet;
  final int streak;
  final bool complete;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
                colors: [AppColors.secondaryDark, AppColors.secondary]),
          ),
          child: SafeArea(
              bottom: false,
              child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 10, 16),
                  child: Row(children: [
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text('Tapşırıqlar',
                              style: text.headlineMedium
                                  ?.copyWith(color: Colors.white)),
                          const SizedBox(height: 4),
                          Text(
                              complete
                                  ? 'Bu gün hər iki tapşırığı tamamladın!'
                                  : 'Hədəfinə çat, sandığını aç!',
                              style: text.bodyMedium?.copyWith(
                                  color: Colors.white, height: 1.25)),
                          const SizedBox(height: 10),
                          Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(mainAxisSize: MainAxisSize.min, children: [
                                  const AppSvgIcon(AppIconAssets.streakFlame,
                                      size: 22),
                                  const SizedBox(width: 4),
                                  Text('$streak gün',
                                      style: text.labelLarge
                                          ?.copyWith(color: Colors.white)),
                                ]),
                                FittedBox(child: XpBoostBadge(wallet)),
                                InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => showDiamondSheet(context),
                                  child: DiamondCount(
                                    wallet.balance,
                                    wallet: AppScope.of(context).rewards,
                                    iconSize: 20,
                                    suffix: ' almaz',
                                    style: text.labelLarge
                                        ?.copyWith(color: Colors.white),
                                  ),
                                ),
                              ]),
                        ])),
                    if (MediaQuery.textScalerOf(context).scale(16) < 21)
                      AppSvgIcon(AppIconAssets.streakFlame,
                          size: (MediaQuery.sizeOf(context).width * .35)
                              .clamp(96.0, 152.0)),
                  ])))),
    );
  }
}

class _Quest extends StatelessWidget {
  const _Quest(
      {required this.title,
      required this.value,
      required this.target,
      required this.color,
      required this.icon,
      this.available = false,
      this.collected = false,
      this.onTap});
  final String title;
  final int value, target;
  final Color color;
  final Widget icon;
  final bool available, collected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = Theme.of(context).textTheme;
    final locked = onTap == null;
    final done = collected || value >= target;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    style: text.titleMedium?.copyWith(
                        fontSize: AppFontSize.lg,
                        fontWeight: FontWeight.w500,
                        color: locked ? palette.muted : palette.ink)),
                const SizedBox(height: 10),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: collected ? 1 : value / target),
                  curve: Curves.easeOutCubic,
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 640),
                  builder: (_, fraction, __) => ChunkyProgressBar(
                    value: fraction,
                    animate: false,
                    height: 21,
                    color: color,
                    trackColor: palette.brightness == Brightness.dark
                        ? palette.border
                        : palette.surfaceElevated,
                    label: locked
                        ? null
                        : collected
                            ? 'Mükafat alındı'
                            : available
                                ? 'Sandığı aç'
                                : '${(fraction * target).round()} / $target',
                    labelStyle: text.labelLarge
                        ?.copyWith(fontSize: AppFontSize.sm, fontWeight: FontWeight.w500),
                  ),
                ),
              ])),
          const SizedBox(width: 14),
          SizedBox(
              width: 62,
              height: 62,
              child: Stack(alignment: Alignment.center, children: [
                if (!locked &&
                    !collected &&
                    !MediaQuery.disableAnimationsOf(context))
                  TweenAnimationBuilder<double>(
                    key: ValueKey((value, target, available)),
                    tween: Tween(begin: 0, end: 1),
                    duration: Duration(milliseconds: available ? 2600 : 940),
                    builder: (_, t, child) {
                      final phase = available
                          ? (t * 3) % 1
                          : ((t - .54) / .46).clamp(0.0, 1.0);
                      final jump = math.sin(math.pi * phase);
                      final squash = math.sin(2 * math.pi * phase);
                      final strength = available ? 1 - .55 * t : .48;
                      return DecoratedBox(
                          decoration: BoxDecoration(
                              gradient: RadialGradient(colors: [
                            const Color(0xffffcf43)
                                .withValues(alpha: jump * strength * .72),
                            const Color(0x00ffcf43)
                          ])),
                          child: Transform.translate(
                              offset: Offset(0, -7 * jump * strength),
                              child: Transform.scale(
                                  alignment: Alignment.bottomCenter,
                                  scaleX: 1 + .068 * squash * strength,
                                  scaleY: 1 - .08 * squash * strength,
                                  child: child)));
                    },
                    child: icon,
                  )
                else
                  icon,
                if (available || done || locked)
                  Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                          radius: 12,
                          backgroundColor: palette.canvas,
                          child: Icon(
                              available
                                  ? Icons.touch_app_rounded
                                  : locked
                                      ? Icons.lock_rounded
                                      : Icons.check_circle_rounded,
                              size: 21,
                              color: locked
                                  ? palette.muted
                                  : AppColors.secondary))),
              ])),
        ]),
      ),
    );
  }
}
