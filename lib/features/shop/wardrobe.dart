import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_reveal.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/topics/widgets/izi_guide.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/sounds.dart';

import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/diamond_count.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'diamond_art.dart';
import 'shop_banners.dart';

class Wardrobe extends StatefulWidget {
  const Wardrobe({super.key});
  @override
  State<Wardrobe> createState() => _WardrobeState();
}

class _WardrobeState extends State<Wardrobe> {
  Outfit? selected;
  bool busy = false;
  String? error;

  static final looks = <Outfit?>[
    null,
    ...Outfit.values.where((o) => !o.furniture)
  ];
  bool initialized = false;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final shop = deps.rewards as OutfitShop;
    final id = deps.authRepository.currentUser?.id;
    final key = id == null ? null : outfitKey(id);
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
          automaticallyImplyLeading: false,
          titleSpacing: 0,
          title: const ShopHeader('İzinin geyimləri')),
      body: SafeArea(
          child: Center(
              child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ListenableBuilder(
            listenable: deps.rewards,
            builder: (_, __) {
              final wearing =
                  key == null ? null : deps.profileStore.read<String>(key);
              if (!initialized) {
                selected = Outfit.values
                    .where((o) =>
                        !o.furniture && o.code == wearing && shop.owns(o))
                    .firstOrNull;
                initialized = true;
              }
              final item = selected;
              final cost = item == null ? null : shop.priceFor(item);
              final owned = item == null || shop.owns(item);
              final equipped = wearing == item?.code;
              final balance = deps.rewards.state.balance;
              final canWear =
                  owned ? !equipped : cost != null && balance >= cost;
              final label = owned
                  ? (equipped ? 'Seçilib' : 'Geyindir')
                  : cost == null
                      ? 'Yalnız önizləmə'
                      : balance < cost
                          ? '${cost - balance} almaz çatmır'
                          : 'Al və geyindir · $cost almaz';

              Future<bool> equip() async {
                if (!mounted || deps.authRepository.currentUser?.id != id) {
                  return false;
                }
                try {
                  if (!owned && !await shop.unlock(item, cost!)) {
                    error = 'Alış baş tutmadı. Balansı və qiyməti yoxla.';
                    return false;
                  }
                  if (deps.authRepository.currentUser?.id != id) return false;
                  if (item == null) {
                    await deps.profileStore.remove(key!);
                  } else {
                    await deps.profileStore.write(key!, item.code);
                  }
                  deps.outfitRevision.value++;
                  if (mounted) {
                    AppHaptics.success();
                    Sfx.iziWink.play();
                  }
                  return true;
                } catch (_) {
                  error = 'Seçimi saxlamaq mümkün olmadı.';
                  return false;
                }
              }

              Future<void> wear() async {
                if (busy) return;
                setState(() {
                  busy = true;
                  error = null;
                });
                try {
                  final previous =
                      looks.where((o) => o?.code == wearing).firstOrNull;
                  if (owned) {
                    if (!await equip() ||
                        !context.mounted ||
                        MediaQuery.disableAnimationsOf(context)) {
                      return;
                    }
                  }
                  await showDialog<void>(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) => owned
                        ? _OutfitDialog.equipped(previous: previous, item: item)
                        : _OutfitDialog(
                            previous: previous,
                            item: item,
                            price: cost!,
                            balance: balance,
                            onBuy: equip),
                  );
                } finally {
                  if (mounted) setState(() => busy = false);
                }
              }

              return LayoutBuilder(builder: (_, box) {
                final short = box.maxHeight < 420;
                final height = (box.maxHeight * .24).clamp(108.0, 184.0);
                final banner = ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: CustomPaint(
                    painter: const DiamondSky(0, focus: Alignment(.5, 0)),
                    child: Container(
                      height: height,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: const BoxDecoration(
                          gradient: LinearGradient(
                              colors: [Color(0xff073b79), Color(0x00064890)],
                              end: Alignment(.55, 0))),
                      child: Row(children: [
                        Expanded(
                            child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Balansım',
                                          style: text.listTitle.copyWith(
                                              color: const Color(0xffc7eeff))),
                                      const SizedBox(height: 6),
                                      DiamondCount(balance,
                                          wallet: deps.rewards,
                                          iconSize: 32,
                                          style: text.headlineMedium
                                              ?.copyWith(color: Colors.white)),
                                    ]))),
                        IziGuide(
                            size: (box.maxWidth * .42).clamp(0.0, height - 12),
                            preview: item),
                      ]),
                    ),
                  ),
                );
                return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!short) banner,
                          Expanded(
                              child: SingleChildScrollView(
                                  child: Column(children: [
                            if (short) banner,
                            ShopSection('Qarderob',
                                trailing: Text(
                                    '${looks.where((o) => o == null || shop.owns(o)).length} / ${looks.length}',
                                    style: text.compactValue
                                        .copyWith(color: p.muted))),
                            LayoutBuilder(builder: (_, size) {
                              final columns = (size.maxWidth /
                                      MediaQuery.textScalerOf(context)
                                          .scale(92))
                                  .floor()
                                  .clamp(1, 3);
                              return Wrap(
                                  spacing: 10,
                                  runSpacing: 12,
                                  children: [
                                    for (final look in looks)
                                      SizedBox(
                                          width: (size.maxWidth -
                                                  (columns - 1) * 10) /
                                              columns,
                                          child: _LookTile(
                                              look: look,
                                              selected: item == look,
                                              equipped: wearing == look?.code,
                                              owned: look == null ||
                                                  shop.owns(look),
                                              cost: look == null
                                                  ? null
                                                  : shop.priceFor(look),
                                              onTap: busy
                                                  ? null
                                                  : () {
                                                      AppHaptics.select();
                                                      setState(() {
                                                        selected = look;
                                                        error = null;
                                                      });
                                                    })),
                                  ]);
                            }),
                            const SizedBox(height: 10),
                          ]))),
                          if (error != null)
                            Text(error!,
                                textAlign: TextAlign.center,
                                style:
                                    text.bodyMedium?.copyWith(color: p.error)),
                          const SizedBox(height: 8),
                          TactileButton(
                              label: busy ? 'Gözlə…' : label,
                              onPressed: busy || key == null || !canWear
                                  ? null
                                  : wear),
                        ]));
              });
            }),
      ))),
    );
  }
}

