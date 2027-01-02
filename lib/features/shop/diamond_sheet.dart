import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_reveal.dart';
import 'package:hazirol_mobile/core/network/json_read.dart';
import 'package:hazirol_mobile/data/api/api_energy_controller.dart';
import 'package:hazirol_mobile/features/energy/pro_purchase_coordinator.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_panel_skeletons.dart';
import 'package:flutter/services.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/diamond_count.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_press.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'diamond_art.dart';
import 'shop_banners.dart';

part 'diamond_checkout.dart';
part 'promo_sheet.dart';

const _cyan = Color(0xff18b4fa);
const _navy = Color(0xff075b96);
const _mint = Color(0xff85ee36);
const _white = Colors.white;

TextStyle _type(double size, Color color,
        {FontWeight weight = FontWeight.w700}) =>
    TextStyle(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: 1.17,
        fontFamilyFallback: const ['SF Pro Rounded', 'Roboto']);

Future<void> showDiamondSheet(BuildContext context,
    {int cost = 0, bool startFree = false}) async {
  final deps = AppScope.of(context);
  final wallet = deps.rewards;
  final account = deps.authRepository.currentUser?.accountKey;
  if (wallet is! GoalRewardRepository ||
      (wallet is! LocalRewardRepository && wallet is! ApiRewardRepository)) {
    return;
  }
  final reduce = MediaQuery.disableAnimationsOf(context);
  await Navigator.of(context, rootNavigator: true).push<void>(
    PageRouteBuilder<void>(
      settings: const RouteSettings(name: '/diamonds'),
      fullscreenDialog: true,
      transitionDuration:
          reduce ? Duration.zero : const Duration(milliseconds: 350),
      reverseTransitionDuration:
          reduce ? Duration.zero : const Duration(milliseconds: 260),
      pageBuilder: (_, __, ___) => _Wallet(wallet, cost, account, startFree),
      transitionsBuilder: (_, animation, __, child) => SlideTransition(
        position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
          CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutQuart,
            reverseCurve: Curves.easeInCubic,
          ),
        ),
        child: child,
      ),
    ),
  );
}

/// Prices and amounts in the live catalog always come from the storefront.
/// Only locally constructed offers carry a credit that can be simulated.
class _Offer {
  const _Offer(
    this.amount,
    this.title,
    this.price,
    this.currency, [
    this.demo,
    this.code,
    this.storeProductIds = const {},
  ]);

  factory _Offer.local(DemoCredit credit) => _Offer(credit.amount, credit.title,
      double.tryParse(credit.price ?? ''), '₼', credit);

  final int amount;
  final String title;
  final double? price;
  final String currency;
  final DemoCredit? demo;
  final String? code;
  final Map<String, String> storeProductIds;

  String? storeProductIdFor(String store) {
    final id = storeProductIds[store]?.trim();
    return (id == null || id.isEmpty) ? null : id;
  }

  DemoCredit get art => DemoCredit.suggest(amount);
  String get total => '${price!.toStringAsFixed(2)} $currency';
  String get perHundred =>
      '100 almaz ≈ ${(price! * 100 / amount).toStringAsFixed(2)} $currency';

  static List<_Offer> parse(Map<String, dynamic>? data) {
    final raw = data?['diamonds'];
    if (raw is! List) return [];
    final currency = data?['currency']?.toString() ?? 'AZN';
    final packs = <_Offer>[];
    for (final item in raw.whereType<Map>()) {
      final amount = int.tryParse('${item['diamonds']}');
      final price = double.tryParse('${item['price']}');
      if (amount == null ||
          amount <= 0 ||
          price == null ||
          !price.isFinite ||
          price <= 0) {
        continue;
      }
      final title = item['title']?.toString().trim() ?? '';
      final rawIds = jMap(item['storeProductIds']);
      final storeIds = <String, String>{
        if (rawIds != null)
          for (final entry in rawIds.entries)
            if (entry.value != null && entry.value.toString().trim().isNotEmpty)
              entry.key.toUpperCase(): entry.value.toString().trim(),
      };
      packs.add(_Offer(
        amount,
        title.isEmpty ? 'Almaz paketi' : title,
        price,
        currency,
        null,
        jStr(item['code']),
        storeIds,
      ));
    }
    return packs..sort((a, b) => a.amount.compareTo(b.amount));
  }
}

