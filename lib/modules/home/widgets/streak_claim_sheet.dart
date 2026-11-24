import 'dart:math';
import 'dart:ui';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/widgets/app_bottom_sheet.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_loading_indicator.dart';
import 'package:hazirol_mobile/core/widgets/milli_ornament.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

/// iOS-style modal sheet (same motion as Parametrlər).
///
/// [autoCelebrateXp] opens straight into today's claim animation. The
/// check-in has already been recorded.
Future<void> showStreakClaimSheet(
  BuildContext context, {
  int? autoCelebrateXp,
}) {
  return showAppSheet<void>(
    context: context,
    builder: (_) => StreakClaimSheet(autoCelebrateXp: autoCelebrateXp),
  );
}

class StreakClaimSheet extends StatefulWidget {
  const StreakClaimSheet({super.key, this.autoCelebrateXp});

  final int? autoCelebrateXp;

  static const rewardGreen = Color(0xFF1FAE45);
  static const _milestones = [3, 7, 16, 30];

  @override
  State<StreakClaimSheet> createState() => _StreakClaimSheetState();
}

class _StreakClaimSheetState extends State<StreakClaimSheet>
    with TickerProviderStateMixin {
  static const _topRadius = 28.0;

  late final AnimationController _pulse;
  late final AnimationController _giftShake;
  late final AnimationController _celebrate;
  late final ConfettiController _confetti;

  bool _claiming = false;
  bool _celebrating = false;
  int _earnedXp = 0;
  int _celebratedDays = 0;
  bool _hitMilestone = false;

  ProfileController get _controller => Get.find<ProfileController>();

  @override
  void initState() {
    super.initState();
    final earnedNow = widget.autoCelebrateXp;
    _celebrating = earnedNow != null;
    if (_celebrating) {
      _earnedXp = earnedNow! > 0 ? earnedNow : UserProgressService.streakRewardXp;
      _celebratedDays = Get.isRegistered<ProfileController>()
          ? Get.find<ProfileController>().streakDays
          : 1;
      if (_celebratedDays <= 0) _celebratedDays = 1;
      _hitMilestone = StreakClaimSheet._milestones.contains(_celebratedDays);
    }

    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _giftShake = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (!_celebrating) {
      _pulse.repeat(reverse: true);
      _giftShake.repeat(reverse: true);
    }

    _celebrate = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _confetti = ConfettiController(duration: const Duration(seconds: 2));

    if (_celebrating) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _celebrate.forward(from: 0);
        _confetti.play();
        HapticHelper.success();
        if (_hitMilestone) {
          Future<void>.delayed(const Duration(milliseconds: 180), () {
            HapticHelper.heavy();
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    _giftShake.dispose();
    _celebrate.dispose();
    _confetti.dispose();
    super.dispose();
  }

  Future<void> _onClaim() async {
    if (_claiming || _celebrating) return;
    setState(() => _claiming = true);
    HapticHelper.medium();

    final earned = await _controller.claimStreakFromSheet();
    if (!mounted) return;

    if (earned <= 0) {
      setState(() => _claiming = false);
      return;
    }

    final days = _controller.streakDays;
    final milestone = StreakClaimSheet._milestones.contains(days);

    setState(() {
      _claiming = false;
      _celebrating = true;
      _earnedXp = earned;
      _celebratedDays = days;
      _hitMilestone = milestone;
    });

    _pulse.stop();
    _giftShake.stop();
    _celebrate.forward(from: 0);
    _confetti.play();
    HapticHelper.success();
    if (milestone) {
      Future<void>.delayed(const Duration(milliseconds: 180), () {
        HapticHelper.heavy();
      });
    }
  }

  int _previewReward(int days) {
    var bonus = UserProgressService.streakRewardXp;
    if (days == 3) {
      bonus += 15;
    } else if (days == 7) {
      bonus += 30;
    } else if (days == 16) {
      bonus += 50;
    } else if (days == 30) {
      bonus += 100;
    }
    return bonus;
  }

  ({int? next, double fraction, int remaining}) _milestoneProgress(int days) {
    for (final m in StreakClaimSheet._milestones) {
      if (days < m) {
        final index = StreakClaimSheet._milestones.indexOf(m);
        final prev = index > 0 ? StreakClaimSheet._milestones[index - 1] : 0;
        final span = m - prev;
        final done = (days - prev).clamp(0, span);
        return (
          next: m,
          fraction: span == 0 ? 0.0 : done / span,
          remaining: m - days,
        );
      }
    }
    return (next: null, fraction: 1.0, remaining: 0);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.92;
    final textTheme = Theme.of(context).textTheme;

    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(_topRadius),
          ),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: (isDark ? AppColors.darkSurface : AppColors.lightSurface)
                    .withValues(alpha: isDark ? 0.94 : 0.97),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(_topRadius),
                ),
                border: Border(
                  top: BorderSide(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.1)
                        : Colors.white.withValues(alpha: 0.85),
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.12),
                    blurRadius: 32,
                    offset: const Offset(0, -8),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.screenHorizontal,
                        10,
                        AppSpacing.screenHorizontal,
                        bottom + AppSpacing.md,
                      ),
                      child: Obx(() {
                        _controller.progressRx.value;
                        final days = _celebrating
                            ? _celebratedDays
                            : _controller.streakDaysPreview;
                        final claimed = _controller.streakRewardClaimedToday &&
                            !_celebrating;
                        final previewXp = _previewReward(days);
                        final isMilestoneDay =
                            StreakClaimSheet._milestones.contains(days);
                        final streakDots = _controller.weekStreak;
                        final milestone = _milestoneProgress(days);

                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: Container(
                                width: 36,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.22)
                                      : const Color(0xFFD1D5DB),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _celebrating
                                            ? 'home_streak_celebrate_title'.tr
                                            : 'home_streak_title'.tr,
                                        style: textTheme.titleLarge?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.4,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _celebrating
                                            ? 'home_streak_celebrate_subtitle'
                                                .tr
                                            : 'home_streak_sheet_subtitle'.tr,
                                        style: textTheme.bodySmall?.copyWith(
                                          color: AppColors.textSecondary(
                                            isDark,
                                          ),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (!_celebrating)
                                  _CloseButton(
                                    isDark: isDark,
                                    onTap: () => Get.back(),
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 420),
                              curve: Curves.easeOutCubic,
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                20,
                                16,
                                18,
                              ),
                              decoration: BoxDecoration(
                                gradient: _celebrating
                                    ? LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          AppColors.secondary
                                              .withValues(alpha: 0.28),
                                          AppColors.accentFill(
                                            AppColors.secondary,
                                            isDark,
                                          ),
                                        ],
                                      )
                                    : null,
                                color: _celebrating
                                    ? null
                                    : AppColors.accentFill(
                                        AppColors.secondary,
                                        isDark,
                                      ),
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.radiusLg,
                                ),
                                border: _celebrating
                                    ? Border.all(
                                        color: AppColors.secondary
                                            .withValues(alpha: 0.35),
                                      )
                                    : null,
                              ),
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Positioned(
                                    top: -12,
                                    right: -10,
                                    child: ButaWatermark(
                                      color: AppColors.secondary,
                                      opacity: isDark ? 0.09 : 0.06,
                                      size: 140,
                                      alignment: Alignment.topRight,
                                    ),
                                  ),
                                  Column(
                                    children: [
                                      _FlameHero(
                                    pulse: _pulse,
                                    celebrate: _celebrate,
                                    celebrating: _celebrating,
                                  ),
                                  const SizedBox(height: 14),
                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 320),
                                    child: Text(
                                      'home_streak_consecutive'.trParams({
                                        'days': '$days',
                                      }),
                                      key: ValueKey('days-$days'),
                                      textAlign: TextAlign.center,
                                      style: textTheme.headlineSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.5,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _celebrating
                                        ? 'home_streak_logged_today'.tr
                                        : claimed
                                            ? 'home_streak_logged_today'.tr
                                            : 'home_streak_claim_hint'.tr,
                                    textAlign: TextAlign.center,
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: AppColors.textSecondary(isDark),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  _WeekProgressDots(
                                    completed: streakDots
                                        .map((d) => d.completed)
                                        .toList(),
                                    todayIndex:
                                        streakDots.indexWhere((d) => d.isToday),
                                    isDark: isDark,
                                    celebrate: _celebrating,
                                  ),
                                  if (!_celebrating &&
                                      milestone.next != null) ...[
                                    const SizedBox(height: 18),
                                    _MilestoneTrack(
                                      nextDay: milestone.next!,
                                      remaining: milestone.remaining,
                                      progress: milestone.fraction,
                                      isDark: isDark,
                                    ),
                                  ],
                                  const SizedBox(height: 18),
                                  if (_celebrating)
                                    _XpBurst(
                                      xp: _earnedXp,
                                      hitMilestone: _hitMilestone,
                                      isDark: isDark,
                                    )
                                  else
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        AnimatedBuilder(
                                          animation: _giftShake,
                                          builder: (context, child) {
                                            final t =
                                                Curves.easeInOut.transform(
                                              _giftShake.value,
                                            );
                                            return Transform.rotate(
                                              angle: (t - 0.5) * 0.18,
                                              child: Transform.scale(
                                                scale: 1 + (t * 0.06),
                                                child: child,
                                              ),
                                            );
                                          },
                                          child: SizedBox(
                                            width: 36,
                                            height: 36,
                                            child: Image.asset(
                                              'assets/images/gift.png',
                                              fit: BoxFit.contain,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          claimed
                                              ? 'home_streak_reward_claimed'.tr
                                              : 'home_streak_reward_xp'
                                                  .trParams({
                                                  'xp': '$previewXp',
                                                }),
                                          style: GoogleFonts.plusJakartaSans(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 24,
                                            color: claimed
                                                ? AppColors.textSecondary(
                                                    isDark,
                                                  )
                                                : StreakClaimSheet.rewardGreen,
                                            letterSpacing: -0.4,
                                            height: 1,
                                          ),
                                        ),
                                      ],
                                    ),
                                  if (!claimed && isMilestoneDay) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      'home_streak_milestone_bonus'.tr,
                                      style: textTheme.labelSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.secondaryDark,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                            const SizedBox(height: AppSpacing.lg),
                            if (_celebrating)
                              _GlowClaimButton(
                                label: 'home_streak_continue'.tr,
                                loading: false,
                                celebrating: true,
                                onPressed: () => Get.back(),
                              )
                            else if (!claimed)
                              _GlowClaimButton(
                                label: 'home_streak_claim'.tr,
                                loading: _claiming,
                                celebrating: false,
                                pulse: _pulse,
                                onPressed: _onClaim,
                              )
                            else
                              _GlowClaimButton(
                                label: 'home_streak_reward_claimed'.tr,
                                loading: false,
                                celebrating: false,
                                outlined: true,
                                onPressed: () => Get.back(),
                              ),
                          ],
                        );
                      }),
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConfettiWidget(
                            confettiController: _confetti,
                            blastDirectionality: BlastDirectionality.explosive,
                            shouldLoop: false,
                            numberOfParticles: 34,
                            maxBlastForce: 24,
                            minBlastForce: 12,
                            emissionFrequency: 0.06,
                            gravity: 0.16,
                            colors: const [
                              AppColors.primary,
                              AppColors.secondary,
                              AppColors.sandDark,
                              AppColors.skyDark,
                              Color(0xFF1FAE45),
                              AppColors.sageDark,
                            ],
                            createParticlePath: _drawStar,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Path _drawStar(Size size) {
    final path = Path();
    final halfWidth = size.width / 2;
    final halfHeight = size.height / 2;
    const points = 5;
    const innerRadius = 2.0;
    const outerRadius = 5.0;

    for (var i = 0; i < points * 2; i++) {
      final radius = i.isEven ? outerRadius : innerRadius;
      final angle = (pi / points) * i - pi / 2;
      final x = halfWidth + cos(angle) * radius;
      final y = halfHeight + sin(angle) * radius;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    return path;
  }
}

class _FlameHero extends StatelessWidget {
  final AnimationController pulse;
  final AnimationController celebrate;
  final bool celebrating;

  const _FlameHero({
    required this.pulse,
    required this.celebrate,
    required this.celebrating,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([pulse, celebrate]),
      builder: (context, child) {
        final pulseT = celebrating ? 0.0 : pulse.value;
        final pop = celebrating
            ? Curves.elasticOut.transform(celebrate.value.clamp(0.0, 1.0))
            : 1.0;
        final scale = celebrating ? (0.72 + 0.38 * pop) : (1 + pulseT * 0.07);
        final glow = celebrating ? 0.55 : 0.28 + pulseT * 0.22;

        return Transform.scale(
          scale: scale,
          child: Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.streakGradient,
              boxShadow: [
                BoxShadow(
                  color: AppColors.secondary.withValues(alpha: glow),
                  blurRadius: celebrating ? 28 : 18,
                  offset: const Offset(0, 8),
                  spreadRadius: celebrating ? 2 : 0,
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Icon(
              celebrating ? AppIcons.cup : AppIcons.streak,
              size: celebrating ? 38 : 40,
              color: Colors.white,
            ),
          ),
        );
      },
    );
  }
}

class _XpBurst extends StatelessWidget {
  final int xp;
  final bool hitMilestone;
  final bool isDark;

  const _XpBurst({
    required this.xp,
    required this.hitMilestone,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: xp.toDouble()),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            return Text(
              '+${value.round()} XP',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w900,
                fontSize: 32,
                color: StreakClaimSheet.rewardGreen,
                letterSpacing: -0.8,
                height: 1,
              ),
            );
          },
        ),
        if (hitMilestone) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color:
                  AppColors.secondary.withValues(alpha: isDark ? 0.25 : 0.18),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              'home_streak_milestone_hit'.tr,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.secondaryDark,
                  ),
            ),
          ),
        ],
      ],
    );
  }
}

