import 'package:hazirol_mobile/core/design_system/widgets/chest_hold_hint.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reveal_action.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'demo_session.dart';
import '../highlight_player.dart';
import '../highlights.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_art.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

part 'reward_stage.dart';

class RewardDemo extends StatelessWidget {
  const RewardDemo({super.key});

  void _show(BuildContext context, {Chest? chest, Scene? scene}) {
    final session = DemoSession();
    final steps = <StepData>[];
    if (chest != null) {
      steps.addAll([
        step(Scene.chest, chest),
        step(Scene.diamonds),
        if (chest.bonus) step(Scene.bonus)
      ]);
    } else if (scene != null) {
      if (scene == Scene.diamonds || scene == Scene.bonus) {
        session.open(-1, Chest.gold, Duration.zero);
      } else if (scene == Scene.xp || scene == Scene.level) {
        session.perfectTest();
      }
      steps.add(step(scene));
    } else {
      steps.addAll(session.perfectTest());
    }
    Navigator.push(context,
        MaterialPageRoute<void>(builder: (_) => _Preview(session, steps)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 26, bottom: 10),
        child: Text(text,
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w500)));
    return Scaffold(
      appBar: AppBar(title: const Text('Mükafat demosu')),
      body: SafeArea(
          child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
                    children: [
                      Container(
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(25),
                              gradient: const LinearGradient(
                                  colors: [
                                    Color(0xff392c91),
                                    Color(0xff7654e6)
                                  ],
                                  begin: Alignment.bottomLeft,
                                  end: Alignment.topRight)),
                          padding: const EdgeInsets.all(18),
                          child: Column(children: [
                            Row(children: [
                              const Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    Text('Qüsursuz test',
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontSize: AppFontSize.lg,
                                            fontWeight: FontWeight.w500)),
                                    SizedBox(height: 6),
                                    Text('10/10 nəticə · 30 günlük seriya',
                                        style: TextStyle(
                                            color: Colors.white, fontSize: AppFontSize.sm)),
                                  ])),
                              Transform.rotate(
                                  angle: .12,
                                  child: CustomPaint(
                                      size: const Size.square(92),
                                      painter: ChestArt(Chest.gold, open: 1))),
                            ]),
                            const SizedBox(height: 12),
                            _Action('Tam ardıcıllığı izlə',
                                const Color(0xff4831a7), () => _show(context)),
                          ])),
                      const SizedBox(height: 12),
                      const Text(
                          'Sınaq rejimi · Hesabındakı xallar və almazlar dəyişmir.',
                          textAlign: TextAlign.center),
                      _Tile(
                          label: 'Animasiya laboratoriyası',
                          detail: 'Sürət, təkrar və kadr vaxtı',
                          art: const Icon(Icons.slow_motion_video_rounded),
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                  builder: (_) => const AnimationLab()))),
                      heading('Animasiya kolleksiyaları'),
                      for (final group in Collection.values)
                        _Tile(
                          label: group.label,
                          detail:
                              '${HighlightItem.samples(group).length} animasiya',
                          art: group.icon(size: 32),
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                  builder: (_) => HighlightGallery(group))),
                        ),
                      heading('Sandıqlar'),
                      for (final chest in Chest.values)
                        _Tile(
                            label: '${chest.label} sandıq',
                            detail:
                                '${chest.diamonds} almaz${chest.bonus ? "  ·  15 dəq ×2 XP" : ""}',
                            onTap: () => _show(context, chest: chest),
                            art: CustomPaint(
                                size: const Size.square(64),
                                painter: ChestArt(chest))),
                      heading('Mükafat ekranları'),
                      for (final scene in Scene.values
                          .where((s) => s != Scene.chest && !s.combo))
                        _Tile(
                            label: scene.title,
                            art: _Symbol(scene, 1),
                            onTap: () => _show(context, scene: scene)),
                      heading('Test zamanı'),
                      for (final scene in [Scene.five, Scene.ten])
                        _Tile(
                            label: scene.title,
                            art: _Symbol(scene, 1),
                            onTap: () => _show(context, scene: scene)),
                    ],
                  )))),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(
      {required this.label,
      required this.art,
      required this.onTap,
      this.detail});
  final String label;
  final String? detail;
  final Widget art;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: Theme.of(context).dividerColor)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
            onTap: onTap,
            child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 4, 14, 4),
                child: Row(children: [
                  SizedBox.square(dimension: 64, child: art),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(label,
                            style: const TextStyle(
                                fontWeight: FontWeight.w500, fontSize: AppFontSize.md)),
                        if (detail != null)
                          Text(detail!,
                              style: Theme.of(context).textTheme.bodyMedium),
                      ])),
                  const Icon(Icons.chevron_right_rounded),
                ]))),
      ));
}

