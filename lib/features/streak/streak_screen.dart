import 'package:hazirol_mobile/core/baku_clock.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/features/profile/profile_invite.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_refresh_scroll_view.dart';
import 'package:hazirol_mobile/core/design_system/widgets/streak_chest.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/shop/shop_screen.dart';
import 'package:hazirol_mobile/features/streak/streak_art.dart';
import 'package:hazirol_mobile/features/streak/streak_calendar.dart';
import 'package:hazirol_mobile/features/streak/streak_friends_tab.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_share.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

/// Opens the full-screen Duolingo-style Streak screen as a modal slide-up route.
Future<void> showStreakScreen(BuildContext context, {int initialTab = 0}) {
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
        initialTab: initialTab,
        onStartPractice: shell == null
            ? null
            : () {
                navigator.popUntil((route) => route.isFirst);
                shell.selectTab(0);
              },
        onOpenLeaderboard: shell == null
            ? null
            : () {
                navigator.popUntil((route) => route.isFirst);
                shell.selectTab(2);
              },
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
    this.onStartPractice,
    this.onOpenLeaderboard,
    this.now,
    this.initialTab = 0,
  });

  final VoidCallback? onStartPractice;
  final VoidCallback? onOpenLeaderboard;
  final DateTime Function()? now;
  final int initialTab;

  @override
  State<StreakScreen> createState() => _StreakScreenState();
}

