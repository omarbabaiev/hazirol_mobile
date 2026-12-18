import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';

typedef _Award = ({
  String title,
  String image,
  int value,
  int target,
  String unit
});

class ProfileAchievements extends StatelessWidget {
  const ProfileAchievements(
      {super.key,
      required this.tests,
      required this.xp,
      required this.streak,
      this.expanded = false});
  final int tests, xp, streak;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final awards = <_Award>[
      (
        title: 'İlk test',
        image: 'ilktest',
        value: tests,
        target: 1,
        unit: 'test'
      ),
      (
        title: 'Bir həftə',
        image: 'streak7',
        value: streak,
        target: 7,
        unit: 'gün ardıcıl'
      ),
      (
        title: 'XP ustası',
        image: '1000xp',
        value: xp,
        target: 1000,
        unit: 'XP'
      ),
      (
        title: 'Test ustası',
        image: '50test',
        value: tests,
        target: 50,
        unit: 'test'
      ),
      (
        title: 'Davamlılıq',
        image: 'medal_gold_front',
        value: streak,
        target: 30,
        unit: 'gün ardıcıl'
      ),
      (title: 'Zəfər', image: 'zefer', value: xp, target: 5000, unit: 'XP'),
    ];
    final earned = awards.where((a) => a.value >= a.target).length;
    if (!expanded) {
      void open() => Navigator.push(
          context,
          MaterialPageRoute<void>(
              builder: (_) => ProfileAchievements(
                  tests: tests, xp: xp, streak: streak, expanded: true)));
      return InkWell(
          onTap: open,
          child: Column(children: [
            Row(children: [
              Expanded(child: Text('Nailiyyətlər', style: text.titleLarge)),
              Text('$earned / ${awards.length}',
                  style: text.labelLarge?.copyWith(color: p.muted)),
              Icon(Icons.chevron_right_rounded, color: p.muted)
            ]),
            const SizedBox(height: 14),
            Row(children: [
              for (final a in awards.take(4))
                Expanded(
                    child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: _Medal(a)))
            ]),
          ]));
    }
    final records = [
      (AppIconAssets.iziStreakFox, '$streak gün', 'Ən uzun seriya'),
      (AppIconAssets.xpGem, '$xp XP', 'Ümumi təcrübə'),
      (AppIconAssets.nodeBook, '$tests test', 'Bitirilən testlər')
    ];
    return Scaffold(
        appBar: AppBar(centerTitle: true, title: const Text('Nailiyyətlər')),
        body: SafeArea(
            child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 20),
                children: [
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text('Şəxsi nəticələr', style: text.titleLarge)),
              const SizedBox(height: 14),
              SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(left: 20, right: 8, bottom: 5),
                  child: Row(children: [
                    for (final r in records)
                      Container(
                          width: 154,
                          margin: const EdgeInsets.only(right: 12),
                          padding: const EdgeInsets.symmetric(
                              vertical: 18, horizontal: 6),
                          decoration: BoxDecoration(
                              border: Border.all(color: p.border, width: 2),
                              borderRadius: BorderRadius.circular(18),
                              color: p.canvas,
                              boxShadow: [
                                BoxShadow(
                                    color: p.border, offset: const Offset(0, 3))
                              ]),
                          child: Column(children: [
                            AppSvgIcon(r.$1, size: 74),
                            const SizedBox(height: 10),
                            Text(r.$2, style: text.titleLarge),
                            Text(r.$3,
                                textAlign: TextAlign.center,
                                style:
                                    text.bodyMedium?.copyWith(color: p.muted))
                          ])),
                  ])),
              Padding(
                  padding: const EdgeInsets.fromLTRB(20, 26, 20, 18),
                  child: Text('Medallar  ·  $earned / ${awards.length}',
                      style: text.titleLarge)),
              LayoutBuilder(builder: (context, c) {
                final columns = (c.maxWidth /
                        (106 * MediaQuery.textScalerOf(context).scale(1)))
                    .floor()
                    .clamp(2, 5);
                return Wrap(runSpacing: 24, children: [
                  for (final a in awards)
                    SizedBox(
                        width: c.maxWidth / columns,
                        child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Column(children: [
                              _Medal(a),
                              const SizedBox(height: 10),
                              Text(a.title,
                                  textAlign: TextAlign.center,
                                  style: text.titleMedium),
                              Text(
                                  '${math.min(a.value, a.target)} / ${a.target} ${a.unit}',
                                  textAlign: TextAlign.center,
                                  style:
                                      text.bodySmall?.copyWith(color: p.muted)),
                              const SizedBox(height: 8),
                              ChunkyProgressBar(
                                  value: (a.value / a.target).clamp(0.0, 1.0),
                                  color: p.primary),
                            ])))
                ]);
              }),
            ])));
  }
}

class _Medal extends StatelessWidget {
  const _Medal(this.award);
  final _Award award;
  @override
  Widget build(BuildContext context) {
    final locked = award.value < award.target;
    final p = context.palette;
    return Semantics(
        label: '${award.title}, ${locked ? "kilidli" : "qazanılıb"}',
        child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 108),
            child: AspectRatio(
                aspectRatio: 1,
                child: Stack(
                    alignment: Alignment.center,
                    fit: StackFit.expand,
                    children: [
                      Image.asset('assets/images/${award.image}.png',
                          color: locked ? p.border : null, cacheWidth: 300),
                      if (locked)
                        FractionallySizedBox(
                            widthFactor: .4,
                            heightFactor: .4,
                            child: FittedBox(
                                child:
                                    Icon(Icons.lock_rounded, color: p.muted))),
                    ]))));
  }
}
