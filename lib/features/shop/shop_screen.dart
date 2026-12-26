import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/diamond_count.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_refresh_scroll_view.dart';
import 'package:hazirol_mobile/core/design_system/widgets/streak_chest.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/data/api/api_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/energy/energy_art.dart';
import 'package:hazirol_mobile/features/energy/energy_controller.dart';
import 'package:hazirol_mobile/features/energy/energy_screen.dart';
import 'package:hazirol_mobile/features/rewards/xp_boost_badge.dart';
import 'package:hazirol_mobile/features/streak/streak_art.dart';

import 'diamond_art.dart';
import 'diamond_sheet.dart';
import 'shop_banners.dart';

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final rewards = deps.rewards;
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final local = rewards is LocalRewardRepository;
    final hasWalletSheet = local || rewards is ApiRewardRepository;
    return ListenableBuilder(
      listenable: rewards,
      builder: (context, _) {
        final wallet = rewards.state;
        return Scaffold(
          backgroundColor: p.canvas,
          appBar: AppBar(
            title: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('Mağaza',
                    style: text.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w600))),
            centerTitle: true,
            actions: [
              _ShopBalance(rewards, wallet.balance),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(2),
              child: Divider(height: 2, thickness: 2, color: p.border),
            ),
          ),
          body: SafeArea(
            child: Center(
                child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: IziRefreshScrollView.single(
                onRefresh: rewards.refreshDiamonds,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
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
                      const _Heading('İnventar'),
                      for (final item in _Boost.values) ...[
                        if (item != _Boost.values.first) const _Rule(),
                        _BoostRow(item, rewards, wallet),
                      ],
                      if (rewards is EnergyRewardRepository ||
                          wallet.canRepair) ...[
                        const _Heading('Bərpa'),
                        if (wallet.canRepair)
                          _ShopRow(
                            art: const AppSvgIcon(AppIconAssets.streakFlame,
                                size: 54),
                            title: 'Seriyanı bərpa et',
                            subtitle: Text(
                                'Seriyan ${wallet.repairedStreak} gün olacaq'),
                            cost: rewards.repairCost,
                            onTap: () => showStreakChest(context, repair: true),
                          ),
                        if (rewards is EnergyRewardRepository) ...[
                          if (wallet.canRepair) const _Rule(),
                          _EnergyRow(rewards.energyRefillCost),
                        ],
                      ],
                      if (hasWalletSheet) ...[
                        const _Heading('Almazlar'),
                        _ShopRow(
                          art: const Treasure(DemoCredit.pouch, width: 64),
                          title: local
                              ? 'Almaz paketləri'
                              : 'Almaz paketləri & Promo',
                          subtitle: Text(local
                              ? 'Demo alış · Real ödəniş yoxdur'
                              : 'Canlı qiymətlər və promo kod'),
                          onTap: () => showDiamondSheet(context),
                        ),
                        const _Rule(),
                        _ShopRow(
                          art:
                              const AppSvgIcon(AppIconAssets.iziGoal, size: 54),
                          title: 'Pulsuz qazan',
                          subtitle: const Text('Tapşırıqlara bax'),
                          onTap: () =>
                              showDiamondSheet(context, startFree: true),
                        ),
                      ],
                      const SizedBox(height: 24),
                      PlusShopBanner(onTap: () => showPlusDetails(context)),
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

class _ShopBalance extends StatelessWidget {
  const _ShopBalance(this.rewards, this.balance);
  final RewardRepository rewards;
  final int balance;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final hasWalletSheet = rewards is LocalRewardRepository ||
        rewards is ApiRewardRepository;
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .32),
        child: Semantics(
          label:
              '$balance almaz${hasWalletSheet ? '. Almaz paketlərinə bax' : ''}',
          button: hasWalletSheet,
          child: TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              foregroundColor: _blue(p),
            ),
            onPressed:
                hasWalletSheet ? () => showDiamondSheet(context) : null,
            child: ExcludeSemantics(
                child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                DiamondCount(balance,
                    wallet: rewards,
                    iconSize: 26,
                    style: text.titleLarge?.copyWith(
                        color: _blue(p), fontWeight: FontWeight.w600)),
                if (hasWalletSheet) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.add_circle_rounded, color: _blue(p), size: 19),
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
          art: Transform.rotate(
              angle: -.2,
              child: EnergyBatteryIcon(
                  width: 50,
                  height: 33,
                  fraction: state.fraction,
                  fillColor: EnergyColors.pink)),
          title: state.isFull ? 'Enerji' : 'Tam enerji',
          subtitle: Text('${state.current}/${state.max} · $status'),
          cost: state.isFull ? null : cost,
          onTap: () => showEnergyScreen(context),
        );
      },
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 24, 0, 4),
          child: Text(title,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w600)),
        ),
      );
}

