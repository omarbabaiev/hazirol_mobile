part of 'diamond_sheet.dart';

class _Checkout extends StatefulWidget {
  const _Checkout(
      {super.key,
      required this.credit,
      required this.balance,
      required this.busy,
      required this.onConfirm,
      required this.onCancel});
  final _Offer credit;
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
    final video = credit.demo == DemoCredit.ad;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final text = Theme.of(context).textTheme;
    final p = context.palette;
    final store =
        defaultTargetPlatform == TargetPlatform.iOS ? 'APPLE' : 'GOOGLE';
    final label = credit.demo == null
        ? (credit.storeProductIdFor(store) != null
            ? 'Satın al · ${credit.total}'
            : 'Pulsuz qazan')
        : video
            ? 'İzlə'
            : credit.demo == DemoCredit.invite
                ? 'Sına'
                : 'Təsdiqlə';
    final note = credit.demo == null
        ? null
        : video
            ? '3 saniyəlik demo reklama bax.'
            : credit.demo == DemoCredit.invite
                ? 'Demo dəvət · Heç kimə mesaj göndərilməyəcək.'
                : 'Demo alış · Kartından pul çıxılmayacaq.';
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: reduced ? 0 : 380),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0, end: 1),
      builder: (_, t, child) => IgnorePointer(
          ignoring: t < 1 && !reduced,
          child: Opacity(
              opacity: t,
              child: Transform.translate(
                  offset: Offset(0, (1 - t) * 50), child: child))),
      child: ColoredBox(
        color: p.canvas,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: LayoutBuilder(builder: (context, space) {
                final compact = space.maxHeight < 620 ||
                    MediaQuery.textScalerOf(context).scale(17) > 21;
                final pinNote = space.maxHeight >= 480 &&
                    MediaQuery.textScalerOf(context).scale(14) <= 22;
                final artWidth = compact
                    ? 108.0
                    : math.min(space.maxWidth * .58, space.maxHeight * .26);
                final artPadding = compact ? 10.0 : 20.0;
                final hint = note == null
                    ? null
                    : Text(note,
                        textAlign: TextAlign.center,
                        style: text.bodyMedium?.copyWith(color: p.muted));
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ShopHeader(
                        playing ? 'İzi ilə hər gün məşq et!' : credit.title,
                        tooltip: 'Ləğv et',
                        enabled: !widget.busy,
                        onClose: widget.onCancel,
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding:
                              EdgeInsets.fromLTRB(16, compact ? 8 : 16, 16, 16),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _illustration(artWidth, artPadding, reduced),
                                if (playing)
                                  _progress()
                                else ...[
                                  ShopSection(credit.price == null
                                      ? 'Mükafat'
                                      : 'Paketə baxış'),
                                  ShopGroup(children: [
                                    if (credit.price != null)
                                      _DetailRow(
                                        icon: PhosphorIconsBold.tag,
                                        color: p.primary,
                                        title: 'Qiymət',
                                        caption: credit.perHundred,
                                        value: credit.total,
                                      ),
                                    _DetailRow(
                                      icon: PhosphorIconsBold.wallet,
                                      color: _accent(p),
                                      title: 'Balansım',
                                      value: '${widget.balance}',
                                      diamonds: true,
                                    ),
                                    _DetailRow(
                                      icon: PhosphorIconsBold.arrowUp,
                                      color: p.success,
                                      title: credit.price == null
                                          ? 'Mükafatdan sonra'
                                          : 'Alışdan sonra',
                                      value:
                                          '${widget.balance + credit.amount}',
                                      diamonds: true,
                                      highlight: true,
                                    ),
                                  ]),
                                  if (!pinNote && hint != null) ...[
                                    const SizedBox(height: 16),
                                    hint
                                  ],
                                ],
                              ]),
                        ),
                      ),
                      if (!playing)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                          child: Column(children: [
                            if (pinNote && hint != null) ...[
                              hint,
                              const SizedBox(height: 14)
                            ],
                            if (widget.busy)
                              const _PendingAction()
                            else
                              _Action(
                                  gold: true,
                                  label: label,
                                  onTap: video ? _watch : widget.onConfirm),
                          ]),
                        ),
                    ]);
              }),
            ),
          ),
        ),
      ),
    );
  }

  Widget _illustration(double width, double padding, bool reduced) {
    final credit = widget.credit;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: CustomPaint(
        painter: const DiamondSky(.18, focus: Alignment(0, -.2)),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: padding),
          child: Column(children: [
            if (credit.price == null)
              HazirolMascot(
                  size: width * .88,
                  mood: playing
                      ? MascotMood.excited
                      : credit.demo == null
                          ? MascotMood.love
                          : credit.demo == DemoCredit.invite
                              ? MascotMood.highFive
                              : MascotMood.happy,
                  showShadowPad: false)
            else
              TweenAnimationBuilder<double>(
                  duration: Duration(milliseconds: reduced ? 0 : 720),
                  curve: Curves.elasticOut,
                  tween: Tween(begin: .55, end: 1),
                  builder: (_, v, art) => Transform.scale(scale: v, child: art),
                  child: TreasureReveal(credit.art, width: width)),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('+${credit.amount} almaz',
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(color: _white)),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _progress() => AnimatedBuilder(
      animation: ad,
      builder: (_, __) => Column(children: [
            const SizedBox(height: 16),
            Text('Demo reklam · ${(3 * (1 - ad.value)).ceil()} s',
                style: Theme.of(context).textTheme.listTitle),
            const SizedBox(height: 9),
            ChunkyProgressBar(
                value: ad.value, animate: false, height: 12, color: _mint),
          ]));
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    this.caption,
    this.diamonds = false,
    this.highlight = false,
  });

  final IconData icon;
  final Color color;
  final String title, value;
  final String? caption;
  final bool diamonds, highlight;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.palette;
    return Padding(
      padding: EdgeInsets.symmetric(
          horizontal: 14,
          vertical: MediaQuery.sizeOf(context).height < 670 ? 8 : 14),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
              color: color.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(13)),
          child: Icon(icon, color: color, size: 23),
        ),
        const SizedBox(width: 12),
        Expanded(child: LayoutBuilder(builder: (context, box) {
          final stacked =
              box.maxWidth < MediaQuery.textScalerOf(context).scale(202);
          final description =
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: text.listTitle),
            if (caption != null) ...[
              const SizedBox(height: 4),
              Text(caption!, style: text.bodySmall?.copyWith(color: p.muted)),
            ],
          ]);
          final amount = FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (diamonds) ...[
                  const AppSvgIcon(AppIconAssets.diamond, size: 22),
                  const SizedBox(width: 5),
                ],
                Text(value,
                    semanticsLabel: diamonds ? '$value almaz' : value,
                    style: text.listTitle
                        .copyWith(color: highlight ? p.success : p.ink)),
              ]));
          if (stacked) {
            return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [description, const SizedBox(height: 6), amount]);
          }
          return Row(children: [
            Expanded(child: description),
            const SizedBox(width: 8),
            ConstrainedBox(
                constraints: BoxConstraints(maxWidth: box.maxWidth * .44),
                child: amount),
          ]);
        })),
      ]),
    );
  }
}

