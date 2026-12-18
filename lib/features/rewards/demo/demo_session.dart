import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/sounds.dart';

enum Chest {
  wood('Taxta', 10, Color(0xffdf7739), Color(0xff743523), Sfx.chestOpen),
  silver('Gümüş', 25, Color(0xffafdafa), Color(0xff385b92), Sfx.star2),
  gold('Qızıl', 50, Color(0xffffb712), Color(0xffb14a14), Sfx.coinCollect),
  epic('Epik', 100, Color(0xffac69ff), Color(0xff4a1c96), Sfx.xpGain),
  legendary(
      'Əfsanəvi', 200, Color(0xff26c8ff), Color(0xff133a9c), Sfx.lessonPerfect);

  const Chest(this.label, this.coins, this.light, this.dark, this.sound);
  final String label;
  final int coins;
  final Color light, dark;
  final Sfx sound;
  bool get bonus => this == gold || this == epic || this == legendary;
}

enum Scene {
  stars('Test nəticəsi', Color(0xff005daa), Sfx.lessonComplete),
  xp('Təcrübə xalları', Color(0xff8043ca), Sfx.xpCount, RewardMotion.xp),
  streak('Gün seriyası', Color(0xffc64119), Sfx.streakFire, RewardMotion.flame),
  goal('Gündəlik hədəf', Color(0xff008665), Sfx.dailyGoalComplete,
      RewardMotion.goal),
  medal('Yeni nailiyyət', Color(0xffb2500b), Sfx.lessonPerfect,
      RewardMotion.medal),
  level('Səviyyə artımı', Color(0xff2760cc), Sfx.star3, RewardMotion.level),
  rank('Rütbə artımı', Color(0xff6730be), Sfx.iziWhistle, RewardMotion.rankUp),
  chest('Sandıq', Color(0xff233374), Sfx.chestOpen),
  coins('Sikkələr', Color(0xffa9530b), Sfx.coinCollect, RewardMotion.coin),
  bonus('İkiqat XP', Color(0xff6127a9), Sfx.xpGain),
  five('5 düzgün cavab', Color(0xffce4c19), Sfx.combo5, RewardMotion.comboFive),
  ten('10 düzgün cavab', Color(0xffb53c21), Sfx.streakFire,
      RewardMotion.comboTen);

  const Scene(this.title, this.color, this.sound, [this.motion]);
  final String title;
  final Color color;
  final Sfx sound;
  final RewardMotion? motion;
  bool get combo => this == five || this == ten;
}

typedef StepData = ({Scene scene, Chest? chest});
StepData step(Scene scene, [Chest? chest]) => (scene: scene, chest: chest);

/// A single preview run. No account, storage, network or production wallet.
class DemoSession {
  DemoSession({this.startXp = 300, this.initialCoins = 120});
  final int startXp, initialCoins;
  int earnedXp = 0;
  int coins = 0;
  Duration bonusEnd = Duration.zero;
  final _opened = <int>{};
  final _correct = <int>{};

  static int level(int xp) {
    var level = 1;
    for (final (count, cost) in [(5, 100), (5, 200), (10, 500), (20, 1000)]) {
      if (xp < count * cost) return level + xp ~/ cost;
      xp -= count * cost;
      level += count;
    }
    return level + xp ~/ 2000;
  }

  int get currentLevel => level(startXp + earnedXp);
  Duration remaining(Duration now) =>
      now < bonusEnd ? bonusEnd - now : Duration.zero;

  void answer(int question, Duration at) {
    final base = _correct.add(question) ? 10 : 2;
    earnedXp += base * (at < bonusEnd ? 2 : 1);
  }

  void open(int index, Chest chest, Duration now) {
    if (!_opened.add(index)) return;
    coins += chest.coins;
    if (chest.bonus) {
      bonusEnd = now + remaining(now) + const Duration(minutes: 15);
    }
  }

  // The sample learner completes a topic, daily goal and 30-day streak.
  // Rank is a fixture, not a replacement for the server's rank thresholds.
  List<StepData> perfectTest() {
    for (var i = 0; i < 10; i++) {
      answer(i, Duration.zero);
    }
    final before = level(startXp);
    final levels = [for (int l = before + 1; l <= currentLevel; l++) l];
    coins += levels.where((l) => l % 5 != 0).length * 5;
    return [
      step(Scene.stars),
      step(Scene.xp),
      step(Scene.streak),
      step(Scene.goal),
      step(Scene.medal),
      if (levels.isNotEmpty) step(Scene.level),
      step(Scene.rank),
      step(Scene.chest, Chest.silver),
      for (final l in levels)
        if (l % 5 == 0) step(Scene.chest, Chest.gold),
      step(Scene.chest, Chest.epic),
      step(Scene.chest, Chest.legendary),
      step(Scene.coins),
      step(Scene.bonus)
    ];
  }
}
