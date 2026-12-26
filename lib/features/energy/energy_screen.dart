import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/diamond_count.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/energy/energy_art.dart';
import 'package:hazirol_mobile/features/energy/energy_charge.dart';
import 'package:hazirol_mobile/features/energy/energy_controller.dart';
import 'package:hazirol_mobile/features/shop/diamond_sheet.dart';
import 'package:hazirol_mobile/features/shop/shop_screen.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// Opens the full-screen Energy screen as a slide-up modal matching [showStreakScreen].
Future<void> showEnergyScreen(BuildContext context) {
  final navigator = Navigator.of(context);
  Sfx.uiPopupOpen.play();
  return navigator.push<void>(
    PageRouteBuilder<void>(
      settings: const RouteSettings(name: '/energy'),
      fullscreenDialog: true,
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 280),
      reverseTransitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      pageBuilder: (_, __, ___) => const EnergyScreen(),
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

/// Checks whether the learner has energy to begin a regular quiz.
/// When empty, shows the out-of-energy sheet and returns `true` only if refilled.
Future<bool> ensureEnergyToStart(
  BuildContext context, {
  bool isPractice = false,
}) async {
  if (isPractice) return true;
  final energy = AppScope.of(context).energy;
  energy.sync();
  if (energy.state.hasEnergy) return true;
  return showOutOfEnergySheet(context);
}

/// Shows an İzi-styled modal when energy reaches 0, offering the Energy screen.
/// Returns `true` if the learner refills energy (> 0) before dismissing.
Future<bool> showOutOfEnergySheet(BuildContext context) async {
  final deps = AppScope.of(context);
  deps.energy.sync();
  final openEnergy = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      final p = ctx.palette;
      final state = deps.energy.state;
      final remaining = state.timeUntilFull(
        DateTime.now(),
        EnergyController.rechargeInterval,
      );
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            key: const Key('out_of_energy_sheet'),
            mainAxisSize: MainAxisSize.min,
            children: [
              IziCloseHeader(
                closeButton: IziCloseButton(
                    onPressed: () => Navigator.of(ctx).pop(false)),
                child: EnergyMascot(state: state, size: 106),
              ),
              const SizedBox(height: 16),
              Text(
                'Enerjin bitdi',
                textAlign: TextAlign.center,
                style: Theme.of(ctx).textTheme.headlineSmall,
              ),
              const SizedBox(height: 10),
              Text(
                state.hasFreeClaim
                    ? 'Yeni testə davam etmək üçün gündəlik pulsuz +5 enerjini götür və ya almazla tam bərpa et.'
                    : 'Tam bərpa üçün ${formatEnergyCountdown(remaining)} qalıb. Almazla dərhal bərpa edə bilərsən.',
                textAlign: TextAlign.center,
                style: Theme.of(ctx).textTheme.bodyLarge?.copyWith(
                      color: p.muted,
                    ),
              ),
              const SizedBox(height: 22),
              TactileButton(
                key: const Key('out_of_energy_open_button'),
                label: 'Enerji ekranını aç',
                backgroundColor: EnergyColors.pink,
                shadowColor: EnergyColors.pinkDeep,
                onPressed: () => Navigator.of(ctx).pop(true),
              ),
            ],
          ),
        ),
      );
    },
  );

  if (openEnergy == true && context.mounted) {
    await showEnergyScreen(context);
  }
  return deps.energy.state.hasEnergy;
}

/// Energy balance and refill options for the current learner.
class EnergyScreen extends StatefulWidget {
  const EnergyScreen({super.key, this.now});

  final DateTime Function()? now;

  @override
  State<EnergyScreen> createState() => _EnergyScreenState();
}

class _EnergyScreenState extends State<EnergyScreen> {
  final _bar = GlobalKey();
  int _gain = 0;
  void _celebrate(int amount) {
    if (amount <= 0) return;
    AppHaptics.reward();
    Sfx.energyCharge.play();
    if (MediaQuery.disableAnimationsOf(context)) {
      showIziNotice(context, '+$amount enerji əlavə olundu!');
    } else {
      setState(() => _gain = amount);
    }
  }

  Timer? _ticker;
  bool _busy = false;
  bool _initialized = false;

