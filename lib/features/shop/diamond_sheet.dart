import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:flutter/services.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/diamond_count.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import 'diamond_art.dart';

part 'diamond_checkout.dart';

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
  if (wallet is! LocalRewardRepository && wallet is! ApiRewardRepository) {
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
      pageBuilder: (_, __, ___) => wallet is LocalRewardRepository
          ? _Wallet(wallet, cost, account, startFree)
          : _ApiWalletSheet(
              wallet: wallet as ApiRewardRepository,
              cost: cost,
              account: account,
              startFree: startFree,
            ),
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

class _ApiWalletSheet extends StatefulWidget {
  const _ApiWalletSheet({
    required this.wallet,
    required this.cost,
    required this.account,
    required this.startFree,
  });

  final ApiRewardRepository wallet;
  final int cost;
  final String? account;
  final bool startFree;

  @override
  State<_ApiWalletSheet> createState() => _ApiWalletSheetState();
}

class _ApiWalletSheetState extends State<_ApiWalletSheet> {
  final _promo = TextEditingController();
  Map<String, dynamic>? _storefront;
  bool _loadingStore = false;
  bool _busy = false;
  String? _message;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadStorefront());
  }

  @override
  void dispose() {
    _promo.dispose();
    super.dispose();
  }

  Future<void> _loadStorefront() async {
    final extras = AppScope.of(context).extrasRepository;
    if (extras == null) return;
    setState(() => _loadingStore = true);
    try {
      final data = await extras.fetchStorefront();
      if (!mounted) return;
      setState(() => _storefront = data);
    } catch (_) {
      // Wallet and chests remain usable offline/on error.
    } finally {
      if (mounted) setState(() => _loadingStore = false);
    }
  }

  Future<void> _claimChest({required bool goal}) async {
    if (_busy) return;
    final deps = AppScope.of(context);
    if (deps.authRepository.currentUser?.accountKey != widget.account) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _message = null;
    });
    try {
      final amount = goal
          ? await widget.wallet.claimGoal(
              day: widget.wallet.state.day,
              dailySolved: deps.progressRepository.getDailySolvedCount,
            )
          : await widget.wallet.claim(null);
      if (!mounted) return;
      setState(() {
        _message = amount > 0
            ? '+$amount almaz hesabına əlavə olundu!'
            : 'Bu mükafat artıq alınıb.';
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Alınmadı. İnterneti yoxla.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _redeemPromo() async {
    final code = _promo.text.trim();
    final extras = AppScope.of(context).extrasRepository;
    if (code.isEmpty || extras == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _message = null;
    });
    try {
      await extras.redeemPromoCode(code);
      await widget.wallet.refreshDiamonds();
      if (!mounted) return;
      _promo.clear();
      setState(() => _message = 'Promo kod tətbiq olundu!');
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Promo kod yoxlanılmadı.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: widget.wallet,
      builder: (context, _) {
        final state = widget.wallet.state;
        final deps = AppScope.of(context);
        final solved = deps.progressRepository.getDailySolvedCount();
        final goal = state
            .goalFor(deps.authRepository.currentUser?.dailyGoalQuestions ?? 10)
            .clamp(1, 200);
        final currency = _storefront?['currency']?.toString() ?? 'AZN';
        final rawPacks = _storefront?['diamonds'];
        final packs = rawPacks is List
            ? rawPacks.whereType<Map>().toList(growable: false)
            : const <Map>[];

        return Scaffold(
          backgroundColor: p.canvas,
          appBar: AppBar(
            leading: const IziCloseButton(tooltip: 'Almaz səhifəsini bağla'),
            title: const Text('Almazlar'),
            centerTitle: true,
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: p.border, width: 2),
                  ),
                  child: Column(
                    children: [
                      const AppSvgIcon(AppIconAssets.diamond, size: 42),
                      const SizedBox(height: 8),
                      Text('${state.balance} almaz',
                          style: text.headlineMedium?.copyWith(color: p.ink)),
                      if (widget.cost > state.balance) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Bu əməliyyat üçün daha ${widget.cost - state.balance} almaz lazımdır.',
                          textAlign: TextAlign.center,
                          style: text.bodyMedium?.copyWith(color: p.error),
                        ),
                      ],
                    ],
                  ),
                ),
                if (_message != null) ...[
                  const SizedBox(height: 12),
                  Text(_message!,
                      style: text.bodyMedium?.copyWith(color: p.success),
                      textAlign: TextAlign.center),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!,
                      style: text.bodyMedium?.copyWith(color: p.error),
                      textAlign: TextAlign.center),
                ],
                const SizedBox(height: 20),
                Text('Pulsuz mükafatlar', style: text.titleLarge),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Gündəlik sandıq', style: text.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        state.dailyClaimed
                            ? 'Bu günün sandığı artıq açılıb.'
                            : '+${widget.wallet.amount(null)} almaz qazan.',
                        style: text.bodySmall?.copyWith(color: p.muted),
                      ),
                      const SizedBox(height: 10),
                      TactileButton(
                        label: state.dailyClaimed ? 'Alınıb' : 'Sandığı aç',
                        height: 48,
                        onPressed: (state.dailyClaimed || _busy)
                            ? null
                            : () => _claimChest(goal: false),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Gündəlik hədəf ($solved/$goal)',
                          style: text.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        state.goalClaimed
                            ? 'Bugünkü hədəf mükafatı alınıb.'
                            : '+${widget.wallet.goalChestAmount} almaz qazan.',
                        style: text.bodySmall?.copyWith(color: p.muted),
                      ),
                      const SizedBox(height: 10),
                      TactileButton(
                        label: state.goalClaimed
                            ? 'Alınıb'
                            : solved >= goal
                                ? 'Mükafatı al'
                                : '$solved/$goal tamamlandı',
                        height: 48,
                        onPressed: (state.goalClaimed || solved < goal || _busy)
                            ? null
                            : () => _claimChest(goal: true),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text('Promo kod', style: text.titleLarge),
                const SizedBox(height: 8),
                TextField(
                  controller: _promo,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    hintText: 'Kodu daxil et',
                    filled: true,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 10),
                TactileButton(
                  label: 'Tətbiq et',
                  height: 48,
                  onPressed: _busy ? null : _redeemPromo,
                ),
                const SizedBox(height: 20),
                Text('Almaz paketləri', style: text.titleLarge),
                const SizedBox(height: 8),
                if (_loadingStore)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (packs.isEmpty)
                  Text(
                    'Mağaza paketləri yüklənmədi və ya hazırda aktiv deyil.',
                    style: text.bodyMedium?.copyWith(color: p.muted),
                  )
                else ...[
                  for (final pack in packs)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: p.border),
                      ),
                      child: Row(
                        children: [
                          const AppSvgIcon(AppIconAssets.diamond, size: 28),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pack['title']?.toString() ??
                                      '${pack['diamonds'] ?? 0} almaz',
                                  style: text.titleMedium,
                                ),
                                Text(
                                  '${pack['diamonds'] ?? 0} almaz',
                                  style: text.bodySmall
                                      ?.copyWith(color: p.muted),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${pack['price'] ?? '-'} $currency',
                            style: text.titleMedium?.copyWith(color: p.primary),
                          ),
                        ],
                      ),
                    ),
                  Text(
                    'Real ödəniş App Store / Google Play In-App Purchase SDK qoşulduqda aktiv olacaq.',
                    style: text.bodySmall?.copyWith(color: p.muted),
                  ),
                ],
                if (widget.wallet.adsRemainingToday > 0) ...[
                  const SizedBox(height: 16),
                  TactileButton(
                    label:
                        'Reklamla almaz (${widget.wallet.adsRemainingToday} qalıb)',
                    variant: TactileButtonVariant.neutral,
                    height: 48,
                    onPressed: () => showIziNotice(
                      context,
                      'Reklam SDK (AdMob SSV) aktivləşdirildikdən sonra video izləmə açılacaq.',
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Wallet extends StatefulWidget {
  const _Wallet(this.wallet, this.cost, this.account, this.startFree);
  final bool startFree;
  final String? account;
  final LocalRewardRepository wallet;
  final int cost;
  @override
  State<_Wallet> createState() => _WalletState();
}

class _WalletState extends State<_Wallet> {
  LocalRewardRepository get wallet => widget.wallet;
  late DemoCredit selection =
      DemoCredit.suggest(widget.cost - wallet.state.balance);
  late bool free = widget.startFree;
  bool busy = false;
  DemoCredit? checkout;
  int earned = 0;
  String? error;
  final _list = ScrollController();
  @override
  void dispose() {
    _list.dispose();
    super.dispose();
  }

  void _review(DemoCredit? credit) {
    if (busy) return;
    setState(() {
      checkout = credit;
      error = null;
    });
  }

  Future<void> _collect({bool goal = false}) async {
    if (busy || earned > 0) return;
    final credit = checkout;
    final deps = AppScope.of(context);
    final account = deps.authRepository.currentUser?.accountKey;
    if (account != widget.account) {
      Navigator.pop(context);
      return;
    }
    final day = wallet.state.day;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final amount = credit != null
          ? await wallet.simulateCredit(credit)
          : goal
              ? await wallet.claimGoal(
                  day: day,
                  dailySolved: deps.progressRepository.getDailySolvedCount)
              : await wallet.claim(null);
      if (!mounted) return;
      if (account != deps.authRepository.currentUser?.accountKey) {
        Navigator.pop(context);
        return;
      }
      setState(() {
        checkout = null;
        earned = amount;
        selection = DemoCredit.suggest(widget.cost - wallet.state.balance);
        if (amount == 0) error = 'Mükafat artıq alınıb';
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          checkout = null;
          error = 'Alınmadı. Yenidən sına.';
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return PopScope(
        canPop: checkout == null && !busy,
        onPopInvokedWithResult: (popped, _) {
          if (!popped && !busy) _review(null);
        },
        child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light,
            child: Material(
                color: p.canvas,
                child: ListenableBuilder(
                    listenable: wallet,
                    builder: (context, _) {
                      if (earned > 0) {
                        return _Prize(
                            wallet: wallet,
                            amount: earned,
                            returnAfter: widget.cost > 0 &&
                                wallet.state.balance >= widget.cost);
                      }
                      return Stack(fit: StackFit.expand, children: [
                        ExcludeSemantics(
                            excluding: checkout != null,
                            child: IgnorePointer(
                                ignoring: busy || checkout != null,
                                child: _catalog(context))),
                        if (checkout != null)
                          _Checkout(
                              key: ValueKey(checkout),
                              credit: checkout!,
                              balance: wallet.state.balance,
                              busy: busy,
                              onConfirm: _collect,
                              onCancel: () => _review(null)),
                      ]);
                    }))));
  }

  Widget _catalog(BuildContext context) {
    final p = context.palette;
    final missing = widget.cost - wallet.state.balance;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(builder: (context, size) {
      final topInset = MediaQuery.paddingOf(context).top;
      final bodyHeight = math.max(0.0, size.maxHeight - topInset);
      final short = bodyHeight < 520;
      return Column(children: [
        _Header(
            wallet: wallet,
            free: free,
            missing: missing,
            height: short ? 70 : (bodyHeight * .18).clamp(108, 154)),
        Expanded(
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(children: [
                      SafeArea(
                          top: false,
                          bottom: false,
                          child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                              child: Stack(
                                  alignment: Alignment.bottomCenter,
                                  children: [
                                    Container(height: 3, color: p.border),
                                    AnimatedAlign(
                                        duration: Duration(
                                            milliseconds: reduce ? 0 : 210),
                                        curve: Curves.easeOutCubic,
                                        alignment: free
                                            ? Alignment.centerRight
                                            : Alignment.centerLeft,
                                        child: FractionallySizedBox(
                                            widthFactor: .5,
                                            child: Container(
                                                height: 4,
                                                decoration: BoxDecoration(
                                                    color: _cyan,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8))))),
                                    Row(children: [
                                      for (final earn in [false, true])
                                        Expanded(
                                            child: _Press(
                                                selected: earn == free,
                                                onTap: () {
                                                  if (free == earn) return;
                                                  _list.jumpTo(0);
                                                  setState(() {
                                                    free = earn;
                                                    error = null;
                                                  });
                                                },
                                                child: Padding(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        vertical: 12),
                                                    child: FittedBox(
                                                        fit: BoxFit.scaleDown,
                                                        child: Text(
                                                            earn
                                                                ? 'Pulsuz qazan'
                                                                : 'Almaz al',
                                                            textAlign: TextAlign
                                                                .center,
                                                            style: _type(
                                                                15,
                                                                earn == free
                                                                    ? _accent(p)
                                                                    : p.muted))))))
                                    ])
                                  ]))),
                      Expanded(
                          child: TweenAnimationBuilder<double>(
                              key: ValueKey(free),
                              duration:
                                  Duration(milliseconds: reduce ? 0 : 290),
                              curve: Curves.easeOutCubic,
                              tween: Tween(begin: 0, end: 1),
                              builder: (_, t, child) => Opacity(
                                  opacity: t,
                                  child: Transform.translate(
                                      offset: Offset(
                                          (free ? 24 : -24) * (1 - t), 0),
                                      child: child)),
                              child: ListView(
                                  controller: _list,
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 12, 16, 6),
                                  children: free
                                      ? _tasks(context)
                                      : [
                                          for (final pack in DemoCredit.packs)
                                            _PackRow(
                                                pack: pack,
                                                selected: selection == pack,
                                                onTap: () {
                                                  setState(() {
                                                    selection = pack;
                                                    error = null;
                                                  });
                                                }),
                                        ]))),
                      SafeArea(
                          top: false,
                          minimum: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                          child: Column(children: [
                            if (error != null)
                              Text(error!, style: _type(13.5, p.error)),
                            if (!free) ...[
                              if (!short)
                                Padding(
                                    padding: const EdgeInsets.only(bottom: 9),
                                    child: Text(
                                        'Demo alış · Real ödəniş yoxdur',
                                        style: _type(11.5, p.muted,
                                            weight: FontWeight.w600))),
                              _Action(
                                  label:
                                      '${selection.amount} almaz al · ${selection.price} ₼',
                                  onTap: () => _review(selection)),
                            ]
                          ]))
                    ]))))
      ]);
    });
  }

  List<Widget> _tasks(BuildContext context) {
    final deps = AppScope.of(context), s = wallet.state;
    final goal = s
        .goalFor(deps.authRepository.currentUser?.dailyGoalQuestions ?? 10)
        .clamp(1, 200);
    final solved = deps.progressRepository.getDailySolvedCount();
    return [
      _Task(
          'Gündəlik sandıq',
          s.dailyClaimed ? 'Alındı' : 'Mükafatını götür',
          wallet.amount(null),
          const AppSvgIcon(AppIconAssets.iziDailyChest, size: 52),
          claimed: s.dailyClaimed,
          onTap: s.dailyClaimed ? null : () => _collect()),
      _Task(
          'Gündəlik hədəf',
          s.goalClaimed ? 'Alındı' : '$solved / $goal sual · 15 dəq. ikiqat XP',
          LocalRewardRepository.dailyDiamonds,
          const AppSvgIcon(AppIconAssets.iziGoal, size: 48),
          claimed: s.goalClaimed,
          onTap: s.goalClaimed || solved < goal
              ? null
              : () => _collect(goal: true)),
      for (final credit in [DemoCredit.ad, DemoCredit.invite])
        _Task(
            credit.title,
            wallet.remaining(credit) == 0
                ? 'Alındı'
                : credit == DemoCredit.ad
                    ? 'Demo · Bu gün ${wallet.remaining(credit)} dəfə qalıb'
                    : 'Demo · Bir dəfə',
            credit.amount,
            credit == DemoCredit.ad
                ? const Icon(PhosphorIconsFill.video,
                    size: 44, color: Color(0xffa16afa))
                : const AppSvgIcon(AppIconAssets.navProfileActive, size: 48),
            claimed: wallet.remaining(credit) == 0,
            onTap:
                wallet.remaining(credit) == 0 ? null : () => _review(credit)),
      const _Task(
          'Mövzu sandığı',
          'Öyrənmə yolunda sandığı aç',
          LocalRewardRepository.topicDiamonds,
          AppSvgIcon(AppIconAssets.iziGoalChest, size: 50)),
    ];
  }
}

