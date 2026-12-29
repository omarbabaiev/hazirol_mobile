import 'package:hazirol_mobile/features/achievements/achievement_definitions.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/features/achievements/achievement_store.dart';
import 'package:hazirol_mobile/features/leaderboard/league_header.dart';

enum Collection {
  leagues('Liqalar', Icons.emoji_events_rounded, Color(0xff7140bd)),
  standings('Reytinq', Icons.leaderboard_rounded, Color(0xff1163ba)),
  streaks('Seriyalar', null, AppColors.streakShadow),
  learning('Öyrənmə yolu', Icons.school_rounded, Color(0xff007764)),
  izi('İzi reaksiyaları', Icons.pets_rounded, Color(0xff9b387a));

  const Collection(this.label, this._icon, this.color);
  final String label;
  final IconData? _icon;
  final Color color;

  Widget icon({double size = 24}) => this == Collection.streaks
      ? AppSvgIcon(AppIconAssets.streakFlame, size: size)
      : Icon(_icon, color: color, size: size);
}

enum Highlight {
  promotion(Collection.leagues, 'Yeni liqa', '', Sfx.lessonPerfect),
  climb(Collection.standings, 'Reytinqdə yüksəliş', '', Sfx.xpGain),
  podium(Collection.standings, 'İlk üçlük', '', Sfx.lessonPerfect),
  winner(Collection.standings, 'Həftənin qalibi',
      'Həftəni birinci yerdə bitirdin!', Sfx.lessonPerfect),
  summary(Collection.standings, 'Həftənin yekunu',
      '7 gün ərzində qazandığın nəticələr', Sfx.lessonComplete),
  week(Collection.streaks, '7 günlük seriya',
      'Bir həftədir hər gün məşq edirsən!', Sfx.streakFire,
      motion: RewardMotion.week),
  month(Collection.streaks, '30 günlük seriya', 'Əfsanəvi sandıq qazandın!',
      Sfx.chestOpen,
      motion: RewardMotion.month),
  hundred(Collection.streaks, '100 günlük seriya',
      '100 gündür öyrənməyə davam edirsən!', Sfx.streakFire,
      motion: RewardMotion.hundred),
  year(Collection.streaks, '365 günlük seriya', 'Bir il fasiləsiz məşq!',
      Sfx.lessonPerfect,
      motion: RewardMotion.streakMilestone365),
  freeze(Collection.streaks, 'Seriya donduruldu',
      'Buz qalxanı seriyanı qoruyur.', Sfx.uiPopupOpen,
      motion: RewardMotion.streakFreeze),
  restore(Collection.streaks, 'Seriya bərpa olundu', 'Alovun yenidən yanır!',
      Sfx.streakFire,
      motion: RewardMotion.streakUnfreeze),
  answers(Collection.learning, 'Əla iş!', 'Növbəti testə hazırsan!', Sfx.star3,
      mood: MascotMood.clapping),
  first(Collection.learning, 'İlk test', 'İlk medalını qazandın!', Sfx.star1,
      motion: RewardMotion.medal, mood: MascotMood.highFive),
  topic(Collection.learning, 'Yeni mövzu', 'Növbəti dərsin kilidi açıldı!',
      Sfx.star2,
      motion: RewardMotion.topic),
  subject(Collection.learning, 'Fənn tamamlandı', 'Bütün mövzuları bitirdin!',
      Sfx.lessonPerfect,
      motion: RewardMotion.topicMastered, mood: MascotMood.graduation),
  record(Collection.learning, 'Şəxsi rekord',
      'Əvvəlki nəticəni yaxşılaşdırdın!', Sfx.star3,
      mood: MascotMood.personalBest),
  corrected(Collection.learning, 'Bütün səhvlər düzəldi',
      'Səhv etdiyin sualları yenidən həll etdin.', Sfx.quizCorrect,
      motion: RewardMotion.mistakeFixed),
  tasks(Collection.learning, 'Günün tapşırıqları',
      'Bütün tapşırıqları tamamladın!', Sfx.dailyGoalComplete),
  badge(Collection.learning, 'Yeni nişan', 'Nişan kolleksiyana əlavə olundu.',
      Sfx.star3,
      motion: RewardMotion.badgeCollection),
  correct(Collection.learning, 'Düzgün cavab', 'Düz tapdın!', Sfx.quizCorrect,
      motion: RewardMotion.correct),
  wrong(Collection.learning, 'Səhv cavab', 'Bir də cəhd et!', Sfx.quizWrong,
      motion: RewardMotion.encourage),
  xp(Collection.learning, 'XP toplama', 'Xallar hesabına əlavə olundu.',
      Sfx.xpCount,
      motion: RewardMotion.xp),
  spend(Collection.learning, 'Almaz xərcləmə', '20 almaz istifadə etdin.',
      Sfx.diamondCollect,
      motion: RewardMotion.diamondSpend),
  progress(Collection.learning, 'Dərsin gedişi',
      'İrəliləyişin yadda saxlanıldı.', Sfx.lessonComplete,
      motion: RewardMotion.lessonStart),
  ready(Collection.learning, 'Sandıq hazırdır', 'Mükafatını götürə bilərsən!',
      Sfx.chestHold,
      motion: RewardMotion.chestIdle),
  warning(Collection.learning, 'Son 60 saniyə',
      'İkiqat XP vaxtı bitmək üzrədir.', Sfx.quizHint),
  expired(Collection.learning, 'Bonus bitdi', 'Cavabların adi XP qazandırır.',
      Sfx.uiPopupOpen),
  lift(
      Collection.izi, 'İzi və kubok', 'Yeni liqaya xoş gəldin!', Sfx.iziWhistle,
      mood: MascotMood.proud),
  jump(Collection.izi, 'Sevinc sıçrayışı', 'Qüsursuz nəticə!', Sfx.iziHello,
      mood: MascotMood.perfectQuiz),
  curious(
      Collection.izi, 'Sandıqda nə var?', 'Gəl, birlikdə baxaq!', Sfx.iziWink,
      mood: MascotMood.discovery),
  crown(Collection.izi, 'Birincilik tacı', 'Bu həftənin lideri sənsən!',
      Sfx.lessonPerfect,
      mood: MascotMood.proud),
  sad(Collection.izi, 'Seriya qırıldı', 'Sabah yenidən başlaya bilərik.',
      Sfx.quizHint,
      mood: MascotMood.takeBreak),
  relief(Collection.izi, 'Rahat nəfəs', 'Seriyanı xilas etdin!', Sfx.iziWink,
      mood: MascotMood.comeback),
  clap(Collection.izi, 'Alqışlar', 'Yeni rekorduna görə təbriklər!',
      Sfx.iziWhistle,
      mood: MascotMood.clapping),
  encourage(Collection.izi, 'İzi dəstək verir', 'Səhvlər öyrənməyə kömək edir.',
      Sfx.iziSpeech,
      mood: MascotMood.thinking),
  welcome(Collection.izi, 'Yenidən xoş gəldin!', 'İzi səni gözləyirdi.',
      Sfx.iziHello,
      mood: MascotMood.welcomeBack);