class _MilestoneTrack extends StatelessWidget {
  final int nextDay;
  final int remaining;
  final double progress;
  final bool isDark;

  const _MilestoneTrack({
    required this.nextDay,
    required this.remaining,
    required this.progress,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final safeProgress = progress.isNaN ? 0.0 : progress.clamp(0.0, 1.0);

    return Column(
      children: [
        Row(
          children: [
            Icon(
              AppIcons.flag,
              size: 16,
              color: AppColors.secondaryDark.withValues(alpha: 0.9),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'home_streak_next_milestone'.trParams({
                  'days': '$nextDay',
                  'left': '$remaining',
                }),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary(isDark),
                    ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: safeProgress,
            minHeight: 7,
            backgroundColor: isDark
                ? Colors.white.withValues(alpha: 0.1)
                : Colors.black.withValues(alpha: 0.06),
            color: AppColors.secondary,
          ),
        ),
      ],
    );
  }
}

class _GlowClaimButton extends StatelessWidget {
  final String label;
  final bool loading;
  final bool celebrating;
  final bool outlined;
  final AnimationController? pulse;
  final VoidCallback onPressed;

  const _GlowClaimButton({
    required this.label,
    required this.loading,
    required this.celebrating,
    required this.onPressed,
    this.outlined = false,
    this.pulse,
  });

  @override
  Widget build(BuildContext context) {
    final child = loading
        ? const AppLoadingIndicator(size: 22, color: Colors.white)
        : Text(
            label,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: outlined ? AppColors.primary : Colors.white,
                  letterSpacing: -0.2,
                ),
          );

    if (outlined) {
      return SizedBox(
        height: 52,
        child: OutlinedButton(
          onPressed: loading ? null : onPressed,
          child: child,
        ),
      );
    }

    Widget button = SizedBox(
      height: 54,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          gradient: LinearGradient(
            colors: celebrating
                ? const [Color(0xFF1FAE45), Color(0xFF16A34A)]
                : const [Color(0xFFFF8A3D), Color(0xFFFF5C2B)],
          ),
          boxShadow: [
            BoxShadow(
              color:
                  (celebrating ? const Color(0xFF1FAE45) : AppColors.secondary)
                      .withValues(alpha: 0.38),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            onTap: loading ? null : onPressed,
            child: Center(child: child),
          ),
        ),
      ),
    );

    if (pulse != null && !loading && !celebrating) {
      button = AnimatedBuilder(
        animation: pulse!,
        builder: (context, child) {
          final t = pulse!.value;
          return Transform.scale(
            scale: 1 + t * 0.018,
            child: child,
          );
        },
        child: button,
      );
    }

    return button;
  }
}

