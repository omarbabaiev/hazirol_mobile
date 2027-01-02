import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/network_image_view.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/data/api/api_extras_repository.dart';
import 'package:hazirol_mobile/data/api/api_reward_repository.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/energy/energy_art.dart';
import 'package:hazirol_mobile/features/energy/energy_screen.dart';
import 'package:hazirol_mobile/features/profile/profile_invite.dart';
import 'package:hazirol_mobile/features/profile/profile_screen.dart';
import 'package:hazirol_mobile/features/profile/weekly_report.dart';
import 'package:hazirol_mobile/features/shop/diamond_sheet.dart';
import 'package:hazirol_mobile/features/shop/shop_screen.dart';
import 'package:hazirol_mobile/features/streak/streak_art.dart';
import 'package:hazirol_mobile/features/streak/streak_screen.dart';
import 'package:url_launcher/url_launcher.dart';

/// Outcome returned when a backend-driven sheet closes.
enum BackendSheetOutcome { primary, dismiss }

/// Opens an İzi-style modal bottom sheet driven by [sheet].
Future<BackendSheetOutcome?> showBackendSheet(
  BuildContext context, {
  required BackendSheet sheet,
  Future<void> Function(BackendSheetOutcome outcome)? onOutcome,
}) {
  final shell = AppShellScope.maybeOf(context);
  final navigator = Navigator.of(context);
  final palette = context.palette;
  final reduce = MediaQuery.disableAnimationsOf(context);

  Sfx.uiPopupOpen.play();
  return showModalBottomSheet<BackendSheetOutcome>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: palette.canvas,
    barrierColor: Colors.black.withValues(alpha: 0.78),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    sheetAnimationStyle: reduce
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: Duration(milliseconds: 360),
            reverseDuration: Duration(milliseconds: 220),
          ),
    clipBehavior: Clip.antiAlias,
    builder: (_) => BackendSheetView(
      sheet: sheet,
      hostContext: context,
      hostShell: shell,
      hostNavigator: navigator,
      onOutcome: onOutcome,
    ),
  );
}

String _azUpper(String value) =>
    value.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();

class _SheetAccentColors {
  const _SheetAccentColors({
    required this.fill,
    required this.shadow,
    required this.foreground,
    required this.ink,
  });

  final Color fill;
  final Color shadow;
  final Color foreground;
  final Color ink;

  static _SheetAccentColors of(BackendSheetAccent accent, AppPalette p) {
    return switch (accent) {
      BackendSheetAccent.info => const _SheetAccentColors(
          fill: AppColors.info,
          shadow: Color(0xFF0888C8),
          foreground: AppColors.darkBackground,
          ink: AppColors.info,
        ),
      BackendSheetAccent.primary => _SheetAccentColors(
          fill: p.primary,
          shadow: p.primaryShadow,
          foreground: AppColors.onAccent(p.primary),
          ink: p.primary,
        ),
      BackendSheetAccent.warning => _SheetAccentColors(
          fill: p.warning,
          shadow: p.warningShadow,
          foreground: const Color(0xFF210F15),
          ink: p.warning,
        ),
      BackendSheetAccent.success => _SheetAccentColors(
          fill: p.success,
          shadow: p.successShadow,
          foreground: const Color(0xFF123400),
          ink: p.success,
        ),
      BackendSheetAccent.error => _SheetAccentColors(
          fill: p.error,
          shadow: p.errorShadow,
          foreground: const Color(0xFF210F15),
          ink: p.error,
        ),
      BackendSheetAccent.premium => _SheetAccentColors(
          fill: AppColors.premium,
          shadow: const Color(0xFF9B51E0),
          foreground: AppColors.onAccent(AppColors.premium),
          ink: AppColors.premium,
        ),
    };
  }
}

class BackendSheetView extends StatefulWidget {
  const BackendSheetView({
    super.key,
    required this.sheet,
    this.hostContext,
    this.hostShell,
    this.hostNavigator,
    this.onOutcome,
  });