  DateTime get _now => (widget.now ?? DateTime.now)();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      Sfx.preload([Sfx.energyCharge]);
      AppScope.of(context).energy.sync();
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        AppScope.of(context).energy.sync();
        setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _claimFree(EnergyController controller) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final gained = await controller.claimFree();
      if (!mounted) return;
      if (gained > 0) {
        _celebrate(gained);
      } else {
        showIziNotice(context, 'Bugünkü pulsuz enerji artıq alınıb.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refillWithDiamonds(
    EnergyController energy,
    RewardRepository rewards,
  ) async {
    if (_busy) return;
    final state = energy.state;
    if (state.isFull) {
      showIziNotice(context, 'Enerjin artıq tam doludur.');
      return;
    }
    if (rewards is! EnergyRewardRepository) {
      _showInfoSheet(
        title: 'Enerjini bərpa et',
        art: const EnergyBadgeBattery(
          style: EnergyBadgeStyle.accentEdge,
          label: '${EnergyController.maxEnergy}',
          width: 68,
          height: 48,
        ),
        description:
            'Almazla enerji bərpası bu hesab rejimində tezliklə aktiv olacaq.',
      );
      return;
    }
    final cost = energy.state.refillCostDiamonds ?? rewards.energyRefillCost;
    final balance = rewards.state.balance;
    if (balance < cost) {
      await showDiamondSheet(context, cost: cost);
      return;
    }
    setState(() => _busy = true);
    try {
      final before = energy.state.current;
      final ok = await rewards.spendForEnergyRefill(
          canRefill: () => !energy.state.isFull, refill: energy.refillFull);
      if (!mounted) return;
      if (ok) {
        _celebrate(energy.state.current - before);
        showIziNotice(context, 'Enerjin tam bərpa olundu! −$cost almaz');
      } else {
        showIziNotice(
            context,
            energy.state.isFull
                ? 'Enerjin artıq tam doludur.'
                : 'Almazın çatmır.');
      }
    } catch (_) {
      if (mounted) {
        showIziNotice(context, 'Bərpa alınmadı. Yenidən cəhd et.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showSuperInfo() {
    AppHaptics.light();
    if (AppScope.of(context).extrasRepository != null) {
      showPlusDetails(context);
      return;
    }
    _showInfoSheet(
      title: 'İZİ Plus · Limitsiz enerji',
      art: const EnergyBadgeBattery(
        style: EnergyBadgeStyle.superGradient,
        label: '∞',
        width: 72,
        height: 50,
      ),
      description:
          'İstədiyin qədər test həll et, limitsiz enerji və ətraflı izahlarla hazırlaş. Abunəlik tezliklə əlçatan olacaq.',
    );
  }

  void _showAdInfo() {
    AppHaptics.light();
    _showInfoSheet(
      title: 'Reklam izlə · +${EnergyController.bonusStep} enerji',
      art: const EnergyBadgeBattery(
        style: EnergyBadgeStyle.accentEdge,
        label: '${EnergyController.bonusStep}',
        width: 68,
        height: 48,
      ),
      description:
          'Reklam SDK (AdMob SSV) aktivləşdirildikdən sonra qısa video izləyib +${EnergyController.bonusStep} enerji qazana biləcəksən.',
    );
  }

  Future<void> _showInfoSheet({
    required String title,
    required Widget art,
    required String description,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IziCloseHeader(child: art),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(ctx).textTheme.headlineSmall,
              ),
              const SizedBox(height: 10),
              Text(
                description,
                textAlign: TextAlign.center,
                style: Theme.of(ctx).textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        AbsorbPointer(absorbing: _gain > 0, child: _screen(context)),
        if (_gain > 0)
          EnergyCharge(
              amount: _gain,
              target: _bar,
              targetFraction: AppScope.of(context).energy.state.fraction,
              onDone: () {
                if (mounted) setState(() => _gain = 0);
              }),
      ]);

  Widget _screen(BuildContext context) {
    final deps = AppScope.of(context);
    final rewards = deps.rewards;
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final blue = EnergyColors.actionBlue(p.brightness);
    final pink = EnergyColors.pinkInk(p.brightness);
    const bonus = EnergyController.bonusStep;

    return ListenableBuilder(
      listenable: Listenable.merge([deps.energy, rewards]),
      builder: (context, _) {
        final state = deps.energy.state;
        final balance = rewards.state.balance;
        final remaining =
            state.timeUntilFull(_now, EnergyController.rechargeInterval);
        final refillCost = state.refillCostDiamonds ??
            (rewards is EnergyRewardRepository
                ? rewards.energyRefillCost
                : null);
        final dailyAmount = state.hasFreeClaim
            ? (state.max - state.current).clamp(1, bonus)
            : bonus;
        final gutter = MediaQuery.sizeOf(context).width < 375 ? 14.0 : 20.0;
        return Scaffold(
          backgroundColor: p.canvas,
          appBar: AppBar(
            centerTitle: true,
            titleSpacing: 0,
            title: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('Enerji',
                  style:
                      text.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            ),
            leading: const IziCloseButton(key: Key('energy_close_button')),
            actions: [
              Semantics(
                button: true,
                label: '$balance almaz. Mağazanı aç',
                child: InkWell(
                  key: const Key('energy_diamonds_badge'),
                  onTap: () => showDiamondSheet(context),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width * .32),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    height: 48,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const AppSvgIcon(AppIconAssets.diamond, size: 24),
                        const SizedBox(width: 4),
                        DiamondCount(balance,
                            style: text.titleMedium?.copyWith(
                              color: blue,
                              fontWeight: FontWeight.bold,
                            )),
                      ]),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: LayoutBuilder(builder: (context, outer) {
              final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
              final compact = outer.maxHeight < 520;
              final gapSm = compact ? 6.0 : 8.0;
              final gapMd = compact ? 10.0 : 16.0;
              final gapLg = compact ? 12.0 : 24.0;
              final gapCard = compact ? 8.0 : 14.0;
              final gapDivider = compact ? 10.0 : 20.0;
              final gapOffers = compact ? 8.0 : 12.0;
              final bottomPad = state.isFull ? 10.0 : (compact ? 12.0 : 18.0);
              final needsScroll = textScale > 1.2 ||
                  outer.maxHeight < (state.isFull ? 355.0 : 395.0);

              final cardsAndText = <Widget>[
                Text(
                  state.isFull
                      ? 'Testə hazırsan!'
                      : state.isEmpty
                          ? 'Enerjin bitdi'
                          : 'Enerji topla!',
                  textAlign: TextAlign.center,
                  style: text.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: gapMd),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text(
                      state.isFull ? 'TAM DOLUDUR' : 'YÜKLƏNİR',
                      style: text.labelLarge?.copyWith(
                        fontSize: 13,
                        letterSpacing: .7,
                        fontWeight: FontWeight.bold,
                        color: pink,
                      ),
                    ),
                    Text(
                      '${state.current} / ${state.max}',
                      style: text.titleLarge?.copyWith(
                        color: pink,
                        fontWeight: FontWeight.bold,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                EnergyProgressBar(
                    key: _bar, current: state.current, max: state.max),
                if (!state.isFull) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Tam dolmasına ${formatEnergyCountdown(remaining).toLowerCase()} qalıb',
                    textAlign: TextAlign.center,
                    style: text.bodyMedium
                        ?.copyWith(color: p.muted, fontWeight: FontWeight.w600),
                  ),
                ],
                SizedBox(height: gapLg),
                _EnergyOptionCard(
                  key: const Key('energy_free_card'),
                  onTap: state.hasFreeClaim && !_busy
                      ? () => _claimFree(deps.energy)
                      : null,
                  leading:
                      const AppSvgIcon(AppIconAssets.iziDailyChest, size: 46),
                  title: 'Gündəlik hədiyyə',
                  subtitle: state.freeClaimedToday
                      ? 'Sabah yenilənəcək'
                      : '+$dailyAmount enerji',
                  badge: state.freeClaimedToday
                      ? 'ALINDI'
                      : state.isFull
                          ? 'DOLUDUR'
                          : 'PULSUZ',
                  highlight: state.hasFreeClaim,
                  claimed: state.freeClaimedToday,
                ),
                SizedBox(height: gapCard),
                _EnergyOptionCard(
                  key: const Key('energy_refill_card'),
                  onTap: state.isFull || _busy
                      ? null
                      : () => _refillWithDiamonds(deps.energy, rewards),
                  leading: const EnergyBatteryIcon(
                      fraction: 1,
                      width: 44,
                      height: 29,
                      fillColor: EnergyColors.pink),
                  title: 'Enerjini tam bərpa et',
                  badge: refillCost == null ? 'TEZLİKLƏ' : '$refillCost',
                  diamonds: refillCost != null,
                ),
                SizedBox(height: gapDivider),
                Row(children: [
                  Expanded(child: Divider(color: p.border, thickness: 2)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text('TEZLİKLƏ',
                        style: text.labelLarge?.copyWith(
                          color: p.muted,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          letterSpacing: 1,
                        )),
                  ),
                  Expanded(child: Divider(color: p.border, thickness: 2)),
                ]),
                SizedBox(height: gapOffers),
                LayoutBuilder(builder: (context, box) {
                  final ad = _EnergyOptionCard(
                    key: const Key('energy_watch_ad_card'),
                    onTap: _showAdInfo,
                    leading: const PhosphorIcon(PhosphorIconsFill.playCircle,
                        size: 40, color: AppColors.info),
                    title: 'Reklam izlə',
                    subtitle: '+$bonus enerji',
                  );
                  final plus = _EnergyOptionCard(
                    key: const Key('energy_super_card'),
                    onTap: _showSuperInfo,
                    leading: const EnergyBadgeBattery(
                        style: EnergyBadgeStyle.superGradient,
                        label: '∞',
                        width: 38,
                        height: 27),
                    title: 'İZİ PLUS',
                    subtitle: 'Limitsiz enerji',
                    plus: true,
                  );
                  if (box.maxWidth <
                      MediaQuery.textScalerOf(context).scale(326)) {
                    return Column(
                        children: [ad, const SizedBox(height: 12), plus]);
                  }
                  return Row(children: [
                    Expanded(child: ad),
                    const SizedBox(width: 12),
                    Expanded(child: plus),
                  ]);
                }),
              ];

              if (needsScroll) {
                return SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(gutter, 6, gutter, bottomPad),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          EnergyMascot(state: state),
                          SizedBox(height: gapSm),
                          ...cardsAndText,
                        ],
                      ),
                    ),
                  ),
                );
              }

              return Padding(
                padding: EdgeInsets.fromLTRB(gutter, 6, gutter, bottomPad),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: LayoutBuilder(
                            builder: (_, box) {
                              final maxByHeight = box.maxHeight / 1.1;
                              final maxByWidth = box.maxWidth / 2;
                              final mascotSize = (maxByHeight < maxByWidth
                                      ? maxByHeight
                                      : maxByWidth)
                                  .clamp(0.0, 184.0);
                              if (mascotSize <= 12) {
                                return const SizedBox.shrink();
                              }
                              return Center(
                                child: EnergyMascot(
                                  state: state,
                                  size: mascotSize,
                                ),
                              );
                            },
                          ),
                        ),
                        SizedBox(height: gapSm),
                        ...cardsAndText,
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
          bottomNavigationBar: state.isFull
              ? SafeArea(
                  top: false,
                  minimum: EdgeInsets.fromLTRB(gutter, 10, gutter, 16),
                  child: Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: TactileButton(
                        key: const Key('energy_continue_button'),
                        label: 'Davam et',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                  ),
                )
              : null,
        );
      },
    );
  }
}

class _EnergyOptionCard extends StatefulWidget {
  const _EnergyOptionCard({
    super.key,
    required this.leading,
    required this.title,
    this.badge,
    required this.onTap,
    this.subtitle,
    this.highlight = false,
    this.claimed = false,
    this.diamonds = false,
    this.plus = false,
  });

  final Widget leading;
  final String title;
  final String? subtitle;
  final String? badge;
  final VoidCallback? onTap;
  final bool highlight;
  final bool claimed;
  final bool diamonds;
  final bool plus;

  @override
  State<_EnergyOptionCard> createState() => _EnergyOptionCardState();
}

class _EnergyOptionCardState extends State<_EnergyOptionCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final enabled = widget.onTap != null;
    final dark = p.brightness == Brightness.dark;
    final purple = dark ? const Color(0xFFC2ACFF) : const Color(0xFF6337BA);
    final edge = widget.highlight
        ? p.primary
        : widget.plus
            ? (dark ? const Color(0xFF584A8C) : const Color(0xFFD3C3FF))
            : p.border;
    final lift = enabled && !_pressed ? 3.0 : 0.0;
    final badge = widget.badge == null
        ? null
        : Container(
            padding: EdgeInsets.symmetric(
                horizontal: widget.highlight || widget.diamonds ? 10 : 0,
                vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: widget.highlight
                  ? p.primary
                  : widget.diamonds
                      ? p.surfaceElevated
                      : null,
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (widget.diamonds) ...[
                Opacity(
                    opacity: enabled ? 1 : .5,
                    child: const AppSvgIcon(AppIconAssets.diamond, size: 20)),
                const SizedBox(width: 4),
              ],
              if (widget.claimed) ...[
                const PhosphorIcon(PhosphorIconsBold.check,
                    color: AppColors.successShadow, size: 16),
                const SizedBox(width: 3),
              ],
              Text(
                widget.badge!,
                semanticsLabel:
                    widget.diamonds ? '${widget.badge} almaz' : null,
                style: text.labelLarge?.copyWith(
                  fontSize: widget.diamonds ? 16 : 12.5,
                  fontWeight: FontWeight.bold,
                  letterSpacing: .35,
                  color: widget.highlight
                      ? AppColors.darkBackground
                      : widget.diamonds && enabled
                          ? EnergyColors.actionBlue(p.brightness)
                          : p.muted,
                ),
              ),
            ]),
          );
    return Semantics(
      button: true,
      enabled: enabled,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(18),
        onHighlightChanged: (value) => setState(() => _pressed = value),
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 80),
          margin: EdgeInsets.only(top: 3 - lift, bottom: lift),
          padding: EdgeInsets.symmetric(
              horizontal: badge == null ? 9 : 14, vertical: 10),
          constraints: BoxConstraints(minHeight: badge == null ? 72 : 74),
          decoration: BoxDecoration(
            color: widget.highlight
                ? Color.alphaBlend(p.primary.withValues(alpha: .08), p.surface)
                : p.surface,
            gradient: widget.plus
                ? LinearGradient(
                    colors: dark
                        ? const [Color(0xFF362B61), Color(0xFF222E48)]
                        : const [Color(0xFFEDE4FF), Color(0xFFF0F6FF)])
                : null,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: edge, width: 2),
            boxShadow: [
              BoxShadow(
                  color: widget.highlight ? p.primaryShadow : edge,
                  offset: Offset(0, lift))
            ],
          ),
          child: LayoutBuilder(builder: (context, constraints) {
            final stacked = constraints.maxWidth <
                MediaQuery.textScalerOf(context).scale(252);
            return Row(children: [
              SizedBox(
                width: badge == null ? 40 : 46,
                child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      Opacity(
                          opacity: enabled || !widget.diamonds ? 1 : .6,
                          child: widget.leading),
                      if (widget.highlight)
                        Positioned(
                          top: -1,
                          right: -2,
                          child: Container(
                            key: const Key('energy_free_badge_dot'),
                            width: 13,
                            height: 13,
                            decoration: BoxDecoration(
                              color: AppColors.error,
                              shape: BoxShape.circle,
                              border: Border.all(color: p.surface, width: 2),
                            ),
                          ),
                        ),
                    ]),
              ),
              SizedBox(width: badge == null ? 7 : 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.title,
                        style: text.titleMedium?.copyWith(
                          height: 1.2,
                          fontSize: badge == null ? 15 : 16,
                          fontWeight: FontWeight.bold,
                          color: widget.plus
                              ? purple
                              : !enabled && widget.diamonds
                                  ? p.muted
                                  : p.ink,
                        )),
                    if (widget.subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(widget.subtitle!,
                          style: text.bodyMedium?.copyWith(
                            color: widget.highlight
                                ? p.accentFor('general').inkFor(p.brightness)
                                : widget.plus
                                    ? (dark
                                        ? const Color(0xFFD4CEEF)
                                        : const Color(0xFF615674))
                                    : p.muted,
                            fontSize: badge == null ? 13 : 14,
                            height: 1.2,
                            fontWeight: FontWeight.w600,
                          )),
                    ],
                    if (badge != null && stacked)
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: FittedBox(fit: BoxFit.scaleDown, child: badge),
                      ),
                  ],
                ),
              ),
              if (badge != null && !stacked) ...[
                const SizedBox(width: 8),
                badge
              ],
            ]);
          }),
        ),
      ),
    );
  }
}