class _CloseButton extends StatelessWidget {
  final bool isDark;
  final VoidCallback onTap;

  const _CloseButton({
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isDark ? AppColors.darkInput : AppColors.lightInput,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(
            AppIcons.close,
            size: 18,
            color: AppColors.textSecondary(isDark),
          ),
        ),
      ),
    );
  }
}

class _WeekProgressDots extends StatelessWidget {
  final List<bool> completed;
  final int todayIndex;
  final bool isDark;
  final bool celebrate;

  const _WeekProgressDots({
    required this.completed,
    required this.todayIndex,
    required this.isDark,
    this.celebrate = false,
  });

  @override
  Widget build(BuildContext context) {
    final mute =
        isDark ? Colors.white.withValues(alpha: 0.18) : AppColors.lightBorder;

    return Row(
      children: [
        for (var i = 0; i < completed.length; i++) ...[
          if (i > 0)
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 420),
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  color: completed[i - 1] && completed[i]
                      ? StreakClaimSheet.rewardGreen.withValues(alpha: 0.55)
                      : mute,
                ),
              ),
            ),
          _Dot(
            done: completed[i],
            isToday: i == todayIndex || (celebrate && i == todayIndex),
            mute: mute,
            celebrate: celebrate && completed[i],
            delayMs: i * 60,
          ),
        ],
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  final bool done;
  final bool isToday;
  final Color mute;
  final bool celebrate;
  final int delayMs;

  const _Dot({
    required this.done,
    required this.isToday,
    required this.mute,
    this.celebrate = false,
    this.delayMs = 0,
  });

  @override
  Widget build(BuildContext context) {
    final size = isToday ? 11.0 : 8.0;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.7, end: 1),
      duration: Duration(milliseconds: celebrate ? 420 + delayMs : 1),
      curve: Curves.elasticOut,
      builder: (context, scale, child) {
        return Transform.scale(scale: celebrate ? scale : 1, child: child);
      },
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done ? StreakClaimSheet.rewardGreen : Colors.transparent,
          border: Border.all(
            color: done
                ? StreakClaimSheet.rewardGreen
                : isToday
                    ? AppColors.primary
                    : mute,
            width: isToday && !done ? 1.6 : 1.2,
          ),
          boxShadow: done && celebrate
              ? [
                  BoxShadow(
                    color: StreakClaimSheet.rewardGreen.withValues(alpha: 0.45),
                    blurRadius: 8,
                  ),
                ]
              : null,
        ),
      ),
    );
  }
}