class _LookTile extends StatelessWidget {
  const _LookTile(
      {required this.look,
      required this.selected,
      required this.equipped,
      required this.owned,
      required this.cost,
      required this.onTap});
  final Outfit? look;
  final bool selected, equipped, owned;
  final int? cost;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    const blue = Color(0xff55d0ff);
    final radius = BorderRadius.circular(18);
    final edge = selected ? AppColors.info : p.border;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? const Color(0xff103952) : p.canvas,
        shape: RoundedRectangleBorder(
            borderRadius: radius, side: BorderSide(color: edge, width: 2)),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Stack(children: [
            Padding(
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 5),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                          child: IgnorePointer(
                              child: MediaQuery(
                                  data: MediaQuery.of(context)
                                      .copyWith(disableAnimations: true),
                                  child: IziGuide(size: 64, preview: look)))),
                      const SizedBox(height: 4),
                      FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(look?.label ?? 'Sadə',
                              style: text.listTitle
                                  .copyWith(color: selected ? blue : p.ink))),
                      const SizedBox(height: 3),
                      FittedBox(
                          fit: BoxFit.scaleDown,
                          child: !owned && cost != null
                              ? Row(mainAxisSize: MainAxisSize.min, children: [
                                  const AppSvgIcon(AppIconAssets.diamond,
                                      size: 17),
                                  const SizedBox(width: 4),
                                  Text('$cost',
                                      semanticsLabel: '$cost almaz',
                                      style: text.compactValue
                                          .copyWith(color: blue)),
                                ])
                              : Text(
                                  equipped && owned
                                      ? 'Əynində'
                                      : owned
                                          ? 'Səndədir'
                                          : 'Önizləmə',
                                  style: text.compactValue.copyWith(
                                      color: owned ? p.success : p.muted))),
                    ])),
            if (selected)
              const Positioned(
                  top: 6,
                  right: 6,
                  child:
                      Icon(Icons.check_circle_rounded, size: 18, color: blue)),
          ]),
        ),
      ),
    );
  }
}

