import 'dart:math' as math;
import 'package:hazirol_mobile/core/design_system/widgets/reward_reveal.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_back_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/diamond_count.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_refresh_scroll_view.dart';
import 'package:hazirol_mobile/core/design_system/widgets/streak_chest.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/data/api/api_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/energy/energy_art.dart';
import 'package:hazirol_mobile/features/energy/energy_controller.dart';
import 'package:hazirol_mobile/features/energy/energy_screen.dart';
import 'package:hazirol_mobile/features/rewards/xp_boost_badge.dart';
import 'package:hazirol_mobile/features/streak/streak_art.dart';

import 'package:phosphor_icons/phosphor_icons.dart';

import 'diamond_art.dart';
import 'diamond_history.dart';
import 'diamond_sheet.dart';
import 'shop_banners.dart';

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final rewards = deps.rewards;
    final p = context.palette;
    final local = rewards is LocalRewardRepository;
    final hasWalletSheet = local || rewards is ApiRewardRepository;
    return ListenableBuilder(
      listenable: rewards,
      builder: (context, _) {
        final wallet = rewards.state;
        final canPop = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;
        return Scaffold(
          backgroundColor: p.canvas,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            titleSpacing: 0,
            centerTitle: false,
            title: SizedBox(
              height: kToolbarHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (canPop)
                    const Padding(
                      padding: EdgeInsets.only(left: 4),
                      child: IziBackButton(),
                    )
                  else
                    const SizedBox(width: AppSpacing.xl),
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          'Mağaza',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(height: 1.0),
                        ),
                      ),
                    ),
                  ),
                  if (rewards is WalletHistoryRepository)
                    IconButton(
                      tooltip: 'Almaz tarixçəsi',
                      icon: const Icon(
                        PhosphorIconsBold.clockCounterClockwise,
                        size: 22,
                      ),
                      onPressed: () => showDiamondHistory(context),
                    ),
                  _ShopBalance(rewards, wallet.balance),
                ],
              ),
            ),
          ),
          body: SafeArea(
            child: Center(
                child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: IziRefreshScrollView.single(
                onRefresh: rewards.refreshDiamonds,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DailyShopBanner(
                        claimed: wallet.dailyClaimed,
                        amount: hasWalletSheet ? rewards.amount(null) : null,
                        onOpen: () => showStreakChest(context),
                        onEarn: hasWalletSheet
                            ? () => showDiamondSheet(context, startFree: true)
                            : null,
                      ),
                      if (hasWalletSheet) ...[
                        const SizedBox(height: 18),
                        _WalletLinks(local: local),
                      ],
                      if (rewards is ShopRewardRepository) ...[
                        const ShopSection('İnventar'),
                        ShopGroup(children: [
                          for (final item in _Boost.values)
                            _BoostRow(item, rewards, wallet),
                        ]),
                      ],
                      if (rewards is EnergyRewardRepository ||
                          wallet.canRepair) ...[
                        const ShopSection('Bərpa'),
                        ShopGroup(children: [
                          if (wallet.canRepair)
                            _ShopRow(
                              art: const AppSvgIcon(AppIconAssets.streakFlame,
                                  size: 44),
                              title: 'Seriyanı bərpa et',
                              subtitle: Text(
                                  'Seriyan ${wallet.repairedStreak} gün olacaq'),
                              cost: rewards.repairCost,
                              onTap: () =>
                                  showStreakChest(context, repair: true),
                            ),
                          if (rewards is EnergyRewardRepository) ...[
                            _EnergyRow(rewards.energyRefillCost),
                          ],
                        ]),
                      ],
                    ]),
              ),
            )),
          ),
        );
      },
    );
  }
}

Color _blue(AppPalette p) => p.brightness == Brightness.dark
    ? const Color(0xff55d0ff)
    : const Color(0xff006fa8);

