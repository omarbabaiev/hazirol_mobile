part of 'reward_demo.dart';

class _Stage extends StatefulWidget {
  const _Stage(
      {super.key,
      required this.item,
      required this.session,
      required this.clock,
      required this.next,
      required this.index,
      required this.total});
  final StepData item;
  final DemoSession session;
  final Stopwatch clock;
  final int index, total;
  final VoidCallback next;
  @override
  State<_Stage> createState() => _StageState();
}

class _StageState extends State<_Stage> with TickerProviderStateMixin {
  late final pulse =
      AnimationController(vsync: this, duration: const Duration(seconds: 4));
  late final burst = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600));
  late final hold = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
      animationBehavior: AnimationBehavior.preserve)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) _open();
    });
  Scene get scene => widget.item.scene;
  Chest? get chest => widget.item.chest;
  Color get color => chest?.dark ?? scene.color;
  bool get waiting => chest != null && !opened;
  bool opened = false;
  bool started = false;
  bool reduce = false;
  int? pointer;
  Timer? timer;
  int starCount = 0;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce) {
      pulse.stop();
    } else if (!pulse.isAnimating) {
      pulse.repeat();
    }
    if (started) return;
    started = true;
    if (!waiting) {
      if (scene == Scene.stars) {
        burst.addListener(() {
          while (starCount < 3 && burst.value >= starCount * .17) {
            [Sfx.star1, Sfx.star2, Sfx.star3][starCount++].play();
          }
        });
      }
      _celebrate(scene.sound);
    } else {
      Sfx.uiPopupOpen.play();
    }
    if (scene == Scene.bonus) {
      timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (widget.session.remaining(widget.clock.elapsed) == Duration.zero) {
          t.cancel();
        }
        setState(() {});
      });
    }
  }

  void _celebrate(Sfx sound) {
    sound.play();
    AppHaptics.reward();
    if (reduce) {
      burst.value = 1;
    } else {
      burst.forward();
    }
  }

  void _open() {
    if (!waiting) return;
    Sfx.chestHold.stop();
    widget.session.open(widget.index, chest!, widget.clock.elapsed);
    setState(() => opened = true);
    _celebrate(chest!.sound);
  }

  void _down(PointerDownEvent event) {
    if (!waiting || pointer != null) return;
    pointer = event.pointer;
    Sfx.chestHold.play();
    AppHaptics.light();
    hold.forward(from: 0);
  }

  void _release(PointerEvent event) {
    if (pointer != event.pointer) return;
    pointer = null;
    if (!waiting) return;
    Sfx.chestHold.stop();
    hold.reset();
  }

  @override
  void dispose() {
    timer?.cancel();
    if (hold.isAnimating) Sfx.chestHold.stop();
    hold.dispose();
    pulse.dispose();
    burst.dispose();
    super.dispose();
  }

  String get time {
    final seconds =
        (widget.session.remaining(widget.clock.elapsed).inMilliseconds / 1000)
            .ceil();
    return '${(seconds ~/ 60).toString().padLeft(2, "0")}:${(seconds % 60).toString().padLeft(2, "0")}';
  }

  (String, String) _copy(double t) {
    final session = widget.session;
    final count = Curves.easeOut.transform(t);
    return switch (scene) {
      Scene.stars => ('10 / 10', 'Bütün suallara düzgün cavab verdin!'),
      Scene.xp => (
          '+${(session.earnedXp * count).round()} XP',
          'Ümumi xalın ${session.startXp + (session.earnedXp * count).round()} XP oldu.'
        ),
      Scene.streak => ('30 gün', '30 gündür hər gün məşq edirsən!'),
      Scene.goal => ('10 / 10 sual', 'Bugünkü hədəfinə çatdın!'),
      Scene.medal => ('Qüsursuz nəticə', 'Bir testdə 10 düzgün cavab verdin.'),
      Scene.level => (
          '${session.currentLevel}-ci səviyyə',
          'Yeni səviyyəyə çatdın!'
        ),
      Scene.rank => ('Gümüş II', 'Yeni rütbə qazandın!'),
      Scene.chest => (
          '${chest!.label} sandıq',
          waiting
              ? 'Açmaq üçün sandığın üzərinə basıb saxla.'
              : '+${chest!.coins} sikkə${chest!.bonus ? "  ·  15 dəq ×2 XP" : ""}'
        ),
      Scene.coins => (
          '+${(session.coins * count).round()} sikkə',
          'Balansın  ·  ${session.initialCoins + (session.coins * count).round()} sikkə'
        ),
      Scene.bonus => time == '00:00'
          ? ('Vaxt bitdi', 'Növbəti cavablar adi XP qazandırır.')
          : ('×2 XP', 'Düzgün cavabların ikiqat xal qazandırır!'),
      _ => throw StateError('Quiz effect outside sample'),
    };
  }

  Widget _art(double side, double phase, double t) {
    final wave = math.sin(phase * math.pi * 2);
    final pressing = waiting ? hold.value : 0.0;
    final scale = waiting
        ? 1.0
        : .65 + .35 * Curves.easeOutBack.transform((t * 2.4).clamp(0, 1));
    return SizedBox.square(
        dimension: side,
        child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                  child: CustomPaint(
                      painter: RewardSky(phase, t,
                          active: !waiting,
                          chest: chest,
                          tint: chest?.light ?? const Color(0xfffff9ac)))),
              Transform.translate(
                  offset: Offset(0, 5 * wave),
                  child: Transform.scale(
                      scale: opened ? 1 : scale,
                      child: SizedBox.square(
                          dimension: side *
                              (chest != null
                                  ? .91
                                  : (scene == Scene.xp || scene == Scene.coins)
                                      ? 1.0
                                      : .72),
                          child: chest == null
                              ? _Symbol(scene, t)
                              : CustomPaint(
                                  painter: ChestArt(chest!,
                                      open: t, hold: reduce ? 0 : pressing))))),
              if (opened && chest!.bonus)
                Transform.translate(
                    offset: Offset(
                        0,
                        5 * wave -
                            side *
                                .298 *
                                Curves.easeOutBack
                                    .transform(((t - .12) * 1.6).clamp(0, 1))),
                    child: Transform.scale(
                        scale: ((t - .12) * 3).clamp(0, 1),
                        child: SizedBox.square(
                            dimension: side * .25,
                            child: const _Symbol(Scene.bonus, 1)))),
              if (scene == Scene.coins)
                Positioned.fill(child: CustomPaint(painter: BalanceFlight(t))),
              if (waiting)
                Positioned.fill(
                    child: Semantics(
                        button: true,
                        label: 'Sandığı aç',
                        onTap: _open,
                        child: Listener(
                            key: const Key('hold-chest'),
                            behavior: HitTestBehavior.opaque,
                            onPointerDown: _down,
                            onPointerMove: (event) {
                              if (!(Offset.zero & Size.square(side))
                                  .contains(event.localPosition)) {
                                _release(event);
                              }
                            },
                            onPointerCancel: _release,
                            onPointerUp: _release))),
            ]));
  }

  Widget _header() => Row(children: [
        IconButton(
          tooltip: 'Bağla',
          icon: const Icon(Icons.close_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        Expanded(
            child: Text(scene.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16))),
        SizedBox(
            width: 56,
            child: Text('${widget.index + 1}/${widget.total}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white70, fontWeight: FontWeight.bold))),
      ]);

  Widget _countdown() => Container(
        margin: const EdgeInsets.only(top: 20),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
            color: Colors.black26, borderRadius: BorderRadius.circular(30)),
        child: Text(time,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w900,
                fontFeatures: [FontFeature.tabularFigures()])),
      );

  Widget _illustration(double side) => TweenAnimationBuilder<double>(
        duration: Duration(milliseconds: reduce ? 0 : 620),
        curve: Curves.easeOutBack,
        tween: Tween(begin: 0, end: 1),
        builder: (_, v, child) => Transform.scale(scale: v, child: child),
        child: AnimatedBuilder(
          animation: Listenable.merge([pulse, burst, hold]),
          builder: (_, __) => _art(side, reduce ? 0 : pulse.value,
              reduce && !waiting ? 1 : burst.value),
        ),
      );

  Widget _body(BuildContext context, BoxConstraints box) {
    final side = math.min(box.maxWidth, box.maxHeight * .63);
    return SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          _illustration(side),
          AnimatedBuilder(
              animation: burst,
              builder: (_, __) {
                final (title, detail) =
                    _copy(reduce && !waiting ? 1 : burst.value);
                return Column(children: [
                  Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              fontSize: 34,
                              height: 1.15))),
                  const SizedBox(height: 12),
                  Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Text(detail,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                              fontSize: 18))),
                ]);
              }),
          if (scene == Scene.bonus) _countdown(),
          const SizedBox(height: 16),
        ]),
      ),
    );
  }

  Widget _progress() => SizedBox(
      height: 52,
      child: Center(
          child: AnimatedBuilder(
        animation: hold,
        builder: (_, __) => LinearProgressIndicator(
            value: hold.value,
            borderRadius: BorderRadius.circular(10),
            minHeight: 10,
            color: Colors.white,
            backgroundColor: Colors.white24),
      )));

  @override
  Widget build(BuildContext context) {
    final base = Color.lerp(color, Colors.black, .2)!;
    return Scaffold(
        body: DecoratedBox(
      decoration: BoxDecoration(
          gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(color, chest?.light ?? Colors.white, .16)!,
          color,
          base
        ],
      )),
      child: SafeArea(
          child: Center(
              child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(children: [
          _header(),
          Expanded(child: LayoutBuilder(builder: _body)),
          Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: waiting
                  ? _progress()
                  : _Action('Davam et', base, widget.next)),
        ]),
      ))),
    ));
  }
}
