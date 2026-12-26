import 'package:hazirol_mobile/core/baku_clock.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/features/profile/profile_invite.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_refresh_scroll_view.dart';
import 'package:hazirol_mobile/core/design_system/widgets/streak_chest.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/shop/shop_screen.dart';
import 'package:hazirol_mobile/features/streak/streak_art.dart';
import 'package:hazirol_mobile/features/streak/streak_calendar.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:share_plus/share_plus.dart';

/// Opens the full-screen Duolingo-style Streak screen as a modal slide-up route.
Future<void> showStreakScreen(BuildContext context) {
  final shell = AppShellScope.maybeOf(context);
  final navigator = Navigator.of(context);
  Sfx.uiPopupOpen.play();
  return navigator.push<void>(
    PageRouteBuilder<void>(
      settings: const RouteSettings(name: '/streak'),
      fullscreenDialog: true,
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 280),
      reverseTransitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      pageBuilder: (_, __, ___) => StreakScreen(
        onOpenLeaderboard: shell == null ? null : () => shell.selectTab(2),
      ),
      transitionsBuilder: (_, animation, __, child) {
        final curve = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(curve),
          child: child,
        );
      },
    ),
  );
}

/// Full-screen Duolingo-inspired Streak screen tailored for İzi.
class StreakScreen extends StatefulWidget {
  const StreakScreen({
    super.key,
    this.onOpenLeaderboard,
    this.now,
  });

  final VoidCallback? onOpenLeaderboard;
  final DateTime Function()? now;

  @override
  State<StreakScreen> createState() => _StreakScreenState();
}

class _StreakScreenState extends State<StreakScreen> {
  int _tabIndex = 0;

  DateTime get _now => (widget.now ?? BakuClock.now)();

  Future<void> _shareStreak(int streak) async {
    AppHaptics.light();
    final box = context.findRenderObject() as RenderBox?;
    final origin =
        box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    final user = AppScope.maybeOf(context)?.authRepository.currentUser;
    final link = user != null ? inviteLink(user) : 'https://hazirol.az';
    final message = streak > 0
        ? 'İzi-də $streak günlük seriya toplamışam! Sən də qoşul: $link'
        : 'İzi ilə hər gün imtahana hazırlaş və seriyanı başlat: $link';
    try {
      await Share.share(message, sharePositionOrigin: origin);
    } catch (_) {
      if (mounted) {
        showIziNotice(context, 'Paylaşım açılmadı. Yenidən cəhd et.');
      }
    }
  }

  Future<void> _shareInvite() async {
    AppHaptics.light();
    final box = context.findRenderObject() as RenderBox?;
    final origin =
        box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    final user = AppScope.maybeOf(context)?.authRepository.currentUser;
    final link = user != null ? inviteLink(user) : 'https://hazirol.az';
    try {
      await Share.share(
        'İzi-də birlikdə məşq edək və seriyamızı qoruyaq! $link',
        sharePositionOrigin: origin,
      );
    } catch (_) {
      if (mounted) {
        showIziNotice(context, 'Paylaşım açılmadı. Yenidən cəhd et.');
      }
    }
  }