class _WalletLinks extends StatelessWidget {
  const _WalletLinks({required this.local});
  final bool local;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final stacked = MediaQuery.sizeOf(context).width <
        MediaQuery.textScalerOf(context).scale(338);
    Widget link(bool earn) {
      final color = earn ? const Color(0xff80e441) : const Color(0xff55d0ff);
      final label = earn ? 'Pulsuz qazan' : 'Almaz paketləri';
      final caption = earn
          ? (local ? 'Tapşırıqlar' : 'Tapşırıqlar və promo kod')
          : (local ? 'Demo alış' : 'Qiymətlərə bax');
      final art = TweenAnimationBuilder<double>(
        duration: Duration(
            milliseconds: reduce
                ? 0
                : earn
                    ? 810
                    : 620),
        tween: Tween(begin: .6, end: 1),
        curve: Curves.easeOutBack,
        builder: (_, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: earn
            ? const AppSvgIcon(AppIconAssets.iziGoal, size: 44)
            : const Treasure(DemoCredit.pouch, width: 56),
      );
      final copy = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment:
              stacked ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          children: [
            Text(label,
                textAlign: stacked ? TextAlign.left : TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(caption,
                textAlign: stacked ? TextAlign.left : TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: color)),
          ]);
      final border = BorderRadius.circular(AppRadius.lg);
      final edge = Color.alphaBlend(color.withValues(alpha: .35), p.surface);
      return DecoratedBox(
        decoration: BoxDecoration(
            borderRadius: border,
            boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 3))]),
        child: Material(
          color: Color.alphaBlend(color.withValues(alpha: .08), p.surface),
          shape: RoundedRectangleBorder(
              borderRadius: border,
              side: BorderSide(width: 1.5, color: edge)),
          child: InkWell(
            borderRadius: border,
            enableFeedback: false,
            onTap: () {
              AppHaptics.tap();
              Sfx.tap();
              showDiamondSheet(context, startFree: earn);
            },
            child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
                child: stacked
                    ? Row(children: [
                        SizedBox(width: 64, child: Center(child: art)),
                        const SizedBox(width: 8),
                        Expanded(child: copy),
                        Icon(PhosphorIconsBold.caretRight,
                            color: color, size: 18),
                        const SizedBox(width: 6)
                      ])
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                            SizedBox(height: 46, child: Center(child: art)),
                            const SizedBox(height: 6),
                            copy
                          ])),
          ),
        ),
      );
    }

    if (stacked) {
      return Column(
          children: [link(false), const SizedBox(height: 14), link(true)]);
    }
    return IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(child: link(false)),
      const SizedBox(width: 12),
      Expanded(child: link(true))
    ]));
  }
}

class _ShopBalance extends StatelessWidget {
  const _ShopBalance(this.rewards, this.balance);
  final RewardRepository rewards;
  final int balance;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final hasWalletSheet =
        rewards is LocalRewardRepository || rewards is ApiRewardRepository;
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .32),
        child: Semantics(
          label:
              '$balance almaz${hasWalletSheet ? '. Almaz paketlərini aç' : ''}',
          button: hasWalletSheet,
          child: TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 38),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              shape: const StadiumBorder(),
              backgroundColor: _blue(p).withValues(alpha: .10),
              foregroundColor: _blue(p),
            ),
            onPressed: hasWalletSheet ? () => showDiamondSheet(context) : null,
            child: ExcludeSemantics(
                child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                DiamondCount(
                  balance,
                  wallet: rewards,
                  iconSize: 22,
                  style: text.labelLarge?.copyWith(
                    fontSize: AppFontSize.md,
                    fontWeight: FontWeight.w600,
                    color: _blue(p),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (hasWalletSheet) ...[
                  const SizedBox(width: 5),
                  Icon(PhosphorIconsFill.plusCircle,
                      color: _blue(p), size: 18),
                ],
              ]),
            )),
          ),
        ),
      ),
    );
  }
}