Color _accent(AppPalette p) =>
    p.brightness == Brightness.dark ? const Color(0xff5bdbff) : _navy;

class _Header extends StatelessWidget {
  const _Header(
      {required this.wallet,
      required this.free,
      required this.missing,
      required this.height});
  final LocalRewardRepository wallet;
  final bool free;
  final int missing;
  final double height;
  @override
  Widget build(BuildContext context) {
    final compact = height < 100;
    final topInset = MediaQuery.paddingOf(context).top;
    return SizedBox(
        height: height + topInset,
        child: ClipRect(
            child: Stack(fit: StackFit.expand, children: [
          TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(
                  milliseconds:
                      MediaQuery.disableAnimationsOf(context) ? 0 : 2050),
              builder: (_, t, __) => CustomPaint(painter: DiamondSky(t))),
          SafeArea(
              bottom: false,
              child: Stack(
                  fit: StackFit.expand,
                  clipBehavior: Clip.none,
                  children: [
                    if (!compact) ...[
                      Positioned(
                          right: 36,
                          bottom: -height * .12,
                          child: HazirolMascot(
                              size: height * 1.08,
                              mood: free ? MascotMood.excited : MascotMood.wink,
                              showShadowPad: false)),
                      Positioned(
                          right: 12,
                          bottom: -14,
                          child: Treasure(DemoCredit.handful,
                              width: height * .55)),
                    ],
                    Positioned(
                        left: 64,
                        top: 6,
                        bottom: 6,
                        right: compact
                            ? 12
                            : MediaQuery.sizeOf(context).width.clamp(260, 520) *
                                .47,
                        child: Align(
                            alignment: Alignment.centerLeft,
                            child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                          missing > 0
                                              ? '$missing almaz çatmır'
                                              : 'Almaz balansın',
                                          style: _type(
                                              15, const Color(0xffd2f5ff))),
                                      const SizedBox(height: 5),
                                      DiamondCount(wallet.state.balance,
                                          wallet: wallet,
                                          iconSize: 34,
                                          style: _type(34, _white))
                                    ])))),
                    const Positioned(
                        left: 8, top: 6, child: IziCloseButton(color: _white))
                  ]))
        ])));
  }
}