class _Wallet extends StatefulWidget {
  const _Wallet(this.wallet, this.cost, this.account, this.startFree);
  final bool startFree;
  final String? account;
  final GoalRewardRepository wallet;
  final int cost;
  @override
  State<_Wallet> createState() => _WalletState();
}

enum _WalletAction { daily, goal, checkout }

class _WalletState extends State<_Wallet> {
  GoalRewardRepository get wallet => widget.wallet;
  bool get local => wallet is LocalRewardRepository;
  late bool free = widget.startFree || widget.cost > wallet.state.balance;
  _WalletAction? _pending;
  bool get busy => _pending != null;
  bool loading = false;
  bool loadFailed = false;
  List<_Offer> packs = [];
  _Offer? selection, checkout, bestValue;
  int earned = 0;
  String? error;
  String get _store =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'APPLE' : 'GOOGLE';
  ProPurchaseCoordinator? _purchases;
  int _lastSeenRevision = 0;

  @override
  void initState() {
    super.initState();
    if (local) {
      _setPacks(DemoCredit.packs.map(_Offer.local).toList());
    } else {
      loading = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _purchases = AppScope.of(context).proPurchases;
        _lastSeenRevision = _purchases?.purchaseRevision ?? 0;
        _purchases?.addListener(_onPurchaseUpdate);
        _loadStorefront();
      });
    }
  }

  @override
  void dispose() {
    _purchases?.removeListener(_onPurchaseUpdate);
    super.dispose();
  }

  void _onPurchaseUpdate() {
    final coordinator = _purchases;
    if (!mounted || coordinator == null) return;
    if (coordinator.purchaseRevision == _lastSeenRevision) return;
    _lastSeenRevision = coordinator.purchaseRevision;
    final activeOffer = checkout;
    final productId = activeOffer?.storeProductIdFor(_store);
    if (productId != null &&
        coordinator.lastVerifiedProductId == productId &&
        coordinator.lastError == null) {
      setState(() {
        _pending = null;
        earned = coordinator.lastVerifiedDiamonds > 0
            ? coordinator.lastVerifiedDiamonds
            : (activeOffer?.amount ?? 0);
        error = null;
      });
      return;
    }
    if (_pending == _WalletAction.checkout && coordinator.lastError != null) {
      setState(() {
        _pending = null;
        error = coordinator.lastError;
      });
    }
  }

  void _setPacks(List<_Offer> offers) {
    packs = offers;
    selection = packs
            .where(
                (offer) => offer.amount >= widget.cost - wallet.state.balance)
            .firstOrNull ??
        packs.lastOrNull;
    bestValue = packs
        .where((offer) =>
            packs.length > 1 &&
            packs.every(
              (other) =>
                  offer == other ||
                  offer.price! * other.amount < other.price! * offer.amount,
            ))
        .firstOrNull;
  }

  Future<void> _loadStorefront() async {
    final extras = AppScope.of(context).extrasRepository;
    setState(() {
      loading = true;
      loadFailed = false;
    });
    try {
      final data = await extras?.fetchStorefront();
      if (!mounted) return;
      _setPacks(_Offer.parse(data));
      loadFailed = data == null;
    } catch (_) {
      loadFailed = true;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _changeTab(bool earn) {
    if (busy || free == earn) return;
    FocusScope.of(context).unfocus();
    setState(() {
      free = earn;
      checkout = null;
      error = null;
    });
  }

  Future<void> _openPromo() async {
    final deps = AppScope.of(context);
    if (busy || !_sameAccount(deps)) return;
    final amount = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: false,
      isDismissible: false,
      backgroundColor: context.palette.canvas,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _PromoSheet(deps: deps, account: widget.account),
    );
    if (_sameAccount(deps) && amount != null && amount > 0) {
      setState(() => earned = amount);
    }
  }

  void _review(_Offer? offer) {
    if (busy) return;
    setState(() {
      checkout = offer;
      error = null;
    });
  }

  bool _sameAccount(AppDependencies deps) {
    if (!mounted) return false;
    if (deps.authRepository.currentUser?.accountKey == widget.account) {
      return true;
    }
    if (ModalRoute.isCurrentOf(context) == true) Navigator.pop(context);
    return false;
  }

  Future<void> _buyLivePack(_Offer offer) async {
    final productId = offer.storeProductIdFor(_store);
    if (busy || earned > 0 || productId == null) return;
    final deps = AppScope.of(context);
    if (!_sameAccount(deps)) return;
    setState(() {
      _pending = _WalletAction.checkout;
      error = null;
    });
    try {
      final iap = InAppPurchase.instance;
      if (!await iap.isAvailable()) {
        if (mounted) {
          setState(() {
            _pending = null;
            error = 'Mağaza hazırda əlçatan deyil.';
          });
        }
        return;
      }
      final details = await iap.queryProductDetails({productId});
      if (!_sameAccount(deps)) return;
      final product = details.productDetails
          .where((p) => p.id == productId)
          .firstOrNull;
      if (product == null) {
        setState(() {
          _pending = null;
          error = 'Bu paket mağazada tapılmadı.';
        });
        return;
      }
      final started = await iap.buyConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
        autoConsume: false,
      );
      if (!started && mounted) {
        setState(() {
          _pending = null;
          error = 'Alış başlana bilmədi. Yenidən cəhd et.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _pending = null;
          error = 'Alış başlana bilmədi. Yenidən cəhd et.';
        });
      }
    }
  }

  Future<void> _collect(_WalletAction action) async {
    final goal = action == _WalletAction.goal;
    if (busy || earned > 0) return;
    final deps = AppScope.of(context);
    if (!_sameAccount(deps)) return;
    final offer = checkout;
    final repo = wallet;
    if (offer != null && offer.demo == null && !local) {
      await _buyLivePack(offer);
      return;
    }
    if (offer != null &&
        (offer.demo == null || repo is! LocalRewardRepository)) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _pending = action;
      error = null;
    });
    try {
      final amount = offer != null && repo is LocalRewardRepository
          ? await repo.simulateCredit(offer.demo!)
          : goal
              ? await repo.claimGoal(
                  day: repo.state.day,
                  dailySolved: deps.progressRepository.getDailySolvedCount)
              : await repo.claim(null);
      if (!_sameAccount(deps)) return;
      if (amount > 0) {
        earned = amount;
      } else {
        checkout = null;
        error = 'Mükafat artıq alınıb.';
      }
    } on ApiException catch (e) {
      error = e.message;
      checkout = null;
    } catch (_) {
      checkout = null;
      error = 'Alınmadı. Yenidən cəhd et.';
    } finally {
      if (mounted) setState(() => _pending = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return PopScope(
        canPop: (checkout == null || earned > 0) && !busy,
        onPopInvokedWithResult: (popped, _) {
          if (!popped && !busy) _review(null);
        },
        child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light,
            child: Scaffold(
                backgroundColor: p.canvas,
                resizeToAvoidBottomInset: false,
                body: ListenableBuilder(
                    listenable: wallet,
                    builder: (context, _) {
                      if (earned > 0) {
                        return _Prize(
                            wallet: wallet,
                            art: checkout?.art ?? DemoCredit.suggest(earned),
                            amount: earned,
                            returnAfter: widget.cost > 0 &&
                                wallet.state.balance >= widget.cost);
                      }
                      return Stack(fit: StackFit.expand, children: [
                        ExcludeFocus(
                            excluding: checkout != null,
                            child: ExcludeSemantics(
                                excluding: checkout != null,
                                child: IgnorePointer(
                                    ignoring: busy || checkout != null,
                                    child: _catalog(context)))),
                        if (checkout != null)
                          _Checkout(
                              key: ValueKey(checkout),
                              credit: checkout!,
                              balance: wallet.state.balance,
                              busy: busy,
                              onConfirm: local
                                  ? () => _collect(_WalletAction.checkout)
                                  : checkout!.storeProductIdFor(_store) != null
                                      ? () => _collect(_WalletAction.checkout)
                                      : () => _changeTab(true),
                              onCancel: () => _review(null)),
                      ]);
                    }))));
  }

  Widget _catalog(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.palette;
    final missing = widget.cost - wallet.state.balance;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final chosen = selection;
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: LayoutBuilder(builder: (context, size) {
            final h = size.maxHeight;
            final short = h < 620;
            final landscape = h < 460;
            final tiny = h < 360;
            final tabs = _Tabs(free: free, local: local, onChanged: _changeTab);
            return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (landscape)
                    Row(children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: IziCloseButton(color: p.muted),
                      ),
                      Expanded(child: tabs),
                    ])
                  else ...[
                    SizedBox(
                      height: short ? 48 : 56,
                      child: const ShopHeader('Almazlar'),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(16, short ? 4 : 12, 16, 4),
                      child: ShopBanner(
                        height: short ? 88 : (h * .17).clamp(108.0, 144.0),
                        title: missing > 0
                            ? '$missing almaz çatmır'
                            : 'Balansım',
                        value: DiamondCount(wallet.state.balance,
                            wallet: wallet,
                            iconSize: 32,
                            style:
                                text.headlineMedium?.copyWith(color: _white)),
                        celebrating: free,
                        prize: free
                            ? null
                            : AnimatedSwitcher(
                                duration:
                                    Duration(milliseconds: reduce ? 0 : 220),
                                child: Treasure(
                                    chosen?.art ?? DemoCredit.handful,
                                    key: ValueKey(chosen),
                                    width: 72)),
                        detail: free || chosen == null
                            ? null
                            : AnimatedSwitcher(
                                duration:
                                    Duration(milliseconds: reduce ? 0 : 180),
                                child: Text(
                                    'Alışdan sonra ${wallet.state.balance + chosen.amount}',
                                    key: ValueKey(chosen),
                                    style: text.compactValue.copyWith(
                                        color: const Color(0xffd2f5ff)))),
                      ),
                    ),
                    tabs,
                  ],
                  Expanded(
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey(free),
                      duration: Duration(milliseconds: reduce ? 0 : 270),
                      curve: Curves.easeOutCubic,
                      tween: Tween(begin: 0, end: 1),
                      builder: (_, t, child) => Opacity(
                          opacity: t,
                          child: Transform.translate(
                              offset: Offset((free ? 24 : -24) * (1 - t), 0),
                              child: child)),
                      child: free
                          ? ListView(
                              key: const PageStorageKey('diamond-tasks'),
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                              children: _tasks(context))
                          : Padding(
                              padding: EdgeInsets.fromLTRB(
                                  16, short ? 10 : 16, 16, 0),
                              child: _offers(context)),
                    ),
                  ),
                  if (error != null)
                    Semantics(
                        liveRegion: true,
                        child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(error!,
                                textAlign: TextAlign.center,
                                style: text.bodyMedium
                                    ?.copyWith(color: p.error)))),
                  if (!free && chosen != null)
                    Padding(
                      padding: EdgeInsets.fromLTRB(16, 6, 16, short ? 8 : 14),
                      child: Column(children: [
                        if (!short &&
                            MediaQuery.textScalerOf(context).scale(14) <
                                19) ...[
                          AnimatedSwitcher(
                              duration:
                                  Duration(milliseconds: reduce ? 0 : 180),
                              child: Text(chosen.perHundred,
                                  key: ValueKey(chosen),
                                  style: text.compactValue
                                      .copyWith(color: _accent(p)))),
                          const SizedBox(height: 4),
                        ],
                        if (!tiny && local)
                          FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('Demo alış · Real ödəniş yoxdur',
                                  style: text.bodySmall
                                      ?.copyWith(color: p.muted))),
                        const SizedBox(height: 9),
                        _Action(
                            gold: true,
                            label: local
                                ? '${chosen.amount} almaz al · ${chosen.total}'
                                : chosen.storeProductIdFor(_store) != null
                                    ? 'Al · ${chosen.total}'
                                    : 'Paketə bax · ${chosen.total}',
                            onTap: () => _review(chosen)),
                      ]),
                    ),
                ]);
          }),
        ),
      ),
    );
  }

  Widget _offers(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      if (loading || packs.isEmpty) {
        return FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
                width: box.maxWidth,
                child: loading
                    ? const IziDiamondPacksSkeleton()
                    : Column(mainAxisSize: MainAxisSize.min, children: [
                        const Treasure(DemoCredit.handful, width: 102),
                        Text(
                            loadFailed
                                ? 'Paketlər yüklənmədi.'
                                : 'Hazırda aktiv paket yoxdur.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.listTitle),
                        const SizedBox(height: 16),
                        TactileButton(
                            label: 'Yenidən yoxla', onPressed: _loadStorefront),
                        TextButton(
                            onPressed: () => _changeTab(true),
                            child: const Text('Mükafatlara bax')),
                      ])));
      }
      Widget offer(_Offer pack) => _PackRow(
          pack: pack,
          selected: selection == pack,
          bestValue: pack == bestValue,
          onTap: () => setState(() => selection = pack));

      // Larger remote catalogs need a scrollable list to keep the tap targets usable.
      if (packs.length > 5 && box.maxHeight / packs.length < 68) {
        return ListView.builder(
          key: const PageStorageKey('diamond-packs'),
          padding: EdgeInsets.zero,
          itemCount: packs.length,
          itemExtent: 88,
          itemBuilder: (context, i) => offer(packs[i]),
        );
      }
      final columns =
          box.maxWidth >= 450 && box.maxHeight / packs.length < 60 ? 2 : 1;
      final rows = (packs.length / columns).ceil();
      final showLabel = box.maxHeight >= rows * 76 + 40 &&
          MediaQuery.textScalerOf(context).scale(15) <= 19 &&
          columns == 1;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (showLabel)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
            child: Semantics(
                header: true,
                child: Text('Paket seç',
                    style: Theme.of(context).textTheme.sectionLabel)),
          ),
        Expanded(child: LayoutBuilder(builder: (context, space) {
          final height = math.min(112.0, space.maxHeight / rows);
          return Wrap(spacing: 10, children: [
            for (final pack in packs)
              SizedBox(
                width: (space.maxWidth - 10 * (columns - 1)) / columns,
                height: height,
                child: offer(pack),
              ),
          ]);
        })),
      ]);
    });
  }

  List<Widget> _tasks(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final deps = AppScope.of(context), s = wallet.state;
    final repo = wallet;
    final goal = s
        .goalFor(deps.authRepository.currentUser?.dailyGoalQuestions ?? 10)
        .clamp(1, 200);
    final solved = deps.progressRepository.getDailySolvedCount();
    final claimed = (s.dailyClaimed ? 1 : 0) + (s.goalClaimed ? 1 : 0);
    return [
      ShopSection('Gündəlik mükafatlar',
          trailing: Text('$claimed / 2',
              style: text.compactValue.copyWith(
                  color: claimed == 2
                      ? context.palette.success
                      : context.palette.muted))),
      ShopGroup(children: [
        _Task(
            'Gündəlik sandıq',
            s.dailyClaimed ? 'Alındı' : 'Mükafatını götür',
            wallet.amount(null),
            const AppSvgIcon(AppIconAssets.iziDailyChest, size: 52),
            claimed: s.dailyClaimed,
            loading: _pending == _WalletAction.daily,
            onTap: s.dailyClaimed ? null : () => _collect(_WalletAction.daily)),
        _Task(
            'Gündəlik hədəf',
            s.goalClaimed
                ? 'Alındı'
                : '$solved / $goal sual${local ? ' · 15 dəq. ikiqat XP' : ''}',
            repo is ApiRewardRepository
                ? repo.goalChestAmount
                : LocalRewardRepository.dailyDiamonds,
            const AppSvgIcon(AppIconAssets.iziGoal, size: 48),
            progress: s.goalClaimed ? null : (solved / goal).clamp(0, 1),
            claimed: s.goalClaimed,
            loading: _pending == _WalletAction.goal,
            onTap: s.goalClaimed || solved < goal
                ? null
                : () => _collect(_WalletAction.goal)),
      ]),
      if (repo is LocalRewardRepository) ...[
        const ShopSection('Digər mükafatlar'),
        ShopGroup(children: [
          for (final credit in [DemoCredit.ad, DemoCredit.invite])
            _Task(
                credit.title,
                repo.remaining(credit) == 0
                    ? 'Alındı'
                    : credit == DemoCredit.ad
                        ? 'Demo · Bu gün ${repo.remaining(credit)} dəfə qalıb'
                        : 'Demo · Bir dəfə',
                credit.amount,
                credit == DemoCredit.ad
                    ? const Icon(PhosphorIconsFill.video,
                        size: 44, color: Color(0xffa16afa))
                    : const AppSvgIcon(AppIconAssets.navProfileActive,
                        size: 48),
                claimed: repo.remaining(credit) == 0,
                onTap: repo.remaining(credit) == 0
                    ? null
                    : () => _review(_Offer.local(credit))),
          const _Task(
              'Mövzu sandığı',
              'Öyrənmə yolunda sandığı aç',
              LocalRewardRepository.topicDiamonds,
              AppSvgIcon(AppIconAssets.iziGoalChest, size: 50)),
        ]),
      ] else if (deps.extrasRepository != null) ...[
        const ShopSection('Hədiyyələr'),
        ShopGroup(children: [
          _Press(
            onTap: _openPromo,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
              child: Row(children: [
                const AppSvgIcon(AppIconAssets.iziGoalChest, size: 42),
                const SizedBox(width: 10),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text('Promo kod', style: text.listTitle),
                      const SizedBox(height: 4),
                      Text('Kodu daxil et, hədiyyəni aç',
                          style: text.listTitle.copyWith(
                              fontSize: AppFontSize.md, color: context.palette.muted)),
                    ])),
                const SizedBox(width: 8),
                Icon(PhosphorIconsBold.caretRight,
                    color: context.palette.muted, size: 20),
              ]),
            ),
          ),
        ]),
      ],
    ];
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs(
      {required this.free, required this.local, required this.onChanged});
  final bool local, free;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final active = free ? const Color(0xff85e443) : _accent(p);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Stack(alignment: Alignment.bottomCenter, children: [
        Divider(color: p.border, height: 4, thickness: 2),
        AnimatedAlign(
          duration: Duration(
              milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 210),
          curve: Curves.easeOutCubic,
          alignment: free ? Alignment.centerRight : Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: .5,
            child: Container(
                height: 4,
                decoration: BoxDecoration(
                    color: active, borderRadius: BorderRadius.circular(4))),
          ),
        ),
        Row(children: [
          for (final earn in [false, true])
            Expanded(
                child: _Press(
              selected: earn == free,
              onTap: () => onChanged(earn),
              child: Container(
                alignment: Alignment.center,
                height: 54,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(earn ? PhosphorIconsBold.gift : PhosphorIconsBold.tag,
                        size: 20, color: earn == free ? active : p.muted),
                    const SizedBox(width: 6),
                    Text(
                        earn
                            ? 'Pulsuz qazan'
                            : local
                                ? 'Almaz al'
                                : 'Qiymətlər',
                        style: Theme.of(context)
                            .textTheme
                            .listTitle
                            .copyWith(color: earn == free ? active : p.muted)),
                  ]),
                ),
              ),
            )),
        ]),
      ]),
    );
  }
}