class _EnergyRow extends StatelessWidget {
  const _EnergyRow(this.cost);
  final int cost;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    return ListenableBuilder(
      listenable: deps.energy,
      builder: (context, _) {
        final state = deps.energy.state;
        final bonus =
            (state.max - state.current).clamp(0, EnergyController.bonusStep);
        final status = state.isFull
            ? 'Tam doludur'
            : state.hasFreeClaim
                ? '+$bonus pulsuz'
                : 'Tam doldur';
        return _ShopRow(
          key: const Key('shop_energy_refill_card'),
          art: EnergyBatteryIcon(
              width: 44,
              height: 29,
              fraction: state.fraction,
              fillColor: EnergyColors.pink),
          title: state.isFull ? 'Enerji' : 'Tam enerji',
          subtitle: Text('${state.current}/${state.max} · $status'),
          cost: state.isFull ? null : cost,
          onTap: () => showEnergyScreen(context),
        );
      },
    );
  }
}

enum _Boost {
  shield(
      'Seriya qoruması',
      'Bir gün məşqi buraxsan, seriyan avtomatik qorunacaq.',
      ShopItem.streakFreeze),
  xp(
      '2× XP Boost',
      '15 dəqiqə ərzində testlərdən və lentdən ikiqat XP qazan. Boost aktivdirsə, vaxtına 15 dəqiqə əlavə olunacaq.',
      ShopItem.xpBoost),
  hint(
      'İpucu', 'Çətin sualda həllə haradan başlamağı göstərir.', ShopItem.hint);

  const _Boost(this.title, this.description, this.product);
  final ShopItem product;
  final String title;
  final String description;

  Widget art(double size) => switch (this) {
        _Boost.shield => StreakFreezeDropIcon(
            size: size * .84,
            child: AppSvgIcon(AppIconAssets.streakFlame, size: size * .5)),
        _Boost.xp =>
          AppSvgIcon('assets/images/demo_xp_flask.svg', size: size * .92),
        _Boost.hint => AppSvgIcon(AppIconAssets.hintBulb, size: size * .9),
      };
}

class _BoostRow extends StatefulWidget {
  const _BoostRow(this.item, this.rewards, this.wallet);
  final ShopRewardRepository rewards;
  final RewardState wallet;
  final _Boost item;

  @override
  State<_BoostRow> createState() => _BoostRowState();
}

class _BoostRowState extends State<_BoostRow> {
  bool _pending = false;