class _Action extends StatelessWidget {
  const _Action(this.label, this.color, this.press);
  final String label;
  final Color color;
  final VoidCallback press;
  @override
  Widget build(BuildContext context) => TactileButton(
      label: label,
      backgroundColor: Colors.white,
      shadowColor: const Color(0xffd8d9f4),
      foregroundColor: color,
      onPressed: press);
}

class _Preview extends StatefulWidget {
  const _Preview(this.session, this.steps);
  final DemoSession session;
  final List<StepData> steps;
  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  final clock = Stopwatch()..start();
  int index = 0;
  void next() {
    if (index + 1 < widget.steps.length) {
      setState(() => index++);
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.steps[index];
    if (item.scene.combo) return _QuizSample(item.scene);
    return _Stage(
        key: ValueKey(index),
        item: item,
        session: widget.session,
        clock: clock,
        index: index,
        total: widget.steps.length,
        next: next);
  }
}

class _Symbol extends StatelessWidget {
  const _Symbol(this.scene, this.t);
  final Scene scene;
  final double t;
  @override
  Widget build(BuildContext context) {
    if (scene == Scene.bonus) {
      return SvgPicture.asset('assets/images/demo_xp_flask.svg');
    }
    if (scene == Scene.stars) {
      return LayoutBuilder(
          builder: (_, box) =>
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (int i = 0; i < 3; i++)
                  Transform.translate(
                      offset: Offset(
                          0, i == 1 ? -box.maxWidth * .09 : box.maxWidth * .04),
                      child: Transform.rotate(
                          angle: (i - 1) * .21,
                          child: Transform.scale(
                              scale: Curves.elasticOut
                                  .transform(((t - i * .17) * 1.6).clamp(0, 1)),
                              child: Stack(children: [
                                for (final shadow in [true, false])
                                  Transform.translate(
                                      offset: Offset(
                                          0, shadow ? box.maxWidth * .024 : 0),
                                      child: Icon(Icons.star_rounded,
                                          size: box.maxWidth *
                                              (i == 1 ? .38 : .30),
                                          color: shadow
                                              ? const Color(0xffe78308)
                                              : const Color(0xffffdf42))),
                              ])))),
              ]));
    }
    return RewardAnimation(scene.motion!,
        controller: AlwaysStoppedAnimation(t));
  }
}

/// The next question stays actionable throughout the burst.
class _QuizSample extends StatefulWidget {
  const _QuizSample(this.scene);
  final Scene scene;
  @override
  State<_QuizSample> createState() => _QuizSampleState();
}

class _QuizSampleState extends State<_QuizSample> {
  int run = 0;
  int get target => widget.scene == Scene.five ? 5 : 10;
  @override
  void initState() {
    super.initState();
    run = target - 1;
  }

  void answer(bool correct) {
    setState(() => run = correct ? run + 1 : 0);
    AppHaptics.answer(correct, run);
    if (run == 5 || run == 10) {
      (run == 5 ? Scene.five : Scene.ten).sound.play();
    } else {
      Sfx.answer(correct, run);
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = run + 1;
    final scene = run == 5 ? Scene.five : Scene.ten;
    return Scaffold(
        appBar: AppBar(title: const Text('Sınaq sualı')),
        body: SafeArea(
            child: ListView(padding: const EdgeInsets.all(24), children: [
          SizedBox(
              height: 165,
              child: run == 5 || run == 10
                  ? TweenAnimationBuilder<double>(
                      key: ValueKey(run),
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 1800),
                      builder: (_, t, __) => Opacity(
                          opacity: 1 - ((t - .8) * 5).clamp(0, 1),
                          child: Column(children: [
                            SizedBox.square(
                                dimension: 118,
                                child: _Symbol(
                                    scene,
                                    MediaQuery.disableAnimationsOf(context)
                                        ? 1
                                        : math.min(1, t * 1.6))),
                            Text('Ardıcıl $run düzgün cavab!',
                                style: TextStyle(
                                    color: scene.color,
                                    fontWeight: FontWeight.w500)),
                          ])))
                  : null),
          Text('Düzgün cavab seriyası · $run', textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Text('$n + 2 = ?',
              style: Theme.of(context).textTheme.headlineLarge,
              textAlign: TextAlign.center),
          const SizedBox(height: 24),
          for (final value in [n + 1, n + 2, n + 3])
            Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TactileButton(
                    label: '$value',
                    variant: TactileButtonVariant.neutral,
                    onPressed: () => answer(value == n + 2))),
          TextButton(
              onPressed: () => setState(() => run = target - 1),
              child: const Text('Yenidən sına')),
        ])));
  }
}
