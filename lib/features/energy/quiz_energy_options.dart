import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/data/api/api_energy_controller.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/energy/energy_ad.dart';
import 'package:hazirol_mobile/features/energy/energy_art.dart';
import 'package:hazirol_mobile/features/energy/energy_controller.dart';
import 'package:hazirol_mobile/features/energy/widget_guide.dart';
import 'package:hazirol_mobile/features/energy/pro_plans.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

Future<void> showLowEnergySheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    useSafeArea: true,
    showDragHandle: false,
    enableDrag: false,
    backgroundColor: context.palette.surface,
    barrierColor: Colors.black.withValues(alpha: .64),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
    ),
    builder: (_) => const QuizEnergyOptions(),
  );
}

enum _Choice { pro, refill, ad }

class QuizEnergyOptions extends StatefulWidget {
  const QuizEnergyOptions({super.key});
  @override
  State<QuizEnergyOptions> createState() => _QuizEnergyOptionsState();
}

class _QuizEnergyOptionsState extends State<QuizEnergyOptions> {
  _Choice selected = _Choice.pro;
  bool busy = false;
  String? error;
  String? pendingNonce;
  String? pendingUser;

  Future<void> _apply(_Choice choice) async {
    if (busy) return;
    final deps = AppScope.of(context);
    final energy = deps.energy;
    final wallet = deps.rewards;
    final user = deps.authRepository.currentUser?.id;
    bool sameAccount() => deps.authRepository.currentUser?.id == user;
    bool active() =>
        mounted && sameAccount() && ModalRoute.isCurrentOf(context) == true;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      bool success;
      switch (choice) {
        case _Choice.pro:
          success = await showDialog<bool>(
                  context: context, builder: (_) => ProPlans(deps: deps)) ==
              true;
          if (!success) return;
        case _Choice.refill:
          success = wallet is EnergyRewardRepository &&
              await wallet.spendForEnergyRefill(
                  canRefill: () => sameAccount() && !energy.state.isFull,
                  refill: energy.refillFull);
        case _Choice.ad:
          if (pendingUser != user) pendingNonce = null;
          if (pendingNonce == null) {
            final nonce = newIdempotencyKey();
            final remote = energy is ApiEnergyController;
            if (remote && (energyAdUnit.isEmpty || user == null)) {
              setState(() => error = 'Hazırda reklam əlçatan deyil.');
              return;
            }
            final bool earned;
            if (remote) {
              earned = await watchEnergyAd(user!, nonce, active);
            } else {
              earned = await watchDemoEnergyAd(context);
            }
            if (!earned || !sameAccount()) return;
            pendingNonce = nonce;
            pendingUser = user;
          }
          success = await verifyEnergyAd(energy, pendingNonce!, sameAccount);
      }
      if (!mounted || !active()) return;
      if (success) {
        Navigator.pop(context);
      } else {
        setState(() => error = 'Enerji əlavə olunmadı. Yenidən cəhd et.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = pendingNonce != null
            ? 'Reklam hələ təsdiqlənməyib. Yenidən yoxla.'
            : 'Əməliyyat alınmadı. Yenidən cəhd et.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final energy = deps.energy;
    final wallet = deps.rewards;
    final p = context.palette;

    return ListenableBuilder(
      listenable: Listenable.merge([energy, wallet]),
      builder: (_, __) {
        final state = energy.state;
        final balance = wallet.state.balance;
        final cost = state.refillCostDiamonds ??
            (wallet is EnergyRewardRepository ? wallet.energyRefillCost : null);
        final canPay =
            wallet is EnergyRewardRepository && cost != null && balance >= cost;
        final configured =
            energy is! ApiEnergyController || energyAdUnit.isNotEmpty;
        final canWatch =
            configured && (state.adsRemainingToday > 0 || pendingNonce != null);
        final choice = (selected == _Choice.refill && !canPay) ||
                (selected == _Choice.ad && !canWatch)
            ? _Choice.pro
            : selected;
        final step = state.adBonusStep;
        final label = switch (choice) {
          _Choice.pro => 'HazırOl PRO-YA KEÇ',
          _Choice.refill => '$cost ALMAZLA BƏRPA ET',
          _Choice.ad => pendingNonce == null ? 'REKLAMA BAX' : 'MÜKAFATI YOXLA',
        };
        Widget card(_Choice value, String title, String detail, bool enabled) =>
            _OfferCard(
              choice: value,
              title: title,
              detail: detail,
              selected: choice == value,
              enabled: enabled,
              onTap: busy || !enabled
                  ? null
                  : () => setState(() {
                        selected = value;
                        error = null;
                      }),
            );
        return PopScope(
          canPop: !busy,
          child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 12),
                child: Center(
                    child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                      key: state.isEmpty
                          ? const Key('out_of_energy_sheet')
                          : null,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _EnergyHeader(
                            energy: energy, state: state, balance: balance),
                        const SizedBox(height: 18),
                        if (!state.isFull) ...[
                          card(_Choice.pro, 'İzi', 'Limitsiz enerji', true),
                          const SizedBox(height: 10),
                          card(
                              _Choice.refill,
                              'Tam bərpa',
                              cost == null
                                  ? 'Hazırda əlçatan deyil'
                                  : canPay
                                      ? '$cost almaz'
                                      : '$cost almaz lazımdır',
                              canPay),
                          const SizedBox(height: 10),
                          card(
                              _Choice.ad,
                              '+$step enerji',
                              !configured
                                  ? 'Reklam · Tezliklə'
                                  : canWatch
                                      ? 'Reklama bax'
                                      : 'Gündəlik limit bitdi',
                              canWatch),
                          const SizedBox(height: 20),
                        ],
                        if (state.widgetOffer && !state.isFull)
                          Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: TextButton.icon(
                                  onPressed: busy || state.widgetActive
                                      ? null
                                      : () => showWidgetGuide(context, energy),
                                  icon: Icon(
                                      state.widgetActive
                                          ? Icons.check_circle_rounded
                                          : Icons.widgets_rounded,
                                      color: EnergyColors.pink),
                                  label: Text(
                                      '${state.widgetActive ? "Vidcet aktivdir" : "Vidcet əlavə et"} · saatda +${state.widgetHourlyBonus} enerji',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                          color: EnergyColors.pink,
                                          fontWeight: FontWeight.w700)))),
                        if (error != null)
                          Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(error!,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: p.error))),
                        TactileButton(
                            label: busy
                                ? 'GÖZLƏ...'
                                : state.isFull
                                    ? 'DAVAM ET'
                                    : label,
                            backgroundColor: p.primary,
                            foregroundColor: AppColors.darkBackground,
                            shadowColor: p.primaryShadow,
                            onPressed: busy
                                ? null
                                : () => state.isFull
                                    ? Navigator.pop(context)
                                    : _apply(choice)),
                        if (state.hasEnergy && !state.isFull)
                          TextButton(
                              key: const Key('quiz_start_with_energy'),
                              onPressed:
                                  busy ? null : () => Navigator.pop(context),
                              child: Text('${state.current} ENERJİ İLƏ BAŞLA',
                                  style: TextStyle(
                                      color: p.ink,
                                      fontWeight: FontWeight.w700))),
                      ]),
                )),
              )),
        );
      },
    );
  }
}