class _Rule extends StatelessWidget {
  const _Rule();
  @override
  Widget build(BuildContext context) =>
      Divider(height: 2, thickness: 2, color: context.palette.border);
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
      'İpucu', 'Çətin sualda həllə haradan başlamağı göstərir.', ShopItem.hint),
  time('Əlavə vaxt',
      'Vaxtlı testdə cavablarını yoxlamaq üçün əlavə vaxt verir.', null);

  const _Boost(this.title, this.description, this.product);
  final ShopItem? product;
  final String title;
  final String description;

  Widget art(double size) => switch (this) {
        _Boost.shield => StreakFreezeDropIcon(
            size: size * .82,
            child: AppSvgIcon(AppIconAssets.streakFlame, size: size * .5)),
        _Boost.xp => Transform.rotate(
            angle: .18,
            child: AppSvgIcon('assets/images/demo_xp_flask.svg', size: size)),
        _Boost.hint => Transform.rotate(
            angle: .16,
            child: AppSvgIcon(AppIconAssets.hintBulb, size: size * .94)),
        _Boost.time =>
          AppSvgIcon('assets/icons/shop_clock.svg', size: size * .92),
      };
}

class _BoostRow extends StatefulWidget {
  const _BoostRow(this.item, this.rewards, this.wallet);
  final RewardRepository rewards;
  final RewardState wallet;
  final _Boost item;

  @override
  State<_BoostRow> createState() => _BoostRowState();
}

class _BoostRowState extends State<_BoostRow> {
  Timer? _confirmation;
  bool _pending = false;

  @override
  void dispose() {
    _confirmation?.cancel();
    super.dispose();
  }