class _OutfitDialog extends StatefulWidget {
  const _OutfitDialog({
    required this.previous,
    required this.item,
    required this.price,
    required this.balance,
    required this.onBuy,
  });

  const _OutfitDialog.equipped({required this.previous, required this.item})
      : price = 0,
        balance = 0,
        onBuy = null;

  final Outfit? previous;
  final Outfit? item;
  final int price, balance;
  final Future<bool> Function()? onBuy;

  @override
  State<_OutfitDialog> createState() => _OutfitDialogState();
}

class _OutfitDialogState extends State<_OutfitDialog> {
  bool pending = false;
  late bool dressed = widget.onBuy == null;

  Future<void> _buy() async {
    if (pending) return;
    setState(() => pending = true);
    final ok = await widget.onBuy!();
    if (!mounted) return;
    if (!ok || MediaQuery.disableAnimationsOf(context)) {
      _close();
      return;
    }
    setState(() => dressed = true);
  }

  void _close() {
    final route = ModalRoute.of(context)!;
    if (route.isCurrent) {
      Navigator.pop(context);
    } else if (route.isActive) {
      Navigator.of(context).removeRoute(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final size = (MediaQuery.sizeOf(context).height * .21).clamp(88.0, 176.0);
    return PopScope(
      canPop: !pending && !dressed,
      child: Dialog(
        backgroundColor: p.canvas,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: CustomPaint(
                      painter: const DiamondSky(0, focus: Alignment.center),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                            child: dressed
                                ? _change(size)
                                : IziGuide(size: size, preview: widget.item)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Semantics(
                      liveRegion: true,
                      child: Text(
                          dressed ? 'İzi hazırdır!' : widget.item!.label,
                          textAlign: TextAlign.center,
                          style: text.headlineMedium)),
                  const SizedBox(height: 8),
                  if (widget.onBuy == null)
                    Text(widget.item?.label ?? 'Sadə',
                        textAlign: TextAlign.center,
                        style: text.listTitle.copyWith(color: p.muted))
                  else ...[
                    Text(
                        dressed
                            ? 'Yeni geyim qarderobundadır.'
                            : 'Bu geyimi almaq istəyirsən?',
                        textAlign: TextAlign.center,
                        style: text.bodyLarge?.copyWith(color: p.muted)),
                    const SizedBox(height: 16),
                    ShopGroup(children: [
                      _amount('Qiymət', widget.price),
                      _amount(dressed ? 'Balansım' : 'Alışdan sonra',
                          widget.balance - widget.price),
                    ]),
                  ],
                  const SizedBox(height: 18),
                  if (dressed)
                    const SizedBox(
                        height: 104,
                        child: Center(
                            child: AppSvgIcon(AppIconAssets.statusCorrect,
                                size: 56)))
                  else ...[
                    TactileButton(
                        label: pending ? 'Gözlə…' : 'Al',
                        icon: Icons.checkroom_rounded,
                        onPressed: pending ? null : _buy),
                    TextButton(
                        onPressed: pending ? null : _close,
                        child: Text('İmtina et',
                            style: text.listTitle.copyWith(
                                color: pending ? p.borderStrong : p.muted))),
                  ],
                ]),
          ),
        ),
      ),
    );
  }

  Widget _amount(String title, int amount) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(children: [
        Expanded(child: Text(title, style: text.titleMedium)),
        const SizedBox(width: 8),
        const AppSvgIcon(AppIconAssets.diamond, size: 22),
        const SizedBox(width: 4),
        Text('$amount', semanticsLabel: '$amount almaz', style: text.listTitle),
      ]),
    );
  }

  Widget _change(double size) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 1550),
        onEnd: _close,
        builder: (_, t, child) {
          final turn = const Interval(.1, .63).transform(t);
          final jump = math.sin(math.pi * turn);
          return Transform.translate(
            offset: Offset(0, -size * .11 * jump),
            child: CustomPaint(
              foregroundPainter: RewardFlare(
                  const Interval(.36, .92).transform(t), AppColors.primary),
              child: AwardTurn(
                  progress: turn,
                  before: IziGuide(size: size, preview: widget.previous),
                  after: child!),
            ),
          );
        },
        child: IziGuide(size: size, preview: widget.item),
      );
}