  final BackendSheet sheet;
  final BuildContext? hostContext;
  final AppShellScope? hostShell;
  final NavigatorState? hostNavigator;
  final Future<void> Function(BackendSheetOutcome outcome)? onOutcome;

  @override
  State<BackendSheetView> createState() => _BackendSheetViewState();
}

class _BackendSheetViewState extends State<BackendSheetView> {
  bool _busy = false;
  bool _completed = false;
  String? _error;

  BackendSheet get sheet => widget.sheet;

  Future<void> _finish(BackendSheetOutcome outcome) async {
    if (_completed) return;
    _completed = true;
    final callback = widget.onOutcome;
    if (callback != null) {
      unawaited(callback(outcome));
    }
    if (mounted) {
      Navigator.of(context).pop(outcome);
    }
  }

  ShopItem? _parseShopItem(String? code) => switch (code?.toUpperCase()) {
        'STREAK_FREEZE' => ShopItem.streakFreeze,
        'XP_BOOST' => ShopItem.xpBoost,
        'HINT' => ShopItem.hint,
        _ => null,
      };

  Future<void> _handlePrimary() async {
    if (_busy || _completed) return;
    final action = sheet.primaryAction;
    final deps = AppScope.of(context);
    final rewards = deps.rewards;
    final account = deps.authRepository.currentUser?.accountKey;

    switch (action.type) {
      case BackendSheetActionType.dismiss:
        await _finish(BackendSheetOutcome.primary);
        return;

      case BackendSheetActionType.openDiamondSheet:
        await _finish(BackendSheetOutcome.primary);
        final targetContext = widget.hostContext;
        if (targetContext != null && targetContext.mounted) {
          unawaited(showDiamondSheet(targetContext));
        }
        return;

      case BackendSheetActionType.openScreen:
        final target = action.target;
        await _finish(BackendSheetOutcome.primary);
        if (target != null && target.isNotEmpty) {
          _openScreen(target);
        }
        return;

      case BackendSheetActionType.externalUrl:
        final uri = Uri.tryParse(action.target ?? '');
        if (uri == null ||
            uri.scheme.toLowerCase() != 'https' ||
            uri.host.isEmpty ||
            uri.userInfo.isNotEmpty) {
          setState(() => _error = 'Link açıla bilmədi.');
          return;
        }
        await _finish(BackendSheetOutcome.primary);
        try {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } catch (_) {
          // Ignore launch failure after sheet dismissal.
        }
        return;

      case BackendSheetActionType.purchaseShopItem:
        final item = _parseShopItem(action.target);
        if (item == null || rewards is! ShopRewardRepository) {
          setState(() => _error = 'Bu məhsul hazırda əlçatan deyil.');
          return;
        }
        final price = action.priceDiamonds ?? rewards.itemCost(item);
        final liveBalance = rewards is ApiRewardRepository &&
                !rewards.hasLoadedRemote
            ? sheet.balance
            : rewards.state.balance;
        if (liveBalance < price) {
          await showDiamondSheet(context, cost: price);
          if (!mounted ||
              deps.authRepository.currentUser?.accountKey != account) {
            return;
          }
          setState(() => _error = null);
          return;
        }
        setState(() {
          _busy = true;
          _error = null;
        });
        try {
          final bought = await rewards.purchase(item);
          if (!mounted ||
              deps.authRepository.currentUser?.accountKey != account) {
            return;
          }
          if (!bought) {
            AppHaptics.error();
            setState(() {
              _busy = false;
              _error = rewards.state.balance < price
                  ? 'Almaz balansın kifayət etmir.'
                  : 'Qiymət və ya balans dəyişdi. Yenidən cəhd et.';
            });
            return;
          }
          AppHaptics.success();
          Sfx.xpGain.play();
          final noticeContext = widget.hostContext;
          final message = switch (item) {
            ShopItem.streakFreeze =>
              'Seriya qoruması alındı! Ehtiyatda: ${rewards.state.freezeCount}',
            ShopItem.xpBoost => '2× XP gücləndirici aktivləşdi!',
            ShopItem.hint => 'İpucu alındı! Ehtiyatda: ${rewards.state.hintCount}',
          };
          _busy = false;
          await _finish(BackendSheetOutcome.primary);
          if (noticeContext != null && noticeContext.mounted) {
            showIziNotice(noticeContext, message, success: true);
          }
        } catch (_) {
          if (!mounted) return;
          AppHaptics.error();
          setState(() {
            _busy = false;
            _error = 'Alış alınmadı. İnternet bağlantısını yoxla.';
          });
        }
    }
  }