Color _accent(AppPalette p) =>
    p.brightness == Brightness.dark ? const Color(0xff5bdbff) : _navy;

class _PackRow extends StatelessWidget {
  const _PackRow(
      {required this.pack,
      required this.selected,
      required this.bestValue,
      required this.onTap});
  final _Offer pack;
  final bool bestValue;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.palette;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final dark = p.brightness == Brightness.dark;
    final edge = selected ? _cyan : p.border;
    return LayoutBuilder(builder: (context, box) {
      final compact = box.maxHeight < 65 || box.maxWidth < 285;
      final tiny = box.maxHeight < 48;
      return Padding(
          padding: EdgeInsets.only(
              bottom: tiny
                  ? 4
                  : compact
                      ? 7
                      : 12),
          child: _Press(
              selected: selected,
              onTap: onTap,
              child: AnimatedContainer(
                  duration: Duration(milliseconds: reduce ? 0 : 150),
                  padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 12),
                  decoration: BoxDecoration(
                      color: selected
                          ? (dark
                              ? const Color(0xff103952)
                              : const Color(0xffe2f7ff))
                          : p.canvas,
                      borderRadius: BorderRadius.circular(compact ? 14 : 20),
                      border: Border.all(width: 2, color: edge),
                      boxShadow: [
                        if (selected)
                          const BoxShadow(
                              color: Color(0xff048bcf), offset: Offset(0, 3))
                      ]),
                  child: Row(children: [
                    TweenAnimationBuilder<double>(
                        key: ValueKey(selected),
                        tween:
                            Tween(begin: selected && !reduce ? 0 : 1, end: 1),
                        duration: Duration(milliseconds: reduce ? 0 : 460),
                        builder: (_, t, child) {
                          final jump = math.sin(t * math.pi);
                          return Transform.translate(
                              offset: Offset(0, -6 * jump),
                              child: Transform.rotate(
                                  angle: jump * .12,
                                  child: Transform.scale(
                                      scale: 1 + jump * .16, child: child)));
                        },
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Treasure(pack.art,
                                width: math.min(box.maxWidth < 310 ? 52 : 70,
                                    box.maxHeight * .82)))),
                    const SizedBox(width: 7),
                    Expanded(
                        flex: 5,
                        child: FittedBox(
                            alignment: Alignment.centerLeft,
                            fit: BoxFit.scaleDown,
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('${pack.amount} almaz',
                                      style: text.listTitle.copyWith(
                                          color:
                                              selected ? _accent(p) : p.ink)),
                                  if (bestValue)
                                    Container(
                                        margin: const EdgeInsets.only(top: 2),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 1),
                                        decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(7),
                                            color: const Color(0xffffdd5e)),
                                        child: Text('Ən sərfəli',
                                            style: text.labelSmall?.copyWith(
                                                color: const Color(0xff743b00),
                                                fontWeight: FontWeight.w700)))
                                  else if (!compact)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 3),
                                      child: ConstrainedBox(
                                        constraints:
                                            const BoxConstraints(maxWidth: 106),
                                        child: Text(
                                            pack.title ==
                                                        '${pack.amount} almaz' ||
                                                    pack.title == 'Almaz paketi'
                                                ? pack.art.title
                                                : pack.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: text.listTitle.copyWith(
                                                fontSize: AppFontSize.md, color: p.muted)),
                                      ),
                                    ),
                                ]))),
                    const SizedBox(width: 4),
                    Expanded(
                        flex: 4,
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(pack.total,
                                style: (compact
                                        ? text.compactValue
                                        : text.listTitle)
                                    .copyWith(
                                        color:
                                            selected ? _accent(p) : p.ink)))),
                    const SizedBox(width: 8),
                    if (!tiny)
                      AnimatedContainer(
                          duration: Duration(milliseconds: reduce ? 0 : 160),
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: selected ? _cyan : p.canvas,
                              border: Border.all(
                                  color: selected ? _cyan : p.borderStrong,
                                  width: 2)),
                          child: selected
                              ? const Icon(PhosphorIconsBold.check,
                                  size: 14, color: _white)
                              : null)
                  ]))));
    });
  }
}

