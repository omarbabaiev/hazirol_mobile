import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/energy/energy_art.dart';
import 'package:hazirol_mobile/features/energy/energy_controller.dart';
import 'package:hazirol_mobile/features/energy/energy_screen.dart';

Future<void> showChallengeEnergySheet(BuildContext context,
    {required int minimum}) async {
  const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)));
  final barrier = Colors.black.withValues(alpha: .78);
  final open = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      barrierColor: barrier,
      shape: shape,
      builder: (_) => _Options(minimum));
  if (open == true && context.mounted) await showEnergyScreen(context);
}

class _Options extends StatefulWidget {
  const _Options(this.minimum);
  final int minimum;
  @override
  State<_Options> createState() => _OptionsState();
}

class _OptionsState extends State<_Options> {
  bool refill = false;
  bool busy = false;
  String? error;
  Future<void> _apply(
      EnergyController energy, RewardRepository wallet, bool paid) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final success = paid && wallet is EnergyRewardRepository
          ? await wallet.spendForEnergyRefill(
              canRefill: () => !energy.state.isFull, refill: energy.refillFull)
          : await energy.claimFree() > 0;
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      if (success) {
        Navigator.pop(context);
        return;
      }
      setState(() => error = 'Enerji əlavə olunmadı. Balansı yoxla.');
    } catch (_) {
      if (mounted) setState(() => error = 'Bərpa alınmadı. Yenidən cəhd et.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final wallet = deps.rewards;
    final energy = deps.energy;
    final p = context.palette;
    final blue = EnergyColors.actionBlue(p.brightness);
    return ListenableBuilder(
        listenable: Listenable.merge([wallet, energy]),
        builder: (_, __) {
          final state = energy.state;
          final cost = state.refillCostDiamonds ??
              (wallet is EnergyRewardRepository
                  ? wallet.energyRefillCost
                  : null);
          final balance = wallet.state.balance;
          final canPay = wallet is EnergyRewardRepository &&
              cost != null &&
              balance >= cost &&
              !state.isFull;
          final paid = canPay && (refill || !state.hasFreeClaim);
          final ready = state.unlimited || state.current >= widget.minimum;
          return PopScope(
              canPop: !busy,
              child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              const AppSvgIcon(AppIconAssets.diamond, size: 24),
                              const SizedBox(width: 5),
                              Text('$balance',
                                  style: TextStyle(
                                      color: blue, fontWeight: FontWeight.w900))
                            ]),
                        Padding(
                            padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                            child: Text(
                                ready
                                    ? 'Enerjin kifayətdir!'
                                    : 'Başlamaq üçün daha ${widget.minimum - state.current} enerji lazımdır',
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall
                                    ?.copyWith(fontWeight: FontWeight.w900))),
                        if (!ready) ...[
                          IntrinsicHeight(
                              child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                _option(
                                    'Gündəlik bonus',
                                    state.hasFreeClaim ? 'PULSUZ' : 'ALINIB',
                                    '+${EnergyController.bonusStep}',
                                    state.hasFreeClaim && !paid,
                                    state.hasFreeClaim
                                        ? () => setState(() => refill = false)
                                        : null),
                                const SizedBox(width: 12),
                                _option(
                                    'Tam bərpa',
                                    cost == null
                                        ? 'Əlçatan deyil'
                                        : '$cost almaz',
                                    '${state.max}',
                                    paid,
                                    canPay
                                        ? () => setState(() => refill = true)
                                        : null),
                              ])),
                          const SizedBox(height: 24),
                        ],
                        if (error != null)
                          Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Text(error!,
                                  style: TextStyle(color: p.error))),
                        TactileButton(
                            label: ready
                                ? 'Davam et'
                                : paid
                                    ? '$cost almazla bərpa et'
                                    : state.hasFreeClaim
                                        ? 'Pulsuz enerji al'
                                        : 'Enerji ekranını aç',
                            backgroundColor: AppColors.info,
                            foregroundColor: AppColors.darkBackground,
                            shadowColor: const Color(0xff0888c8),
                            onPressed: busy
                                ? null
                                : () {
                                    if (ready ||
                                        (!paid && !state.hasFreeClaim)) {
                                      Navigator.pop(context, !ready);
                                      return;
                                    }
                                    _apply(energy, wallet, paid);
                                  }),
                        TextButton(
                            onPressed:
                                busy ? null : () => Navigator.pop(context),
                            child: Text('Xeyr, sağ ol',
                                style: TextStyle(
                                    color: blue, fontWeight: FontWeight.w800)))
                      ]))));
        });
  }

  Widget _option(String title, String detail, String amount, bool selected,
      VoidCallback? select) {
    final p = context.palette;
    return Expanded(
        child: Semantics(
            selected: selected,
            button: true,
            enabled: select != null,
            child: GestureDetector(
                onTap: busy ? null : select,
                child: Opacity(
                    opacity: select == null ? 0.55 : 1,
                    child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: p.border,
                            gradient: selected
                                ? const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                        EnergyColors.iconSuperStart,
                                        EnergyColors.iconSuperMid,
                                        EnergyColors.iconSuperEnd
                                      ])
                                : null),
                        child: Container(
                            decoration: BoxDecoration(
                                color: p.surface,
                                borderRadius: BorderRadius.circular(13)),
                            padding: const EdgeInsets.all(8),
                            child: Column(children: [
                              Align(
                                  alignment: Alignment.topRight,
                                  child: Icon(
                                      selected
                                          ? Icons.check_circle
                                          : Icons.circle_outlined,
                                      color: selected
                                          ? AppColors.info
                                          : p.border)),
                              const SizedBox(height: 18),
                              EnergyBadgeBattery(
                                  style: selected
                                      ? EnergyBadgeStyle.superGradient
                                      : EnergyBadgeStyle.muted,
                                  label: amount,
                                  width: 90,
                                  height: 60),
                              const SizedBox(height: 30),
                              Text(title,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: p.ink,
                                      fontWeight: FontWeight.w800)),
                              const SizedBox(height: 5),
                              Text(detail,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: selected
                                          ? EnergyColors.pinkInk(p.brightness)
                                          : p.muted,
                                      fontWeight: FontWeight.w900)),
                              const SizedBox(height: 10)
                            ])))))));
  }
}