class _Prize extends StatefulWidget {
  const _Prize(
      {required this.wallet,
      required this.art,
      required this.amount,
      required this.returnAfter});
  final RewardRepository wallet;
  final DemoCredit art;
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
                                  style: _type(AppFontSize.lg, _white)))),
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
                                                  child: Treasure(widget.art,
                                                      width: size * .39))
                                            ])),
                                    const SizedBox(height: 14),
                                    Text('Əla!', style: _type(AppFontSize.xl, _white)),
                                    const SizedBox(height: 12),
                                    AnimatedBuilder(
                                        animation: scene,
                                        child: Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            if (!reduced)
                                              const RewardAnimation(
                                                RewardMotion.diamond,
                                                size: 112,
                                              ),
                                            Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  AppSvgIcon(
                                                      AppIconAssets.diamond,
                                                      key: source,
                                                      size: 46),
                                                  const SizedBox(width: 10),
                                                  Text('+${widget.amount}',
                                                      style: _type(AppFontSize.display, _white)
                                                          .copyWith(shadows: const [
                                                        Shadow(
                                                            color: Color(
                                                                0xff075aa8),
                                                            offset:
                                                                Offset(0, 4))
                                                      ]))
                                                ]),
                                          ],
                                        ),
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
                                                style: _type(AppFontSize.md,
                                                    const Color(0xffd5f7ff))))),
                                  ])));
                    })),
                    if (!widget.returnAfter)
                      _Action(label: 'Davam et', onTap: _finish)
                  ]))))
    ]);
  }
}