class _Task extends StatelessWidget {
  const _Task(this.title, this.detail, this.amount, this.art,
      {this.claimed = false, this.loading = false, this.onTap, this.progress});
  final String title, detail;
  final int amount;
  final Widget art;
  final bool claimed;
  final bool loading;
  final double? progress;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.palette;
    final active = onTap != null;
    final reward = loading
        ? const IziSkeleton(
            label: 'Almazlar əlavə olunur',
            child: Bone(width: 58, height: 28, uniRadius: 10))
        : claimed
            ? const AppSvgIcon(AppIconAssets.statusCorrect, size: 30)
            : Container(
                padding: EdgeInsets.symmetric(
                    horizontal: active ? 12 : 6, vertical: 8),
                decoration: active
                    ? BoxDecoration(
                        color: p.primary,
                        borderRadius: BorderRadius.circular(13),
                        boxShadow: [
                            BoxShadow(
                                color: p.primaryShadow,
                                offset: const Offset(0, 3))
                          ])
                    : null,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('+$amount',
                      style: text.listTitle.copyWith(
                          color: active
                              ? AppColors.onAccent(p.primary)
                              : _accent(p))),
                  const SizedBox(width: 4),
                  const AppSvgIcon(AppIconAssets.diamond, size: 21)
                ]));
    return _Press(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 17),
        child: LayoutBuilder(builder: (context, box) {
          final stack =
              box.maxWidth < MediaQuery.textScalerOf(context).scale(255);
          final badge = FittedBox(fit: BoxFit.scaleDown, child: reward);
          return Row(children: [
            SizedBox.square(
                dimension: 42,
                child: FittedBox(fit: BoxFit.scaleDown, child: art)),
            const SizedBox(width: 10),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(title, style: text.listTitle),
                  const SizedBox(height: 4),
                  Text(detail,
                      style:
                          text.listTitle.copyWith(fontSize: AppFontSize.md, color: p.muted)),
                  if (progress != null) ...[
                    const SizedBox(height: 8),
                    Semantics(
                        value: '${(progress! * 100).round()}%',
                        child: ChunkyProgressBar(
                            value: progress!,
                            height: 10,
                            color: active ? p.success : _cyan)),
                  ],
                  if (stack) ...[const SizedBox(height: 8), badge],
                ])),
            if (!stack) ...[
              const SizedBox(width: 8),
              ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth * .31),
                  child: badge),
            ],
          ]);
        }),
      ),
    );
  }
}