class _PackRow extends StatelessWidget {
  const _PackRow(
      {required this.pack, required this.selected, required this.onTap});
  final DemoCredit pack;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final dark = p.brightness == Brightness.dark;
    final edge = selected ? _cyan : p.border;
    final compact = MediaQuery.sizeOf(context).width < 365;
    return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: _Press(
            selected: selected,
            onTap: onTap,
            child: AnimatedContainer(
                duration: Duration(milliseconds: reduce ? 0 : 150),
                padding: EdgeInsets.fromLTRB(compact ? 5 : 9, 5, 12, 5),
                decoration: BoxDecoration(
                    color: selected
                        ? (dark
                            ? const Color(0xff103952)
                            : const Color(0xffe2f7ff))
                        : p.canvas,
                    borderRadius: BorderRadius.circular(21),
                    border: Border.all(width: 2.2, color: edge),
                    boxShadow: [
                      BoxShadow(
                          color: selected ? const Color(0xff048bcf) : edge,
                          offset: const Offset(0, 3))
                    ]),
                child: Row(children: [
                  TweenAnimationBuilder<double>(
                      key: ValueKey(selected),
                      tween: Tween(begin: selected && !reduce ? 0 : 1, end: 1),
                      duration: const Duration(milliseconds: 460),
                      builder: (_, t, child) {
                        final jump = math.sin(t * math.pi);
                        return Transform.translate(
                            offset: Offset(0, -6 * jump),
                            child: Transform.rotate(
                                angle: jump * .12,
                                child: Transform.scale(
                                    scale: 1 + jump * .16, child: child)));
                      },
                      child: Treasure(pack, width: compact ? 60 : 70)),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('${pack.amount} almaz',
                                style:
                                    _type(16, selected ? _accent(p) : p.ink))),
                        const SizedBox(height: 3),
                        if (pack == DemoCredit.royal)
                          Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(7),
                                  color: const Color(0xffffdd5e)),
                              child: Text('Ən sərfəli',
                                  style: _type(11, const Color(0xff743b00))))
                        else
                          Text(pack.title,
                              style:
                                  _type(12, p.muted, weight: FontWeight.w600))
                      ])),
                  const SizedBox(width: 10),
                  Flex(
                      direction: compact ||
                              MediaQuery.textScalerOf(context).scale(16) > 19
                          ? Axis.vertical
                          : Axis.horizontal,
                      children: [
                        Text('${pack.price} ₼',
                            style: _type(15, selected ? _accent(p) : p.ink)),
                        const SizedBox(height: 6, width: 10),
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
                      ])
                ]))));
  }
}