  StreakCalendarData _buildCalendarData(
    RewardState wallet,
    int dailySolved,
    ({int start, int target}) range,
  ) {
    final now = _now;
    final todayOrd = wallet.day > 0
        ? wallet.day
        : dateToOrdinal(now.year, now.month, now.day);

    Set<int> activeDays;
    if (wallet.practiceDays.isNotEmpty) {
      activeDays = wallet.practiceDays;
    } else if (wallet.streak > 0) {
      final studiedToday = dailySolved > 0 || wallet.dailyClaimed;
      final endOrd = studiedToday ? todayOrd : todayOrd - 1;
      activeDays = {
        for (var i = 0; i < wallet.streak; i++) endOrd - i,
      };
    } else {
      activeDays = const {};
    }

    return StreakCalendarData(
      todayOrdinal: todayOrd,
      activeDays: activeDays,
      frozenDays: wallet.frozenDays,
      repairedDays: wallet.repairs,
      currentStreak: wallet.streak,
      nextMilestone: range.target,
    );
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final p = context.palette;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([
            deps.rewards,
            deps.progressRepository.changes,
            deps.authRepository.changes,
          ]),
          builder: (context, _) {
            final wallet = deps.rewards.state;
            final dailySolved = deps.progressRepository.getDailySolvedCount();
            final range = streakMilestoneRange(wallet.streak);
            final calendarData = _buildCalendarData(wallet, dailySolved, range);

            return Column(
              children: [
                // Top modal header: X | Seriya | Share
                SizedBox(
                  height: 54,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      children: [
                        const IziCloseButton(key: Key('streak_close_button')),
                        Expanded(
                          child: Text(
                            'Seriya',
                            textAlign: TextAlign.center,
                            style: text.titleLarge?.copyWith(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              color: p.ink,
                            ),
                          ),
                        ),
                        IconButton(
                          key: const Key('streak_share_button'),
                          onPressed: () => _shareStreak(wallet.streak),
                          tooltip: 'Paylaş',
                          icon: Icon(
                            Icons.ios_share_rounded,
                            size: 23,
                            color: p.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Two-tab underline switcher: ŞƏXSİ | DOSTLARLA
                _StreakTabBar(
                  selectedIndex: _tabIndex,
                  onSelect: (index) {
                    if (_tabIndex == index) return;
                    AppHaptics.light();
                    setState(() => _tabIndex = index);
                  },
                ),

                Expanded(
                  child: AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    child: _tabIndex == 0
                        ? _PersonalTab(
                            key: const ValueKey('streak_tab_personal'),
                            wallet: wallet,
                            dailySolved: dailySolved,
                            calendarData: calendarData,
                            initialMonth: _now,
                            range: range,
                            onRefresh: deps.rewards.refreshDiamonds,
                            onRepairTap: () =>
                                showStreakChest(context, repair: true),
                            onShopTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                settings: const RouteSettings(name: '/shop'),
                                builder: (_) => const ShopScreen(),
                              ),
                            ),
                            supportsShop: deps.rewards is ShopRewardRepository,
                          )
                        : _FriendsTab(
                            key: const ValueKey('streak_tab_friends'),
                            onInvite: _shareInvite,
                            onOpenLeaderboard: widget.onOpenLeaderboard == null
                                ? null
                                : () {
                                    Navigator.of(context).pop();
                                    widget.onOpenLeaderboard!();
                                  },
                          ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StreakTabBar extends StatelessWidget {
  const _StreakTabBar({
    required this.selectedIndex,
    required this.onSelect,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final tabs = const ['ŞƏXSİ', 'DOSTLARLA'];

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: p.border, width: 1.5),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              for (var i = 0; i < tabs.length; i++)
                Expanded(
                  child: Semantics(
                    selected: selectedIndex == i,
                    button: true,
                    child: InkWell(
                      key: Key(
                        i == 0
                            ? 'streak_tab_btn_personal'
                            : 'streak_tab_btn_friends',
                      ),
                      onTap: () => onSelect(i),
                      splashColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        child: Text(
                          tabs[i],
                          textAlign: TextAlign.center,
                          style: text.labelLarge?.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                            color:
                                selectedIndex == i ? AppColors.info : p.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final half = constraints.maxWidth / 2;
              return Stack(
                children: [
                  const SizedBox(height: 3, width: double.infinity),
                  AnimatedPositioned(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    left: selectedIndex * half,
                    width: half,
                    bottom: 0,
                    child: Container(
                      height: 3,
                      decoration: const BoxDecoration(
                        color: AppColors.info,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(3),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PersonalTab extends StatelessWidget {
  const _PersonalTab({
    super.key,
    required this.wallet,
    required this.dailySolved,
    required this.calendarData,
    required this.initialMonth,
    required this.range,
    required this.onRefresh,
    required this.onRepairTap,
    required this.onShopTap,
    required this.supportsShop,
  });

  final RewardState wallet;
  final int dailySolved;
  final StreakCalendarData calendarData;
  final DateTime initialMonth;
  final ({int start, int target}) range;
  final Future<void> Function() onRefresh;
  final VoidCallback onRepairTap;
  final VoidCallback onShopTap;
  final bool supportsShop;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isDark = p.brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    final streak = wallet.streak;
    final best = math.max(wallet.longestStreak, streak);
    final studiedToday =
        calendarData.activeDays.contains(calendarData.todayOrdinal) ||
            dailySolved > 0 ||
            wallet.dailyClaimed;
    final heroColor = isDark ? AppColors.streakAccent : AppColors.streakShadow;
    final eliteUnlocked = best >= 7;

    final span = math.max(1, range.target - range.start);
    final goalProgress = streak <= 0
        ? 0.0
        : streak < 7
            ? (streak / 7).clamp(0.0, 1.0)
            : ((streak - range.start) / span).clamp(0.0, 1.0);
    final remainingDays = math.max(0, range.target - streak);

    final bannerMessage = wallet.canRepair
        ? 'Bir gün buraxdın, amma ${wallet.repairedStreak} günlük seriyanı hələ bərpa edə bilərsən!'
        : streak == 0
            ? 'İlk testini tamamla və gündəlik seriyanı bu gündən başlat.'
            : studiedToday
                ? (streak >= best && streak >= 3
                    ? 'Əla temp! Bu gün məşqini tamamladın və rekordunu yenilədin.'
                    : 'Bu gün məşqini tamamladın və seriyanı qoruyub saxladın!')
                : 'Seriyanı davam etdirmək üçün bu gün də bir test tamamla.';

    final sectionStyle = text.headlineSmall?.copyWith(
      fontSize: 21,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.3,
      color: p.ink,
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: IziRefreshScrollView.single(
          onRefresh: onRefresh,
          padding: EdgeInsets.fromLTRB(
            20,
            24,
            20,
            28 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Streak counter and İzi flame
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$streak',
                          key: const Key('streak_hero_count'),
                          style: text.displayLarge?.copyWith(
                            fontSize: 64,
                            fontWeight: FontWeight.w700,
                            height: 1.0,
                            letterSpacing: -1.5,
                            color: streak > 0 ? heroColor : p.muted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          streak > 0 ? 'günlük seriya!' : 'seriyaya başla!',
                          style: text.headlineSmall?.copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            color: streak > 0 ? heroColor : p.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  DuoFlameHero(
                    active: streak > 0,
                    size: MediaQuery.sizeOf(context).width < 345 ? 92 : 114,
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Motivation / status banner card
              Material(
                color: p.canvas,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  onTap: wallet.canRepair ? onRepairTap : null,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 18,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: wallet.canRepair
                            ? AppColors.info.withValues(alpha: 0.65)
                            : p.border,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        const DuoUsersIcon(size: 38),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            bannerMessage,
                            style: text.bodyLarge?.copyWith(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w500,
                              height: 1.38,
                              color: p.ink,
                            ),
                          ),
                        ),
                        if (wallet.canRepair) ...[
                          const SizedBox(width: 8),
                          const PhosphorIcon(
                            PhosphorIconsBold.caretRight,
                            size: 18,
                            color: AppColors.info,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Monthly calendar with stats, amber bands, freezes & milestone flag
              StreakCalendarSection(
                data: calendarData,
                initialMonth: initialMonth,
              ),
              const SizedBox(height: 28),

              // Streak Goal progress card
              Text('Seriya hədəfi', style: sectionStyle),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 20,
                ),
                decoration: BoxDecoration(
                  color: p.canvas,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: p.border, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        StreakMilestoneBadge(
                          value: range.start,
                          reached: streak >= range.start,
                          size: 36,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: StreakGoalBar(
                            progress: goalProgress,
                            height: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        StreakMilestoneBadge(
                          value: range.target,
                          reached: streak >= range.target,
                          size: 36,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '$streak / ${range.target} gün · $remainingDays gün qalıb',
                      textAlign: TextAlign.center,
                      style: text.bodyMedium?.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: p.muted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // İzi Elita card
              Text('İzi Elita', style: sectionStyle),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: p.canvas,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: eliteUnlocked
                        ? AppColors.primary.withValues(alpha: 0.65)
                        : p.border,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    DuoPadlockBadge(unlocked: eliteUnlocked, size: 64),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Text(
                        eliteUnlocked
                            ? 'Təbriklər! İzi Elitadasan. Ən uzun seriyan: $best gün. Yeni hədəflərlə davam et.'
                            : '7 günlük seriya toplayaraq İzi Elitaya qoşul və eksklüziv nişanlara sahib ol.',
                        style: text.bodyLarge?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                          color: eliteUnlocked ? p.ink : p.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (wallet.canRepair || supportsShop) ...[
                const SizedBox(height: 18),
                _StreakInventoryCard(
                  freezeCount: wallet.freezeCount,
                  canRepair: wallet.canRepair,
                  repairedStreak: wallet.repairedStreak,
                  onRepairTap: onRepairTap,
                  onShopTap: supportsShop ? onShopTap : null,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StreakInventoryCard extends StatelessWidget {
  const _StreakInventoryCard({
    required this.freezeCount,
    required this.canRepair,
    required this.repairedStreak,
    required this.onRepairTap,
    required this.onShopTap,
  });

  final int freezeCount;
  final bool canRepair;
  final int repairedStreak;
  final VoidCallback onRepairTap;
  final VoidCallback? onShopTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.border, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (onShopTap != null)
            InkWell(
              onTap: onShopTap,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    const StreakFreezeDropIcon(size: 30),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Seriya dondurması',
                            style: text.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: p.ink,
                            ),
                          ),
                          Text(
                            freezeCount > 0
                                ? '$freezeCount ədəd aktivdir'
                                : 'Mağazadan əldə edib seriyanı qoru',
                            style: text.bodyMedium?.copyWith(
                              color: p.muted,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PhosphorIcon(
                      PhosphorIconsBold.caretRight,
                      size: 18,
                      color: p.muted,
                    ),
                  ],
                ),
              ),
            ),
          if (canRepair) ...[
            if (onShopTap != null) const SizedBox(height: 12),
            TactileButton(
              label: '$repairedStreak günlük seriyanı bərpa et',
              variant: TactileButtonVariant.primary,
              onPressed: onRepairTap,
            ),
          ],
        ],
      ),
    );
  }
}

class _FriendsTab extends StatelessWidget {
  const _FriendsTab({
    super.key,
    required this.onInvite,
    this.onOpenLeaderboard,
  });

  final VoidCallback onInvite;
  final VoidCallback? onOpenLeaderboard;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24,
            36,
            24,
            32 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            children: [
              const AppSvgIcon(AppIconAssets.iziStreakFox, size: 118),
              const SizedBox(height: 22),
              Text(
                'Dostlarla seriya',
                textAlign: TextAlign.center,
                style: text.headlineSmall?.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Dostlarını dəvət et, birlikdə hər gün məşq edərək motivasiyanı yüksək saxla.',
                textAlign: TextAlign.center,
                style: text.bodyLarge?.copyWith(
                  fontSize: 15.5,
                  color: p.muted,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 28),
              TactileButton(
                label: 'Dostları dəvət et',
                icon: Icons.ios_share_rounded,
                onPressed: onInvite,
              ),
              if (onOpenLeaderboard != null) ...[
                const SizedBox(height: 12),
                TactileButton(
                  label: 'Reytinqə bax',
                  variant: TactileButtonVariant.neutral,
                  onPressed: onOpenLeaderboard,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