class _EnergyHeader extends StatelessWidget {
  const _EnergyHeader(
      {required this.energy, required this.state, required this.balance});
  final EnergyController energy;
  final EnergyState state;
  final int balance;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return LayoutBuilder(builder: (_, box) {
      final size = (box.maxWidth * .33).clamp(82.0, 124.0);
      return Row(children: [
        Expanded(
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                state.isFull
                    ? 'Enerjin doludur!'
                    : state.isEmpty
                        ? 'Enerjin bitdi'
                        : 'Enerjin azalır',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontSize: AppFontSize.xl, fontWeight: FontWeight.w700, height: 1.15)),
            const SizedBox(height: 12),
            Wrap(
                spacing: 16,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    EnergyBatteryIcon(
                        fraction: state.fraction,
                        fillColor: EnergyColors.pink,
                        width: 26,
                        height: 17),
                    const SizedBox(width: 6),
                    Flexible(
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                                state.unlimited
                                    ? '∞'
                                    : '${state.current} / ${state.max}',
                                semanticsLabel: state.unlimited
                                    ? 'Limitsiz enerji'
                                    : '${state.current} enerji',
                                style: TextStyle(
                                    color: EnergyColors.pinkInk(p.brightness),
                                    fontWeight: FontWeight.w700,
                                    fontSize: AppFontSize.md)))),
                  ]),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    const AppSvgIcon(AppIconAssets.diamond, size: 19),
                    const SizedBox(width: 5),
                    Flexible(
                        child: Text('$balance',
                            semanticsLabel: '$balance almaz',
                            style: TextStyle(
                                color: EnergyColors.actionBlue(p.brightness),
                                fontWeight: FontWeight.w700,
                                fontSize: AppFontSize.md))),
                  ]),
                ]),
            if (!state.isFull) ...[
              const SizedBox(height: 9),
              _NextEnergyCountdown(energy: energy, snapshot: state),
            ],
          ],
        )),
        const SizedBox(width: 6),
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
              gradient: RadialGradient(colors: [
            AppColors.iziOrange.withValues(alpha: .22),
            AppColors.iziOrange.withValues(alpha: 0),
          ])),
          child: Image.asset(
            state.isEmpty
                ? 'assets/images/izi_energy_empty.png'
                : 'assets/images/izi_energy.png',
            excludeFromSemantics: true,
          ),
        ),
      ]);
    });
  }
}