class _Task extends StatelessWidget {
  const _Task(this.title, this.detail, this.amount, this.art,
      {this.claimed = false, this.onTap});
  final String title, detail;
  final int amount;
  final Widget art;
  final bool claimed;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final compact = MediaQuery.sizeOf(context).width < 365;
    final narrow = compact && MediaQuery.textScalerOf(context).scale(16) > 19;
    final reward = claimed
        ? const AppSvgIcon(AppIconAssets.statusCorrect, size: 22)
        : Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
                color: onTap == null ? p.surface : _cyan.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(10)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('+$amount',
                  style: _type(14, onTap == null ? p.muted : _accent(p))),
              const SizedBox(width: 3),
              const AppSvgIcon(AppIconAssets.diamond, size: 18)
            ]));
    return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: _Press(
            onTap: onTap,
            child: Container(
                padding: EdgeInsets.fromLTRB(compact ? 5 : 9, 5, 12, 5),
                decoration: BoxDecoration(
                    color: p.canvas,
                    borderRadius: BorderRadius.circular(21),
                    border: Border.all(width: 2.2, color: p.border),
                    boxShadow: [
                      BoxShadow(color: p.border, offset: const Offset(0, 3))
                    ]),
                child: Row(children: [
                  Column(children: [
                    SizedBox(
                        width: compact ? 60 : 70,
                        height: compact ? 48 : 56,
                        child: Center(
                            child:
                                FittedBox(fit: BoxFit.scaleDown, child: art))),
                    if (narrow) reward
                  ]),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(title, style: _type(16, p.ink)),
                        const SizedBox(height: 3),
                        Text(detail,
                            style: _type(12, p.muted, weight: FontWeight.w600)),
                      ])),
                  if (!narrow) ...[const SizedBox(width: 10), reward]
                ]))));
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
  bool down = false;
  bool focused = false;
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
            child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: active ? (_) => setState(() => down = true) : null,
                onTapCancel: () => setState(() => down = false),
                onTapUp: (_) => setState(() => down = false),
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
                        duration: reduce
                            ? Duration.zero
                            : const Duration(milliseconds: 85),
                        scale: pressed ? .97 : 1,
                        child: Transform.translate(
                            offset: Offset(0, pressed ? 2 : 0),
                            child: widget.child))))));
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.label, required this.onTap});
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
                  color: _mint,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(color: Color(0xff43a509), offset: Offset(0, 5))
                  ]),
              child: Text(label,
                  style: _type(15.5, const Color(0xff144712)),
                  textAlign: TextAlign.center))));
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
