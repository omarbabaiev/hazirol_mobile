part of 'highlight_player.dart';

/// Preview only. Does not read or mutate a learner's rewards.
class AnimationLab extends StatefulWidget {
  const AnimationLab({super.key});
  @override
  State<AnimationLab> createState() => _LabState();
}

class _LabState extends State<AnimationLab>
    with SingleTickerProviderStateMixin {
  late final clock = AnimationController(vsync: this);
  final scenes = <Object>[
    for (final group in Collection.values) ...HighlightItem.samples(group),
    ...MascotMood.values,
    ...RewardMotion.values,
  ];
  int index = 0, run = 0, frames = 0, lateFrames = 0;
  final stats = ValueNotifier<int>(0);
  double speed = 1, peak = 0, budget = 16.67;
  bool? reduced;
  Object get scene => scenes[index];
  String title(Object s) => switch (s) {
        HighlightItem h => h.title,
        MascotMood m => switch (m) {
            MascotMood.idle => 'İzi · Gözləmə',
            MascotMood.happy => 'İzi · Sevinc',
            MascotMood.excited => 'İzi · Həyəcan',
            MascotMood.encouraging => 'İzi · Dəstək',
            MascotMood.celebrating => 'İzi · Təbrik',
            MascotMood.welcomeBack => 'İzi · Xoş gəldin',
            MascotMood.thinking => 'İzi · Düşüncə',
            MascotMood.pleading => 'İzi · Bir az da qal',
            MascotMood.hint => 'İzi · İpucu',
            MascotMood.wink => 'İzi · Göz vurma',
            MascotMood.clapping => 'İzi · Alqış',
            MascotMood.proud => 'İzi · Qürur',
            MascotMood.sleeping => 'İzi · Yuxu',
            MascotMood.wakeup => 'İzi · Oyanış',
            MascotMood.love => 'İzi · Sevgi',
            MascotMood.highFive => 'İzi · Beşlik',
            MascotMood.explaining => 'İzi · İzah',
            MascotMood.review => 'İzi · Təkrar',
            MascotMood.discovery => 'İzi · Kəşf',
            MascotMood.reading => 'İzi · Oxu',
            MascotMood.focus => 'İzi · Diqqət',
            MascotMood.perfectQuiz => 'İzi · Qüsursuz test',
            MascotMood.personalBest => 'İzi · Şəxsi rekord',
            MascotMood.goodMorning => 'İzi · Sabahın xeyir',
            MascotMood.goodNight => 'İzi · Gecən xeyrə',
            MascotMood.takeBreak => 'İzi · Fasilə',
            MascotMood.comeback => 'İzi · Qayıdış',
            MascotMood.birthday => 'İzi · Ad günü',
            MascotMood.offline => 'İzi · İnternetsiz',
            MascotMood.maintenance => 'İzi · Texniki fasilə',
            MascotMood.examReady => 'İzi · İmtahana hazırlıq',
            MascotMood.graduation => 'İzi · Məzuniyyət',
            MascotMood.journeyComplete => 'İzi · Yolun sonu'
          },
        RewardMotion motion => switch (motion) {
            RewardMotion.lessonStart => 'Dərsin başlanğıcı',
            RewardMotion.topicMastered => 'Mövzu tamamlandı',
            RewardMotion.mistakeFixed => 'Səhv düzəldi',
            RewardMotion.streakFreeze => 'Seriyanın dondurulması',
            RewardMotion.streakUnfreeze => 'Seriyanın bərpası',
            RewardMotion.streakMilestone365 => '365 gün',
            RewardMotion.diamondWallet => 'Almaz balansı',
            RewardMotion.diamondSpend => 'Almaz xərcləmə',
            RewardMotion.mysteryGift => 'Gizli hədiyyə',
            RewardMotion.legendaryChest => 'Əfsanəvi sandıq',
            RewardMotion.badgeCollection => 'Nişanlar',
            RewardMotion.comboFive => '5 düzgün cavab',
            RewardMotion.comboTen => '10 düzgün cavab',
            RewardMotion.chestIdle => 'Sandıq gözləyir',
            RewardMotion.chestPress => 'Sandığa toxunuş',
            RewardMotion.chestOpen => 'Sandıq açılır',
            RewardMotion.burst => 'Mükafat partlayışı',
            RewardMotion.flame => 'Alov',
            RewardMotion.week => '7 gün',
            RewardMotion.month => '30 gün',
            RewardMotion.hundred => '100 gün',
            RewardMotion.repair => 'Seriyanın təmiri',
            RewardMotion.goal => 'Gündəlik hədəf',
            RewardMotion.correct => 'Düzgün cavab',
            RewardMotion.encourage => 'Ruhlandırma',
            RewardMotion.level => 'Səviyyə artımı',
            RewardMotion.topic => 'Mövzu açıldı',
            RewardMotion.medal => 'Medal',
            RewardMotion.rankUp => 'Yüksəliş',
            RewardMotion.rankDown => 'Geriləmə',
            RewardMotion.diamond => 'Almaz toplama',
            RewardMotion.xp => 'XP toplama',
            RewardMotion.loading => 'Yükləmə',
            RewardMotion.refresh => 'Yeniləmə',
            RewardMotion.empty => 'Boş səhifə',
            RewardMotion.celebration => 'Təbrik'
          },
        _ => '',
      };
  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_measure);
  }

  void _measure(List<FrameTiming> times) {
    if (!mounted ||
        !clock.isAnimating ||
        ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    for (final f in times) {
      final ms = math.max(
              f.buildDuration.inMicroseconds, f.rasterDuration.inMicroseconds) /
          1000;
      peak = math.max(peak, ms);
      if (ms > budget) lateFrames++;
      frames++;
    }
    stats.value = frames;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final hz = View.of(context).display.refreshRate;
    budget = 1000 / (hz > 0 ? hz : 60);
    final next = MediaQuery.disableAnimationsOf(context);
    if (next != reduced) {
      reduced = next;
      _restart();
    }
  }

  void _restart() {
    run++;
    frames = lateFrames = 0;
    peak = 0;
    clock.stop();
    clock.value = reduced! ? 1 : 0;
    if (scene is HighlightItem) _start(const Duration(seconds: 3));
  }

  void _start(Duration duration) {
    if (reduced!) return;
    clock.duration = duration * (1 / speed);
    clock.forward(from: 0);
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_measure);
    stats.dispose();
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = scene;
    final generation = run;
    return Scaffold(
        appBar: AppBar(title: const Text('Animasiya laboratoriyası')),
        body: SafeArea(
            child: Column(children: [
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: DropdownButton<int>(
                  isExpanded: true,
                  value: index,
                  items: [
                    for (final (i, o) in scenes.indexed)
                      DropdownMenuItem(
                          value: i,
                          child:
                              Text(title(o), overflow: TextOverflow.ellipsis))
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        index = v;
                        _restart();
                      });
                    }
                  })),
          Expanded(
              child: ColoredBox(
                  color: const Color(0xff111925),
                  child: Center(
                      child: RepaintBoundary(
                          key: ValueKey(run),
                          child: AspectRatio(
                              aspectRatio: 1,
                              child: s is HighlightItem
                                  ? AnimatedBuilder(
                                      animation: clock,
                                      builder: (_, __) =>
                                          _HighlightArt(s, clock.value))
                                  : Lottie.asset(
                                      s is MascotMood
                                          ? 'assets/animations/${s.asset}.json'
                                          : (s as RewardMotion).path,
                                      controller: clock, onLoaded: (c) {
                                      if (mounted && generation == run) {
                                        if (reduced! && s is MascotMood) {
                                          clock.value = s.poster;
                                        } else {
                                          _start(c.duration);
                                        }
                                      }
                                    })))))),
          ValueListenableBuilder<int>(
              valueListenable: stats,
              builder: (_, __, ___) => Text(
                  '$frames kadr · $lateFrames gecikmə · ${peak.toStringAsFixed(1)} ms',
                  textAlign: TextAlign.center)),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(
                tooltip: 'Əvvəlki',
                icon: const Icon(Icons.skip_previous_rounded),
                onPressed: () => setState(() {
                      index = (index - 1) % scenes.length;
                      _restart();
                    })),
            DropdownButton<double>(
                value: speed,
                items: [
                  for (final rate in [.25, .5, 1.0, 1.5, 2.0])
                    DropdownMenuItem(value: rate, child: Text('$rate×'))
                ],
                onChanged: reduced!
                    ? null
                    : (rate) => setState(() {
                          speed = rate!;
                          _restart();
                        })),
            IconButton(
                tooltip: 'Təkrar oynat',
                icon: const Icon(Icons.replay_rounded),
                onPressed: () => setState(_restart)),
            IconButton(
                tooltip: 'Növbəti',
                icon: const Icon(Icons.skip_next_rounded),
                onPressed: () => setState(() {
                      index = (index + 1) % scenes.length;
                      _restart();
                    })),
          ])
        ])));
  }
}