  Future<void> _buy(ShopItem product) async {
    if (_pending) return;
    _pending = true;
    try {
      if (!await showShopPurchase(context, product) ||
          !mounted ||
          ModalRoute.isCurrentOf(context) == false) {
        return;
      }
      await _celebratePurchase(context, widget.item, widget.rewards.state);
    } finally {
      _pending = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = widget.rewards;
    final item = widget.item;
    final wallet = widget.wallet;
    final product = item.product;
    return _ShopRow(
      title: item.title,
      art: item.art(46),
      subtitle: switch (product) {
        ShopItem.streakFreeze => Text('Ehtiyatda · ${wallet.freezeCount}'),
        ShopItem.hint => Text('Ehtiyatda · ${wallet.hintCount}'),
        ShopItem.xpBoost => FittedBox(
            fit: BoxFit.scaleDown,
            child: XpBoostBadge(wallet,
                inactive: const Text('15 dəqiqəlik ikiqat XP'))),
      },
      cost: shop.itemCost(product),
      onTap: () => _buy(product),
    );
  }
}

Future<void> _celebratePurchase(
    BuildContext context, _Boost item, RewardState wallet) {
  AppHaptics.success();
  Sfx.xpGain.play();
  final reduce = MediaQuery.disableAnimationsOf(context);
  final detail = switch (item) {
    _Boost.hint => '+1 · Ehtiyatda ${wallet.hintCount}',
    _Boost.shield => '+1 · Ehtiyatda ${wallet.freezeCount}',
    _Boost.xp => '+15 dəqiqə ikiqat XP',
  };
  return showDialog<void>(
    context: context,
    builder: (context) {
      final text = Theme.of(context).textTheme;
      final route = ModalRoute.of(context)!;
      return Dialog(
        backgroundColor: context.palette.canvas,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: () => Navigator.pop(context),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 1900),
                tween: Tween(begin: 0, end: 1),
                onEnd: () {
                  if (route.isCurrent) {
                    Navigator.pop(context);
                  } else if (route.isActive) {
                    Navigator.of(context).removeRoute(route);
                  }
                },
                builder: (_, t, child) => Stack(
                  alignment: Alignment.center,
                  children: [
                    if (!reduce)
                      RewardAnimation(
                          item == _Boost.shield
                              ? RewardMotion.streakFreeze
                              : RewardMotion.burst,
                          size: 170,
                          controller:
                              AlwaysStoppedAnimation((t * 1.6).clamp(0, 1))),
                    Transform.translate(
                      offset: Offset(
                          0, reduce ? 0 : -6 * math.sin(t * 4 * math.pi)),
                      child: Transform.scale(
                        scale: reduce
                            ? 1
                            : Curves.easeOutBack
                                .transform((t * 3.6).clamp(0, 1)),
                        child: CustomPaint(
                          painter: reduce
                              ? null
                              : RewardFlare(
                                  t,
                                  item == _Boost.xp
                                      ? const Color(0xffb878ff)
                                      : context.palette.warning),
                          child: child,
                        ),
                      ),
                    )
                  ],
                ),
                child: SizedBox.square(
                    dimension: 140,
                    child: Stack(alignment: Alignment.center, children: [
                      item.art(96),
                      const Positioned(
                          right: 10,
                          bottom: 14,
                          child: AppSvgIcon(AppIconAssets.statusCorrect,
                              size: 36)),
                    ])),
              ),
              Text('${item.title} alındı!',
                  textAlign: TextAlign.center,
                  style: text.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(detail,
                  textAlign: TextAlign.center,
                  style: text.titleMedium
                      ?.copyWith(color: _blue(context.palette))),
            ]),
          ),
        ),
      );
    },
  );
}

class _ShopRow extends StatefulWidget {
  const _ShopRow(
      {super.key,
      required this.art,
      required this.title,
      required this.subtitle,
      required this.onTap,
      this.cost});

  final Widget art;
  final String title;
  final Widget subtitle;
  final int? cost;
  final VoidCallback onTap;

  @override
  State<_ShopRow> createState() => _ShopRowState();
}

class _ShopRowState extends State<_ShopRow> {
  bool pressed = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final cost = widget.cost;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final action = cost == null
        ? Icon(PhosphorIconsBold.caretRight, color: p.muted, size: 20)
        : Semantics(
            label: '$cost almaz',
            excludeSemantics: true,
            child: AnimatedContainer(
              duration:
                  reduce ? Duration.zero : const Duration(milliseconds: 80),
              constraints: const BoxConstraints(minWidth: 72, minHeight: 38),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              margin: EdgeInsets.only(
                  top: pressed ? 3 : 0, bottom: pressed ? 0 : 3),
              decoration: BoxDecoration(
                color: _blue(p).withValues(alpha: .08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: _blue(p).withValues(alpha: .32), width: 1.5),
                boxShadow: [
                  BoxShadow(
                      color: _blue(p).withValues(alpha: .18),
                      offset: Offset(0, pressed ? 0 : 3))
                ],
              ),
              child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const AppSvgIcon(AppIconAssets.diamond, size: 20),
                    const SizedBox(width: 5),
                    Text(
                      '$cost',
                      style: text.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: _blue(p),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ]),
            ),
          );
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        enableFeedback: false,
        onHighlightChanged: (value) => setState(() => pressed = value),
        onTap: () {
          AppHaptics.tap();
          Sfx.tap();
          widget.onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
          child: LayoutBuilder(builder: (context, size) {
            final stacked = cost != null &&
                size.maxWidth < MediaQuery.textScalerOf(context).scale(250);
            return Row(children: [
              AnimatedScale(
                  scale: pressed && !reduce ? .88 : 1,
                  duration: reduce
                      ? Duration.zero
                      : const Duration(milliseconds: 140),
                  child: SizedBox.square(
                      dimension: 46,
                      child:
                          FittedBox(fit: BoxFit.scaleDown, child: widget.art))),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(widget.title, style: text.titleMedium),
                    const SizedBox(height: 3),
                    DefaultTextStyle(
                      style: text.bodyMedium!.copyWith(color: p.muted),
                      child: widget.subtitle,
                    ),
                    if (stacked) ...[const SizedBox(height: 10), action],
                  ])),
              if (!stacked) ...[const SizedBox(width: 8), action],
            ]);
          }),
        ),
      ),
    );
  }
}

