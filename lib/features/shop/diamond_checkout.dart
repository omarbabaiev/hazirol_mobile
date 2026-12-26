part of 'diamond_sheet.dart';

class _Checkout extends StatefulWidget {
  const _Checkout(
      {super.key,
      required this.credit,
      required this.balance,
      required this.busy,
      required this.onConfirm,
      required this.onCancel});
  final DemoCredit credit;
  final int balance;
  final bool busy;
  final VoidCallback onConfirm, onCancel;
  @override
  State<_Checkout> createState() => _CheckoutState();
}

class _CheckoutState extends State<_Checkout>
    with SingleTickerProviderStateMixin {
  late final AnimationController ad;
  @override
  void initState() {
    super.initState();
    ad = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 3),
        animationBehavior: AnimationBehavior.preserve);
  }

  bool playing = false;
  @override
  void dispose() {
    ad.dispose();
    super.dispose();
  }

  Future<void> _watch() async {
    if (playing) return;
    setState(() => playing = true);
    await ad.forward();
    if (mounted && ModalRoute.isCurrentOf(context) == true) widget.onConfirm();
  }

  @override
  Widget build(BuildContext context) {
    final credit = widget.credit;
    final video = credit == DemoCredit.ad;
    final invite = credit == DemoCredit.invite;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final label = video
        ? 'İzlə'
        : invite
            ? 'Sına'
            : 'Təsdiqlə';
    return TweenAnimationBuilder<double>(
        duration: Duration(milliseconds: reduced ? 0 : 380),
        curve: Curves.easeOutCubic,
        tween: Tween(begin: 0, end: 1),
        builder: (_, t, child) => Opacity(
            opacity: t,
            child: Transform.translate(
                offset: Offset(0, (1 - t) * 50), child: child)),
        child: CustomPaint(
            painter: const DiamondSky(.18, focus: Alignment(0, -.37)),
            child: SafeArea(
                minimum: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Column(children: [
                  Align(
                    alignment: Alignment.topLeft,
                    child: IziCloseButton(
                      tooltip: 'Ləğv et',
                      color: _white,
                      enabled: !widget.busy,
                      onPressed: widget.onCancel,
                    ),
                  ),
                  Expanded(
                      child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: Column(children: [
                            Expanded(
                                child: LayoutBuilder(
                                    builder: (ctx, space) =>
                                        _summary(space, credit, reduced))),
                            if (!playing) ...[
                              if (credit.price != null)
                                Text('${credit.price} ₼',
                                    style: _type(22, _white)),
                              const SizedBox(height: 6),
                              Text(
                                  video
                                      ? '3 saniyəlik demo reklama bax.'
                                      : invite
                                          ? 'Demo dəvət · Heç kimə mesaj göndərilməyəcək.'
                                          : 'Demo alış · Kartından pul çıxılmayacaq.',
                                  textAlign: TextAlign.center,
                                  style: _type(13.5, const Color(0xffddf6ff),
                                      weight: FontWeight.w600)),
                              const SizedBox(height: 18),
                            ],
                            if (!playing)
                              _Action(
                                  label: label,
                                  onTap: widget.busy
                                      ? null
                                      : video
                                          ? _watch
                                          : widget.onConfirm),
                          ]))),
                ]))));
  }

  Widget _summary(BoxConstraints space, DemoCredit credit, bool reduced) {
    final invite = credit == DemoCredit.invite;
    final width =
        math.min(238.0, math.min(space.maxWidth * .68, space.maxHeight * .48));
    return SingleChildScrollView(
        child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: space.maxHeight),
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(playing ? 'İzi ilə hər gün məşq et!' : credit.title,
                  style: _type(20, _white), textAlign: TextAlign.center),
              const SizedBox(height: 15),
              if (credit.price == null)
                HazirolMascot(
                    size: width * .88,
                    mood: playing
                        ? MascotMood.excited
                        : invite
                            ? MascotMood.highFive
                            : MascotMood.happy,
                    showShadowPad: false)
              else
                TweenAnimationBuilder<double>(
                    duration: Duration(milliseconds: reduced ? 0 : 720),
                    curve: Curves.elasticOut,
                    tween: Tween(begin: .55, end: 1),
                    builder: (_, v, art) =>
                        Transform.scale(scale: v, child: art),
                    child: Treasure(credit, width: width)),
              const SizedBox(height: 10),
              FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('+${credit.amount} almaz',
                      style: _type(28, _white))),
              const SizedBox(height: 14),
              _balanceChange(credit.amount),
              if (playing) _progress(),
              const SizedBox(height: 16)
            ])));
  }

  Widget _balanceChange(int amount) => Container(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 20),
      decoration: BoxDecoration(
          color: const Color(0x55022266),
          borderRadius: BorderRadius.circular(18)),
      child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const AppSvgIcon(AppIconAssets.diamond, size: 22),
            const SizedBox(width: 5),
            Text('${widget.balance}',
                style: _type(19, const Color(0xffc5ebff))),
            const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Icon(PhosphorIconsBold.arrowRight, color: _white)),
            const AppSvgIcon(AppIconAssets.diamond, size: 22),
            const SizedBox(width: 5),
            Text('${widget.balance + amount}', style: _type(19, _white))
          ])));

  Widget _progress() => AnimatedBuilder(
      animation: ad,
      builder: (_, __) => Column(children: [
            const SizedBox(height: 16),
            Text('Demo reklam · ${(3 * (1 - ad.value)).ceil()} s',
                style: _type(14, _white)),
            const SizedBox(height: 9),
            Container(
                height: 12,
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                    color: const Color(0x66003275),
                    borderRadius: BorderRadius.circular(9)),
                child: FractionallySizedBox(
                    widthFactor: ad.value,
                    child: Container(
                        decoration: BoxDecoration(
                            color: _mint,
                            borderRadius: BorderRadius.circular(9)))))
          ]));
}