class _Press extends StatefulWidget {
  const _Press({required this.onTap, required this.child, this.selected});
  final VoidCallback? onTap;
  final Widget child;
  final bool? selected;
  @override
  State<_Press> createState() => _PressState();
}

class _PressState extends State<_Press> {
  late final TactilePressController _press;
  bool down = false;
  bool focused = false;

  @override
  void initState() {
    super.initState();
    _press = TactilePressController(onChanged: _setDown);
  }

  @override
  void didUpdateWidget(covariant _Press oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onTap == null && down) {
      _press.cancel();
    }
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _setDown(bool next) {
    if (down == next) return;
    if (mounted) {
      setState(() => down = next);
    } else {
      down = next;
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.onTap != null;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final pressed = down && !reduce;
    void activate() {
      if (!active) return;
      AppHaptics.select();
      Sfx.uiButtonTap.play();
      widget.onTap!();
    }

    return Semantics(
        button: active,
        selected: widget.selected,
        inMutuallyExclusiveGroup: widget.selected != null,
        child: FocusableActionDetector(
            enabled: active,
            onShowFocusHighlight: (value) => setState(() => focused = value),
            actions: {
              ActivateIntent: CallbackAction<ActivateIntent>(
                onInvoke: (_) {
                  activate();
                  return null;
                },
              ),
            },
            child: TactilePressListener(
                controller: _press,
                enabled: active,
                child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapCancel: active ? _press.cancel : null,
                    onTap: active ? activate : null,
                    child: AnimatedContainer(
                        duration: reduce
                            ? Duration.zero
                            : const Duration(milliseconds: 85),
                        decoration: focused
                            ? BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: context.palette.primary,
                                  width: 2,
                                ),
                              )
                            : null,
                        child: AnimatedScale(
                            duration: TactilePressController.animationDuration(
                              pressed: pressed,
                              reduceMotion: reduce,
                            ),
                            scale: pressed ? .97 : 1,
                            child: Transform.translate(
                                offset: Offset(0, pressed ? 2 : 0),
                                child: widget.child)))))));
  }
}