  Future<void> _buy(ShopItem product) async {
    if (_pending) return;
    _pending = true;
    try {
      if (!await showShopPurchase(context, product) || !mounted) return;
      AppHaptics.success();
      _confirmation?.cancel();
      setState(() {
        _confirmation = Timer(const Duration(milliseconds: 1600), () {
          if (mounted) setState(() => _confirmation = null);
        });
      });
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
    final available = product != null && shop is ShopRewardRepository;
    return _ShopRow(
      title: item.title,
      art: Stack(clipBehavior: Clip.none, children: [
        item.art(56),
        if (_confirmation != null)
          Positioned(
            bottom: -2,
            right: -5,
            child: Semantics(
                liveRegion: true,
                label: '${item.title} alındı!',
                child: const AppSvgIcon(AppIconAssets.statusCorrect, size: 26)),
          ),
      ]),
      subtitle: available
          ? switch (product) {
              ShopItem.streakFreeze =>
                Text('Ehtiyatda · ${wallet.freezeCount}'),
              ShopItem.hint => Text('Ehtiyatda · ${wallet.hintCount}'),
              ShopItem.xpBoost => FittedBox(
                  fit: BoxFit.scaleDown,
                  child: XpBoostBadge(wallet,
                      inactive: const Text('15 dəqiqəlik ikiqat XP'))),
            }
          : const Text('Tezliklə'),
      cost: available ? shop.itemCost(product) : null,
      onTap: available
          ? () => _buy(product)
          : () => _details(context,
              title: item.title,
              art: item.art(90),
              description: '${item.description}\n\nTezliklə mağazada olacaq.'),
    );
  }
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
        ? Icon(Icons.chevron_right_rounded, color: p.muted, size: 28)
        : Semantics(
            label: '$cost almaz',
            excludeSemantics: true,
            child: AnimatedContainer(
              duration:
                  reduce ? Duration.zero : const Duration(milliseconds: 80),
              constraints: const BoxConstraints(minWidth: 80, minHeight: 42),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              margin: EdgeInsets.only(
                  top: pressed ? 3 : 0, bottom: pressed ? 0 : 3),
              decoration: BoxDecoration(
                color: p.canvas,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.border, width: 2),
                boxShadow: [
                  BoxShadow(color: p.border, offset: Offset(0, pressed ? 0 : 3))
                ],
              ),
              child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const AppSvgIcon(AppIconAssets.diamond, size: 23),
                    const SizedBox(width: 5),
                    Text('$cost',
                        style: text.titleLarge?.copyWith(
                            color: _blue(p), fontWeight: FontWeight.w600)),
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
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: LayoutBuilder(builder: (context, size) {
            final stacked = cost != null &&
                size.maxWidth < MediaQuery.textScalerOf(context).scale(280);
            return Row(children: [
              SizedBox(width: 60, child: Center(child: widget.art)),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(widget.title,
                        style: text.titleLarge?.copyWith(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            height: 1.2)),
                    const SizedBox(height: 5),
                    DefaultTextStyle(
                      style: text.bodyMedium!.copyWith(
                          color: p.muted,
                          height: 1.28,
                          fontWeight: FontWeight.w500),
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

void showPlusDetails(BuildContext context) {
  final extras = AppScope.of(context).extrasRepository;
  if (extras == null) {
    _details(context,
        title: 'İzi Plus',
        art: const AppSvgIcon(AppIconAssets.crown, size: 90),
        description:
            'İstədiyin qədər test həll et və çətin sualların izahlarına bax. Abunəlik tezliklə əlçatan olacaq.');
    return;
  }
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => FutureBuilder<List<Map<String, dynamic>?>>(
      future: Future.wait([
        extras.fetchStorefront().catchError((Object _) => null),
        extras.fetchSubscription().catchError((Object _) => null),
      ]),
      builder: (ctx, snap) {
        final text = Theme.of(ctx).textTheme;
        final p = ctx.palette;
        final storefront = snap.data?.firstOrNull;
        final sub = snap.data?.elementAtOrNull(1);
        final currency = storefront?['currency']?.toString() ?? 'AZN';
        final rawPlans = storefront?['subscriptions'];
        final plans = rawPlans is List
            ? rawPlans.whereType<Map>().toList(growable: false)
            : const <Map>[];
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const IziCloseHeader(
                  child: AppSvgIcon(AppIconAssets.crown, size: 80),
                ),
                const SizedBox(height: 12),
                Text('İzi Plus',
                    textAlign: TextAlign.center, style: text.headlineSmall),
                const SizedBox(height: 8),
                if (sub != null && sub['status'] != null)
                  Text(
                    'Hazırkı plan: ${sub['tier'] ?? 'FREE'} (${sub['status']})',
                    textAlign: TextAlign.center,
                    style: text.labelLarge?.copyWith(color: p.primary),
                  ),
                const SizedBox(height: 12),
                if (snap.connectionState == ConnectionState.waiting)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (plans.isEmpty)
                  Text(
                    'İstədiyin qədər test həll et və ətraflı izahlara bax. Plan qiymətləri mağazadan yüklənmədi.',
                    textAlign: TextAlign.center,
                    style: text.bodyLarge,
                  )
                else ...[
                  for (final plan in plans)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: p.surfaceElevated,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: plan['bestValue'] == true
                              ? p.primary
                              : p.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${plan['tier'] ?? ''} · ${plan['period'] ?? ''}',
                                  style: text.titleMedium,
                                ),
                                if (plan['savingPct'] != null &&
                                    (plan['savingPct'] as num) > 0)
                                  Text(
                                    '${plan['savingPct']}% qənaət',
                                    style: text.bodySmall
                                        ?.copyWith(color: p.success),
                                  ),
                              ],
                            ),
                          ),
                          Text(
                            '${plan['price'] ?? '-'} $currency',
                            style:
                                text.titleMedium?.copyWith(color: p.primary),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    'Abunəlik alışı App Store / Google Play In-App Purchase SDK qoşulduqda aktivləşəcək.',
                    textAlign: TextAlign.center,
                    style: text.bodySmall?.copyWith(color: p.muted),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    ),
  );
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
                    const AppSvgIcon(AppIconAssets.diamond, size: 22),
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