  const Highlight(this.group, this.title, this.detail, this.sound,
      {this.motion, this.mood});
  final Collection group;
  final String title, detail;
  final Sfx sound;
  final RewardMotion? motion;
  final MascotMood? mood;
}

class HighlightItem {
  const HighlightItem(this.effect,
      {this.from = 0,
      this.to = 0,
      this.sample = true,
      this.recordSuffix = '%',
      this.customTitle,
      this.customDetail,
      this.board,
      this.leagueXp,
      this.previousLeague,
      this.previousTier = 0,
      this.badgeProgress});
  final LeaderboardBoardData? board;
  final int? leagueXp;
  final Highlight effect;
  final int from, to;
  final bool sample;
  final String recordSuffix;
  final String? customTitle, customDetail;
  final AchievementProgress? badgeProgress;
  final int previousTier;
  final League? previousLeague;
  League get league => League.resolve(
      to,
      board?.myRankTier ??
          board?.entries
              .where((row) => row.isCurrentUser)
              .firstOrNull
              ?.rankTier);

  // The XP counter runs between 8% and 56% of the promotion timeline.
  double get unlockAt {
    if (previousLeague != null) return .56;
    if (to <= from || League.forXp(from) == league) return 0;
    final threshold = (league.xp - from) / (to - from);
    return (.08 + .48 * threshold).clamp(.24, .56);
  }

  String get title =>
      customTitle ??
      (effect == Highlight.promotion ? '${league.name} liqası' : effect.title);
  String get detail =>
      customDetail ??
      switch (effect) {
        Highlight.promotion when from == to => 'Hazırkı liqan · $to XP',
        Highlight.promotion => league == League.bronze
            ? 'İlk kubokunu qazandın!'
            : 'Təbriklər! ${league.name} liqasına keçdin!',
        Highlight.climb => '${from - to} pillə yüksəldin!',
        Highlight.podium => 'Reytinqdə $from → $to',
        Highlight.month when !sample => '30 gündür hər gün məşq edirsən!',
        Highlight.first when !sample => 'İlk testini bitirdin!',
        _ => effect.detail
      };

  static List<HighlightItem> samples(Collection group) {
    if (group == Collection.leagues) {
      return [
        for (final l in League.values)
          HighlightItem(Highlight.promotion,
              from: l.index == 0 ? 0 : l.xp - 20, to: l.xp + 10)
      ];
    }
    return [
      for (final e in Highlight.values.where((e) => e.group == group))
        switch (e) {
          Highlight.badge => HighlightItem(e,
              previousTier: 1,
              badgeProgress: AchievementProgress(
                  spec: AchievementCatalog.all.first,
                  value: AchievementCatalog.all.first.tiers[1].target)),
          Highlight.answers => const HighlightItem(Highlight.answers, to: 15),
          Highlight.jump => const HighlightItem(Highlight.jump, to: 10),
          Highlight.corrected =>
            const HighlightItem(Highlight.corrected, to: 5),
          Highlight.record =>
            const HighlightItem(Highlight.record, from: 80, to: 100),
          Highlight.climb => const HighlightItem(Highlight.climb,
              from: 9,
              to: 6,
              board: LeaderboardBoardData(
                  period: LeaderboardPeriod.weekly,
                  myPosition: 6,
                  myXp: 250,
                  isMock: true,
                  entries: [
                    LeaderboardEntry(
                        id: 'a', name: 'Ayan', position: 5, xp: 275),
                    LeaderboardEntry(
                        id: 'b', name: 'Murad', position: 7, xp: 237),
                    LeaderboardEntry(
                        id: 'c', name: 'Lalə', position: 8, xp: 201),
                  ])),
          Highlight.podium =>
            const HighlightItem(Highlight.podium, from: 5, to: 2),
          _ => HighlightItem(e)
        }
    ];
  }
}