class _Prize extends StatefulWidget {
  const _Prize(
      {required this.wallet, required this.amount, required this.returnAfter});
  final LocalRewardRepository wallet;
  final int amount;
  final bool returnAfter;
  @override
  State<_Prize> createState() => _PrizeState();
}

class _PrizeState extends State<_Prize> with SingleTickerProviderStateMixin {
  late final scene = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2700));
  final source = GlobalKey();
  late final int total = widget.wallet.state.balance;
  bool delivered = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AppHaptics.reward();
      Sfx.diamondCollect.play();
      if (MediaQuery.disableAnimationsOf(context)) {
        scene.value = 1;
        setState(() => delivered = true);
        if (widget.returnAfter) {
          Future<void>.delayed(const Duration(milliseconds: 1200), _finish);
        }
      } else {
        scene.addListener(_launch);
        scene.forward().then((_) {
          if (widget.returnAfter) _finish();
        });
      }
    });
  }

  void _launch() {
    if (delivered ||
        scene.value < .20 ||
        ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    final box = source.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    DiamondCount.deliver(widget.wallet, widget.amount,
        box.localToGlobal(box.size.center(Offset.zero)));
    setState(() => delivered = true);
  }

  void _finish() {
    if (mounted && ModalRoute.isCurrentOf(context) == true) {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    scene.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Stack(fit: StackFit.expand, children: [
      RepaintBoundary(
          child: AnimatedBuilder(
              animation: scene,
              builder: (_, __) => CustomPaint(
                  painter: DiamondSky(reduced ? 1 : scene.value,
                      celebrating: true, focus: const Alignment(0, -.16))))),
      SafeArea(
          minimum: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(children: [
                    const SizedBox(height: 6),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Flexible(
                          child: Container(
                              padding: const EdgeInsets.fromLTRB(17, 9, 20, 9),
                              decoration: BoxDecoration(
                                  color: const Color(0x77002778),
                                  borderRadius: BorderRadius.circular(30),
                                  border: Border.all(
                                      width: 2,
                                      color: const Color(0x6666dbff))),
                              child: DiamondCount(
                                  delivered || reduced
                                      ? total
                                      : total - widget.amount,
                                  wallet: widget.wallet,
                                  iconSize: 26,
                                  style: _type(20, _white)))),
                    ]),
                    Expanded(child: LayoutBuilder(builder: (context, space) {
                      final size =
                          math.min(space.maxWidth, space.maxHeight * .60);
                      return Center(
                          child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AnimatedBuilder(
                                        animation: scene,
                                        builder: (_, child) {
                                          final t = reduced ? 1.0 : scene.value;
                                          final jump = math.sin(
                                              math.pi * (t / .32).clamp(0, 1));
                                          final bounce = math.sin(math.pi *
                                              ((t - .32) / .18).clamp(0, 1));
                                          return Transform.translate(
                                              offset: Offset(
                                                  0,
                                                  -size *
                                                      (jump * .12 +
                                                          bounce * .045)),
                                              child: Transform.rotate(
                                                  angle: -jump * .10 +
                                                      bounce * .07,
                                                  child: child));
                                        },
                                        child: Stack(
                                            alignment: Alignment.bottomCenter,
                                            children: [
                                              HazirolMascot(
                                                  mood: MascotMood.celebrating,
                                                  size: size * .82,
                                                  showShadowPad: false),
                                              Positioned(
                                                  bottom: 0,
                                                  right: 0,
                                                  child: Treasure(
                                                      DemoCredit.handful,
                                                      width: size * .36))
                                            ])),
                                    const SizedBox(height: 14),
                                    Text('Əla!', style: _type(26, _white)),
                                    const SizedBox(height: 12),
                                    AnimatedBuilder(
                                        animation: scene,
                                        child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              AppSvgIcon(AppIconAssets.diamond,
                                                  key: source, size: 46),
                                              const SizedBox(width: 10),
                                              Text('+${widget.amount}',
                                                  style: _type(48, _white)
                                                      .copyWith(shadows: const [
                                                    Shadow(
                                                        color:
                                                            Color(0xff075aa8),
                                                        offset: Offset(0, 4))
                                                  ]))
                                            ]),
                                        builder: (_, child) => Transform.scale(
                                            scale: reduced
                                                ? 1
                                                : Curves.easeOutBack.transform(
                                                    (scene.value / .22)
                                                        .clamp(0, 1)),
                                            child: child)),
                                    const SizedBox(height: 12),
                                    Semantics(
                                        liveRegion: true,
                                        label:
                                            '${widget.amount} almaz əlavə olundu. Balans $total almaz.',
                                        child: ExcludeSemantics(
                                            child: Text(
                                                'Almazlar balansına əlavə olundu',
                                                style: _type(15,
                                                    const Color(0xffd5f7ff))))),
                                  ])));
                    })),
                    if (!widget.returnAfter)
                      _Action(label: 'Davam et', onTap: _finish)
                  ]))))
    ]);
  }
}