  void _openScreen(String target) {
    final hostContext = widget.hostContext;
    final navigator = widget.hostNavigator;
    final shell = widget.hostShell;
    if (hostContext == null || !hostContext.mounted) return;
    switch (target) {
      case 'store':
        navigator?.push(MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/shop'),
          builder: (_) => const ShopScreen(),
        ));
      case 'streak':
        showStreakScreen(hostContext);
      case 'energy':
      case 'subscription':
        showEnergyScreen(hostContext);
      case 'diamonds':
        showDiamondSheet(hostContext);
      case 'promo':
        showDiamondSheet(hostContext, startFree: true);
      case 'leaderboard':
        shell?.selectTab(2);
      case 'subjects':
      case 'mock-exam':
      case 'mistakes':
        shell?.selectTab(0);
      case 'stats':
        navigator?.push(MaterialPageRoute<void>(
          builder: (_) => const WeeklyReport(),
        ));
      case 'referral':
        final user = AppScope.maybeOf(hostContext)?.authRepository.currentUser;
        if (user != null) showInvite(hostContext, user);
      case 'achievements':
      case 'saved':
      case 'profile':
        navigator?.push(MaterialPageRoute<void>(
          builder: (_) => const ProfileScreen(),
        ));
    }
  }

  TextSpan _buildTitleSpan(String title, String? highlight, Color accentColor) {
    if (highlight == null || highlight.isEmpty) {
      return TextSpan(text: title);
    }
    var idx = title.indexOf(highlight);
    if (idx < 0) {
      idx = title.toLowerCase().indexOf(highlight.toLowerCase());
    }
    if (idx < 0) {
      return TextSpan(text: title);
    }
    final before = title.substring(0, idx);
    final match = title.substring(idx, idx + highlight.length);
    final after = title.substring(idx + highlight.length);
    return TextSpan(children: [
      if (before.isNotEmpty) TextSpan(text: before),
      TextSpan(text: match, style: TextStyle(color: accentColor)),
      if (after.isNotEmpty) TextSpan(text: after),
    ]);
  }

  Widget _buildHero(BuildContext context, RewardState wallet, Color accentInk) {
    final deps = AppScope.of(context);
    switch (sheet.template) {
      case BackendSheetTemplate.streakFreeze:
        final used = sheet.freezeUsedCount ?? 0;
        final remaining = sheet.freezeRemainingCount ?? wallet.freezeCount;
        return StreakFreezeSlotsArt(
          usedCount: used,
          remainingCount: remaining,
        );
      case BackendSheetTemplate.streakFlame:
        final days = sheet.streakDays ?? wallet.streak;
        return DuoFlameHero(active: days > 0, days: days, size: 120);
      case BackendSheetTemplate.diamond:
        return Container(
          width: 132,
          height: 132,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: accentInk.withValues(alpha: 0.10),
          ),
          alignment: Alignment.center,
          child: const AppSvgIcon(AppIconAssets.diamond, size: 92),
        );
      case BackendSheetTemplate.energy:
        final e = deps.energy.state;
        return EnergyBadgeBattery(
          style: EnergyBadgeStyle.superGradient,
          label: '${e.current}/${e.max}',
          width: 128,
          height: 82,
        );
      case BackendSheetTemplate.gift:
        return const AppSvgIcon(AppIconAssets.iziGoalChest, size: 118);
      case BackendSheetTemplate.mascot:
        final asset = sheet.accent == BackendSheetAccent.success
            ? 'assets/images/izi_map_star.png'
            : 'assets/images/izi_map_wave.png';
        return Image.asset(
          asset,
          height: 142,
          fit: BoxFit.contain,
          excludeFromSemantics: true,
        );
      case BackendSheetTemplate.image:
        final url = sheet.imageUrl;
        if (url == null || url.isEmpty) {
          return Image.asset(
            'assets/images/izi_map_wave.png',
            height: 138,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          );
        }
        return NetworkImageView(
          url: url,
          maxHeight: 168,
          borderRadius: AppRadius.lg,
          enableZoom: false,
          semanticLabel: sheet.title,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final rewards = deps.rewards;
    final p = context.palette;
    final accent = _SheetAccentColors.of(sheet.accent, p);
    final text = Theme.of(context).textTheme;

    return PopScope(
      canPop: !_busy,
      child: ListenableBuilder(
        listenable: rewards,
        builder: (context, _) {
          final wallet = rewards.state;
          final liveBalance = rewards is ApiRewardRepository
              ? (rewards.hasLoadedRemote ? wallet.balance : sheet.balance)
              : wallet.balance;
          final action = sheet.primaryAction;
          final isPurchase =
              action.type == BackendSheetActionType.purchaseShopItem;
          final price = isPurchase ? action.priceDiamonds : null;
          final secondary = sheet.secondaryLabel;

          return DecoratedBox(
            decoration: BoxDecoration(
              color: p.canvas,
              border: Border(
                top: BorderSide(color: p.border.withValues(alpha: 0.6), width: 1),
              ),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Drag handle pill
                    SizedBox(
                      width: 40,
                      height: 5,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        child: _busy
                            ? LinearProgressIndicator(
                                semanticsLabel: 'Yüklənir',
                                color: accent.fill,
                                backgroundColor: p.borderStrong,
                              )
                            : ColoredBox(color: p.borderStrong),
                      ),
                    ),

                    if (sheet.showBalance) ...[
                      const SizedBox(height: 14),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Semantics(
                          button: true,
                          label: 'Almaz balansı: $liveBalance',
                          child: InkWell(
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            onTap: _busy
                                ? null
                                : () => showDiamondSheet(context),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 4),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const AppSvgIcon(
                                    AppIconAssets.diamond,
                                    size: 23,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '$liveBalance',
                                    style: text.titleMedium?.copyWith(
                                      color: accent.ink,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ] else
                      const SizedBox(height: 22),

                    // Headline with highlighted keyword
                    Padding(
                      padding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
                      child: Text.rich(
                        _buildTitleSpan(
                          sheet.title,
                          sheet.highlightText,
                          accent.ink,
                        ),
                        textAlign: TextAlign.center,
                        style: text.headlineSmall?.copyWith(
                          color: p.ink,
                          fontSize: AppFontSize.xl + 2,
                          fontWeight: FontWeight.w700,
                          height: 1.28,
                        ),
                      ),
                    ),

                    if (sheet.body != null && sheet.body!.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          sheet.body!,
                          textAlign: TextAlign.center,
                          style: text.bodyMedium?.copyWith(
                            color: p.muted,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 26),

                    // Center İzi hero illustration
                    _buildHero(context, wallet, accent.ink),

                    const SizedBox(height: 30),

                    if (_error != null) ...[
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: text.bodyMedium?.copyWith(color: p.error),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Primary 3D tactile CTA
                    TactileButton(
                      key: const Key('backend_sheet_primary_button'),
                      label: _azUpper(action.label),
                      height: 50,
                      fontSize: AppFontSize.md,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                      backgroundColor: accent.fill,
                      shadowColor: accent.shadow,
                      foregroundColor: accent.foreground,
                      trailing: price != null
                          ? _PriceBadge(price: price, color: accent.foreground)
                          : null,
                      onPressed: _busy ? null : _handlePrimary,
                    ),

                    if (secondary != null && secondary.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      TactileButton(
                        key: const Key('backend_sheet_secondary_button'),
                        label: _azUpper(secondary),
                        variant: TactileButtonVariant.ghost,
                        height: 44,
                        fontSize: AppFontSize.sm + 1,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                        foregroundColor: accent.ink,
                        onPressed: _busy
                            ? null
                            : () => _finish(BackendSheetOutcome.dismiss),
                      ),
                    ] else
                      const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PriceBadge extends StatelessWidget {
  const _PriceBadge({required this.price, required this.color});

  final int price;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppSvgIcon(
          AppIconAssets.diamond,
          size: 18,
          color: color,
          blendMode: BlendMode.srcIn,
        ),
        const SizedBox(width: 5),
        Text(
          '$price',
          style: TextStyle(
            color: color,
            fontSize: AppFontSize.md,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

/// Renders İzi-style streak freeze slots: dashed flame-drop silhouettes for used
/// or empty slots and glowing ice-blue drop icons for remaining active freezes.
class StreakFreezeSlotsArt extends StatelessWidget {
  const StreakFreezeSlotsArt({
    super.key,
    required this.usedCount,
    required this.remainingCount,
  });

  final int usedCount;
  final int remainingCount;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final safeUsed = usedCount.clamp(0, 99);
    final safeRemaining = remainingCount.clamp(0, 99);

    // Build up to 4 visible slots, defaulting to 2 empty slots for refill promos.
    final int emptySlots;
    final int filledSlots;
    if (safeUsed == 0 && safeRemaining == 0) {
      emptySlots = 2;
      filledSlots = 0;
    } else if (safeUsed + safeRemaining <= 4) {
      emptySlots = safeUsed;
      filledSlots = safeRemaining;
    } else {
      emptySlots = math.min(safeUsed, 3);
      filledSlots = math.min(safeRemaining, 4 - emptySlots);
    }

    final totalShown = emptySlots + filledSlots;
    final overflow = (safeUsed + safeRemaining) - totalShown;
    final slotSize = switch (totalShown) {
      1 => 128.0,
      2 => 112.0,
      3 => 86.0,
      _ => 68.0,
    };
    final gap = totalShown >= 3 ? 12.0 : 18.0;

    return ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (var i = 0; i < totalShown; i++) ...[
              if (i > 0) SizedBox(width: gap),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: reduce ? 1.0 : 0.72, end: 1.0),
                duration: reduce
                    ? Duration.zero
                    : Duration(milliseconds: 360 + i * 90),
                curve: Curves.easeOutBack,
                builder: (_, scale, child) => Transform.scale(
                  scale: scale,
                  child: child,
                ),
                child: i < emptySlots
                    ? _EmptyFreezeSlot(size: slotSize)
                    : _FilledFreezeSlot(size: slotSize),
              ),
            ],
            if (overflow > 0) ...[
              const SizedBox(width: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: AppColors.info.withValues(alpha: 0.45),
                    width: 1.5,
                  ),
                ),
                child: Text(
                  '+$overflow',
                  style: const TextStyle(
                    color: AppColors.info,
                    fontWeight: FontWeight.w700,
                    fontSize: AppFontSize.sm,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FilledFreezeSlot extends StatelessWidget {
  const _FilledFreezeSlot({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 1.16,
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.info.withValues(alpha: 0.28),
                blurRadius: size * 0.28,
                spreadRadius: size * 0.04,
              ),
            ],
          ),
          child: StreakFreezeDropIcon(
            size: size * 0.88,
            child: AppSvgIcon(AppIconAssets.streakFlame, size: size * 0.48),
          ),
        ),
      ),
    );
  }
}

class _EmptyFreezeSlot extends StatelessWidget {
  const _EmptyFreezeSlot({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 1.16,
      child: CustomPaint(
        painter: _DashedFreezeSlotPainter(),
      ),
    );
  }
}

class _DashedFreezeSlotPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bodyPath = _buildFlamePath(w, h, scale: 0.78, offsetY: -h * 0.01);
    final outerPath = _buildFlamePath(w, h, scale: 0.96, offsetY: -h * 0.01);

    // Subtle bottom shadow shelf matching tactile İzi depth.
    final shadowPath = _buildFlamePath(w, h, scale: 0.78, offsetY: h * 0.06);
    canvas.drawPath(shadowPath, Paint()..color = const Color(0xFF1F303A));

    // Matte empty body fill.
    canvas.drawPath(bodyPath, Paint()..color = const Color(0xFF283A45));

    // Inner droplet cutout highlight.
    final drop = Path()
      ..moveTo(w * 0.50, h * 0.41)
      ..cubicTo(w * 0.61, h * 0.53, w * 0.66, h * 0.62, w * 0.66, h * 0.69)
      ..cubicTo(w * 0.66, h * 0.79, w * 0.58, h * 0.84, w * 0.50, h * 0.84)
      ..cubicTo(w * 0.42, h * 0.84, w * 0.34, h * 0.79, w * 0.34, h * 0.69)
      ..cubicTo(w * 0.34, h * 0.62, w * 0.39, h * 0.53, w * 0.50, h * 0.41)
      ..close();
    canvas.drawPath(drop, Paint()..color = const Color(0xFF4F6673));

    // Rounded dashed outline around the flame silhouette.
    final dashPaint = Paint()
      ..color = const Color(0xFF4C6472)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.6, w * 0.032)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    _drawDashedPath(
      canvas,
      outerPath,
      dashPaint,
      dashLength: math.max(7.0, w * 0.095),
      gapLength: math.max(6.0, w * 0.072),
    );
  }

  Path _buildFlamePath(
    double w,
    double h, {
    required double scale,
    required double offsetY,
  }) {
    final cx = w * 0.50;
    final cy = h * 0.52;
    Offset pt(double nx, double ny) => Offset(
          cx + (nx - 0.50) * w * scale,
          cy + (ny - 0.52) * h * scale + offsetY,
        );

    final p0 = pt(0.50, 0.08);
    final c1 = pt(0.70, 0.20);
    final c2 = pt(0.90, 0.36);
    final p1 = pt(0.90, 0.62);
    final c3 = pt(0.90, 0.85);
    final c4 = pt(0.73, 0.96);
    final p2 = pt(0.50, 0.96);
    final c5 = pt(0.27, 0.96);
    final c6 = pt(0.10, 0.85);
    final p3 = pt(0.10, 0.62);
    final c7 = pt(0.10, 0.45);
    final c8 = pt(0.18, 0.32);
    final p4 = pt(0.26, 0.24);
    final c9 = pt(0.27, 0.32);
    final c10 = pt(0.32, 0.36);
    final p5 = pt(0.36, 0.31);
    final c11 = pt(0.41, 0.25);
    final c12 = pt(0.42, 0.14);

    return Path()
      ..moveTo(p0.dx, p0.dy)
      ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p1.dx, p1.dy)
      ..cubicTo(c3.dx, c3.dy, c4.dx, c4.dy, p2.dx, p2.dy)
      ..cubicTo(c5.dx, c5.dy, c6.dx, c6.dy, p3.dx, p3.dy)
      ..cubicTo(c7.dx, c7.dy, c8.dx, c8.dy, p4.dx, p4.dy)
      ..cubicTo(c9.dx, c9.dy, c10.dx, c10.dy, p5.dx, p5.dy)
      ..cubicTo(c11.dx, c11.dy, c12.dx, c12.dy, p0.dx, p0.dy)
      ..close();
  }

  void _drawDashedPath(
    Canvas canvas,
    Path source,
    Paint paint, {
    required double dashLength,
    required double gapLength,
  }) {
    for (final metric in source.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = math.min(distance + dashLength, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