class _NextEnergyCountdown extends StatefulWidget {
  const _NextEnergyCountdown({required this.energy, required this.snapshot});
  final EnergyController energy;
  final EnergyState snapshot;

  @override
  State<_NextEnergyCountdown> createState() => _NextEnergyCountdownState();
}

class _NextEnergyCountdownState extends State<_NextEnergyCountdown> {
  late final Timer _timer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    _lifecycle = AppLifecycleListener(onResume: _tick);
  }

  void _tick() {
    if (widget.energy.timeUntilNext(widget.snapshot) == Duration.zero) {
      widget.energy.onRechargeDue();
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.energy.timeUntilNext(widget.snapshot);
    final seconds =
        (remaining.inMicroseconds / Duration.microsecondsPerSecond).ceil();
    final minutes = seconds ~/ 60;
    final rest = seconds % 60;
    final time =
        "${minutes.toString().padLeft(2, '0')}:${rest.toString().padLeft(2, '0')}";
    final p = context.palette;
    return Semantics(
      label: 'Növbəti enerjiyə $minutes dəqiqə $rest saniyə qalıb',
      excludeSemantics: true,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 7,
        runSpacing: 4,
        children: [
          Text('Növbəti +1 enerji',
              style: TextStyle(
                  color: p.ink, fontSize: AppFontSize.sm, fontWeight: FontWeight.w600)),
          Text(time,
              key: const Key('next_energy_countdown'),
              style: TextStyle(
                  color: p.primary,
                  fontSize: AppFontSize.md,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()])),
        ],
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard(
      {required this.choice,
      required this.title,
      required this.detail,
      required this.selected,
      required this.enabled,
      required this.onTap});
  final _Choice choice;
  final String title, detail;
  final bool selected, enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (accent, icon) = switch (choice) {
      _Choice.pro => (
          p.primary,
          const AppSvgIcon(AppIconAssets.crown, size: 29)
        ),
      _Choice.refill => (
          AppColors.info,
          const AppSvgIcon(AppIconAssets.diamond, size: 27)
        ),
      _Choice.ad => (
          EnergyColors.pink,
          const Icon(Icons.play_circle_fill_rounded,
              color: EnergyColors.pink, size: 30)
        ),
    };
    final radius = BorderRadius.circular(18);
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      child: AnimatedContainer(
        key: Key('energy_offer_${choice.name}'),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: selected
              ? Color.alphaBlend(p.primary.withValues(alpha: .09), p.surface)
              : p.surface,
          borderRadius: radius,
          border: Border.all(color: selected ? p.primary : p.border, width: 2),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: accent.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(14)),
                  child: icon,
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(title,
                              style: TextStyle(
                                  color: enabled ? p.ink : p.muted,
                                  fontSize: AppFontSize.md,
                                  height: 1.2,
                                  fontWeight: FontWeight.w700)),
                          if (choice == _Choice.pro)
                            Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                    gradient: const LinearGradient(colors: [
                                      AppColors.primary,
                                      AppColors.iziOrange
                                    ]),
                                    borderRadius: BorderRadius.circular(7)),
                                child: const Text('PRO',
                                    style: TextStyle(
                                        color: AppColors.darkBackground,
                                        fontSize: AppFontSize.xs,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: .5))),
                        ]),
                    const SizedBox(height: 3),
                    Text(detail,
                        style: TextStyle(
                            fontSize: AppFontSize.sm,
                            height: 1.2,
                            fontWeight: FontWeight.w500,
                            color: selected ? p.primary : p.muted)),
                  ],
                )),
                const SizedBox(width: 6),
                if (!enabled)
                  Icon(Icons.lock_outline_rounded, size: 19, color: p.muted)
                else
                  Container(
                      width: 23,
                      height: 23,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: selected ? p.primary : p.borderStrong,
                              width: 2),
                          color: selected ? p.primary : Colors.transparent),
                      child: selected
                          ? const Icon(Icons.check_rounded,
                              size: 18, color: AppColors.darkBackground)
                          : null),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