class _PendingAction extends StatelessWidget {
  const _PendingAction();

  @override
  Widget build(BuildContext context) => const IziSkeleton(
        label: 'Gözlə',
        child: Bone(width: double.infinity, height: 56, uniRadius: 16),
      );
}

class _Action extends StatelessWidget {
  const _Action({required this.label, required this.onTap, this.gold = false});
  final bool gold;
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => _Press(
      onTap: onTap,
      child: TweenAnimationBuilder<double>(
          key: ValueKey(label),
          duration: Duration(
              milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 1050),
          tween: Tween(begin: 0, end: 1),
          builder: (_, value, child) =>
              CustomPaint(foregroundPainter: _Gloss(value), child: child),
          child: Container(
              width: double.infinity,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
              decoration: BoxDecoration(
                  color: gold ? context.palette.primary : _mint,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                        color: gold
                            ? context.palette.primaryShadow
                            : const Color(0xff43a509),
                        offset: const Offset(0, 4))
                  ]),
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: gold
                                ? AppColors.onAccent(context.palette.primary)
                                : const Color(0xff144712),
                            fontSize: TactileButton.defaultFontSize,
                            fontWeight: TactileButton.defaultFontWeight,
                            letterSpacing: TactileButton.defaultLetterSpacing,
                          ),
                      textAlign: TextAlign.center)))));
}

class _Gloss extends CustomPainter {
  const _Gloss(this.progress);
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    final t = ((progress - .3) / .7).clamp(0.0, 1.0);
    if (t == 0 || t == 1) return;
    canvas.save();
    canvas.clipRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)));
    canvas.translate((size.width + 130) * t - 65, 0);
    canvas.skew(-.48, 0);
    final light = Paint()..color = const Color(0x40ffffff);
    canvas.drawRect(Rect.fromLTWH(0, 0, 28, size.height), light);
    canvas.drawRect(Rect.fromLTWH(36, 0, 10, size.height), light);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Gloss oldDelegate) => progress != oldDelegate.progress;
}