Future<bool> showShopPurchase(BuildContext context, ShopItem product,
    {bool useImmediately = false}) async {
  final deps = AppScope.of(context);
  final rewards = deps.rewards;
  if (rewards is! ShopRewardRepository) return false;
  final account = deps.authRepository.currentUser?.accountKey;
  final item = _Boost.values.firstWhere((item) => item.product == product);
  final cost = rewards.itemCost(product);
  if (rewards.state.balance < cost) {
    await showDiamondSheet(context, cost: cost);
    if (!context.mounted ||
        account != deps.authRepository.currentUser?.accountKey ||
        rewards.state.balance < cost) {
      return false;
    }
  }
  final confirmed = await _details(context,
      title: item.title,
      art: item.art(92),
      description: [
        item.description,
        if (product == ShopItem.streakFreeze)
          'Bir günü artıq buraxmısansa, bu gün tam test bitir. Sonra seriyanı ${rewards.repairCost} almaza bərpa edə bilərsən.',
        if (useImmediately) 'Aldığın ipucu bu sualda dərhal açılacaq.',
      ].join('\n\n'),
      cost: cost);
  if (!context.mounted ||
      confirmed != true ||
      deps.authRepository.currentUser?.accountKey != account) {
    return false;
  }
  try {
    final bought = await rewards.purchase(product);
    if (context.mounted && !bought) {
      showIziNotice(context, 'Almazın çatmır.');
    }
    return bought;
  } catch (_) {
    if (context.mounted) {
      showIziNotice(context, 'Alış alınmadı. Yenidən cəhd et.');
    }
    return false;
  }
}

Future<bool?> _details(BuildContext context,
    {required String title,
    required Widget art,
    required String description,
    int? cost}) {
  final remaining =
      cost == null ? null : AppScope.of(context).rewards.state.balance - cost;
  return showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
          child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                IziCloseHeader(
                  closeButton: IziCloseButton(
                    tooltip: cost == null ? 'Bağla' : 'İmtina et',
                    onPressed: () => Navigator.maybePop(context, false),
                  ),
                  child: art,
                ),
                const SizedBox(height: 14),
                Text(title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                Text(description,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge),
                if (remaining != null) ...[
                  const SizedBox(height: 16),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    const RewardAnimation(RewardMotion.diamondSpend, size: 28),
                    const SizedBox(width: 6),
                    Flexible(
                        child: Text('Alışdan sonra $remaining almaz qalacaq',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(color: _blue(context.palette)))),
                  ]),
                ],
                if (cost != null) ...[
                  const SizedBox(height: 22),
                  TactileButton(
                      label: 'Al · $cost almaz',
                      onPressed: () {
                        if (ModalRoute.isCurrentOf(context) == true) {
                          Navigator.pop(context, true);
                        }
                      }),
                ],
              ]))));
}