class _StreakScreenState extends State<StreakScreen> {
  late int _tabIndex = widget.initialTab.clamp(0, 1);
  int _incomingFriendRequests = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadIncomingCount());
  }

  Future<void> _loadIncomingCount() async {
    final deps = AppScope.maybeOf(context);
    final social = deps?.socialRepository;
    if (social == null || deps?.authRepository.isAuthenticated != true) return;
    try {
      final list = await social.getFriendStreaks();
      if (!mounted) return;
      final count = list
          .where((s) =>
              s.isIncomingRequest && !social.hidesPosts(s.partner.userId))
          .length;
      if (count != _incomingFriendRequests) {
        setState(() => _incomingFriendRequests = count);
      }
    } catch (_) {}
  }

  DateTime get _now => (widget.now ?? BakuClock.now)();

  Future<void> _shareStreak(int streak) async {
    AppHaptics.light();
    final user = AppScope.maybeOf(context)?.authRepository.currentUser;
    final link = user != null ? inviteLink(user) : 'https://hazirol.az';
    final message = streak > 0
        ? 'HazırOl-da $streak günlük seriya toplamışam! Sən də qoşul: $link'
        : 'İzi ilə hər gün imtahana hazırlaş və seriyanı başlat: $link';
    await showIziShare(context,
        heading: 'Seriyanı paylaş',
        title: streak > 0 ? '$streak günlük seriya!' : 'Seriyanı başlat!',
        art: DuoFlameHero(active: streak > 0, days: streak),
        message: message);
  }

  Future<void> _shareInvite() async {
    AppHaptics.light();
    final user = AppScope.maybeOf(context)?.authRepository.currentUser;
    final link = user != null ? inviteLink(user) : 'https://hazirol.az';
    await showIziShare(context,
        heading: 'Dəvəti paylaş',
        title: 'Birlikdə məşq edək və seriyamızı qoruyaq!',
        art: inviteShareCode(link),
        message: 'HazırOl-da birlikdə məşq edək və seriyamızı qoruyaq! $link');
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
      suppressProjectedMilestone: wallet.canRepair && wallet.streak == 0,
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
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Seriya', style: text.headlineMedium),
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
                  incomingFriendRequests: _incomingFriendRequests,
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
                            onStartPractice: widget.onStartPractice == null
                                ? null
                                : () {
                                    Navigator.of(context).pop();
                                    widget.onStartPractice!();
                                  },
                            onShopTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                settings: const RouteSettings(name: '/shop'),
                                builder: (_) => const ShopScreen(),
                              ),
                            ),
                            supportsShop: deps.rewards is ShopRewardRepository,
                          )
                        : StreakFriendsTab(
                            key: const ValueKey('streak_tab_friends'),
                            social: deps.socialRepository,
                            isAuthenticated:
                                deps.authRepository.isAuthenticated,
                            onInvite: _shareInvite,
                            onIncomingCountChanged: (count) {
                              if (mounted && count != _incomingFriendRequests) {
                                setState(() => _incomingFriendRequests = count);
                              }
                            },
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
    this.incomingFriendRequests = 0,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final int incomingFriendRequests;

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
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                tabs[i],
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: text.labelLarge?.copyWith(
                                  fontSize: AppFontSize.sm,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.7,
                                  color: selectedIndex == i
                                      ? AppColors.info
                                      : p.muted,
                                ),
                              ),
                            ),
                            if (i == 1 && incomingFriendRequests > 0) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: AppColors.iziOrange,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '$incomingFriendRequests',
                                  style: text.labelSmall?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: AppFontSize.xs,
                                  ),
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
    required this.onStartPractice,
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
  final VoidCallback? onStartPractice;
  final VoidCallback onShopTap;
  final bool supportsShop;

  void _showElitaSheet(BuildContext context, int best) {
    AppHaptics.light();
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final perks = <({int days, String title, String subtitle, IconData icon})>[
      (
        days: 2,
        title: 'Göz qırpan İzi ikonu',
        subtitle: '2 günlük seriya ilə ana ekrandakı tətbiq ikonu canlanır.',
        icon: PhosphorIconsFill.sparkle,
      ),
      (
        days: 7,
        title: 'HazırOl Elita & Ulduzlu ikon',
        subtitle: '7 günlük seriya ilə Elita üzvlüyü və ulduzlu ikon açılır.',
        icon: PhosphorIconsFill.star,
      ),
      (
        days: 30,
        title: 'Eynəkli İzi & xüsusi alov',
        subtitle: '30 gündə VIP ikon və yeni alov aurası aktivləşir.',
        icon: PhosphorIconsFill.sunglasses,
      ),
      (
        days: 100,
        title: 'Nadir alov & Elita nişanları',
        subtitle: '100 və 365 gündə eksklüziv alov rəngləri və tac açılır.',
        icon: PhosphorIconsFill.crown,
      ),
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  DuoPadlockBadge(unlocked: best >= 7, size: 48),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'HazırOl Elita',
                          style: text.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: p.ink,
                          ),
                        ),
                        Text(
                          'Ən uzun seriyan: $best gün',
                          style: text.bodyMedium?.copyWith(
                            color: p.muted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              for (final perk in perks) ...[
                Builder(builder: (_) {
                  final unlocked = best >= perk.days;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: unlocked
                                ? AppColors.primary.withValues(alpha: 0.18)
                                : p.surfaceElevated,
                            shape: BoxShape.circle,
                          ),
                          child: PhosphorIcon(
                            perk.icon,
                            size: 20,
                            color: unlocked ? AppColors.primary : p.muted,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${perk.days} gün · ${perk.title}',
                                style: text.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: unlocked ? p.ink : p.muted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                perk.subtitle,
                                style: text.bodySmall?.copyWith(
                                  color: p.muted,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          unlocked
                              ? Icons.check_circle_rounded
                              : Icons.lock_rounded,
                          size: 20,
                          color: unlocked ? AppColors.success : p.borderStrong,
                        ),
                      ],
                    ),
                  );
                }),
              ],
              const SizedBox(height: 6),
              TactileButton(
                label: 'Bağla',
                variant: TactileButtonVariant.neutral,
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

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
    final heroColor = isDark ? AppColors.streak : const Color(0xFFC96400);
    final eliteUnlocked = best >= 7;

    final milestoneReached = isStreakMilestoneReached(streak);
    final goalProgress = streakGoalProgress(streak, range);
    final remainingDays = math.max(0, range.target - streak);
    final goalSubtitle = milestoneReached
        ? '$streak günlük hədəf tamamlandı! · Növbəti: ${range.target} gün'
        : '$streak / ${range.target} gün · $remainingDays gün qalıb';

    final bannerMessage = wallet.canRepair
        ? 'Bir gün buraxdın, amma ${wallet.repairedStreak} günlük seriyanı hələ bərpa edə bilərsən!'
        : streak == 0
            ? 'İlk testini tamamla və gündəlik seriyanı bu gündən başlat.'
            : studiedToday
                ? (streak >= best && streak >= 3
                    ? 'Əla temp! Bu gün məşqini tamamladın və rekordunu yenilədin.'
                    : 'Bu gün məşqini tamamladın və seriyanı qoruyub saxladın!')
                : 'Seriyanı davam etdirmək üçün bu gün də bir test tamamla.';

    final bannerIcon = wallet.canRepair
        ? Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.info.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: const PhosphorIcon(
              PhosphorIconsBold.arrowCounterClockwise,
              size: 21,
              color: AppColors.info,
            ),
          )
        : streak == 0
            ? const DuoUsersIcon(size: 38)
            : studiedToday && streak >= best && streak >= 3
                ? Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: const PhosphorIcon(
                      PhosphorIconsFill.trophy,
                      size: 21,
                      color: AppColors.primary,
                    ),
                  )
                : studiedToday
                    ? Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: const PhosphorIcon(
                          PhosphorIconsFill.checkCircle,
                          size: 22,
                          color: AppColors.success,
                        ),
                      )
                    : Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.streak.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: const PhosphorIcon(
                          PhosphorIconsFill.clockCountdown,
                          size: 22,
                          color: AppColors.streak,
                        ),
                      );

    final sectionStyle = text.headlineSmall?.copyWith(
      fontSize: AppFontSize.lg,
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
                            fontSize: AppFontSize.display,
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
                            fontSize: AppFontSize.xl,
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
                    days: streak,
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
                        bannerIcon,
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            bannerMessage,
                            style: text.bodyLarge?.copyWith(
                              fontSize: AppFontSize.md,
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
              if (wallet.canRepair) ...[
                const SizedBox(height: 12),
                TactileButton(
                  key: const Key('streak_repair_cta'),
                  label: '${wallet.repairedStreak} günlük seriyanı bərpa et',
                  variant: TactileButtonVariant.primary,
                  onPressed: onRepairTap,
                ),
              ] else if (!studiedToday && onStartPractice != null) ...[
                const SizedBox(height: 12),
                TactileButton(
                  key: const Key('streak_start_practice_cta'),
                  label: streak == 0
                      ? 'İlk testini başlat'
                      : 'Bugünkü testi başlat',
                  variant: TactileButtonVariant.success,
                  onPressed: onStartPractice,
                ),
              ],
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
                      goalSubtitle,
                      textAlign: TextAlign.center,
                      style: text.bodyMedium?.copyWith(
                        fontSize: AppFontSize.sm,
                        fontWeight: FontWeight.w600,
                        color: milestoneReached ? AppColors.streak : p.muted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // HazırOl Elita card
              Text('HazırOl Elita', style: sectionStyle),
              const SizedBox(height: 12),
              Material(
                color: p.canvas,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  key: const Key('streak_elita_card'),
                  onTap: () => _showElitaSheet(context, best),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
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
                                ? 'Təbriklər! HazırOl Elitadasan. Ən uzun seriyan: $best gün. Yeni hədəflərlə davam et.'
                                : '7 günlük seriya toplayaraq HazırOl Elitaya qoşul və eksklüziv nişanlara sahib ol.',
                            style: text.bodyLarge?.copyWith(
                              fontSize: AppFontSize.md,
                              fontWeight: FontWeight.w500,
                              height: 1.4,
                              color: eliteUnlocked ? p.ink : p.muted,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        PhosphorIcon(
                          PhosphorIconsBold.caretRight,
                          size: 18,
                          color: eliteUnlocked ? AppColors.primary : p.muted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              if (supportsShop) ...[
                const SizedBox(height: 18),
                _StreakFreezeCard(
                  freezeCount: wallet.freezeCount,
                  onShopTap: onShopTap,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StreakFreezeCard extends StatelessWidget {
  const _StreakFreezeCard({
    required this.freezeCount,
    required this.onShopTap,
  });

  static const int _standardSlots = 2;

  final int freezeCount;
  final VoidCallback onShopTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final extra = math.max(0, freezeCount - _standardSlots);

    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        key: const Key('streak_freeze_card'),
        onTap: onShopTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: freezeCount > 0
                  ? const Color(0xFF2FA8E8).withValues(alpha: 0.55)
                  : p.border,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < _standardSlots; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Opacity(
                      opacity: i < freezeCount ? 1.0 : 0.25,
                      child: const StreakFreezeDropIcon(size: 28),
                    ),
                  ],
                  if (extra > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2FA8E8).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '+$extra',
                        style: const TextStyle(
                          fontSize: AppFontSize.xs,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF6DD4FF),
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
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
                    const SizedBox(height: 2),
                    Text(
                      freezeCount > 0
                          ? '$freezeCount ədəd aktivdir · buraxılan günü avtomatik qoruyur'
                          : 'Mağazadan əldə edib seriyanı avtomatik qoru',
                      style: text.bodyMedium?.copyWith(
                        color: p.muted,
                        fontSize: AppFontSize.sm,
                        height: 1.28,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              PhosphorIcon(
                PhosphorIconsBold.caretRight,
                size: 18,
                color: p.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
