import 'achievement_definitions.dart';
import 'achievement_store.dart';

typedef MedalGoal = (AchievementId, int, String);

enum Medal {
  start('İzi ilə ilk addım', 'izi_map_wave', [
    (AchievementId.quizExplorer, 1, 'İlk testini bitir'),
  ]),
  aim('Sərrast', 'mascot_fox_celebrate', [
    (AchievementId.perfectionist, 1, 'Bir testi 100% nəticə ilə bitir'),
  ]),
  orbit('Ulduz ovçusu', 'izi_map_star', [
    (AchievementId.starCollector, 15, 'Testlərdən 15 ulduz topla'),
  ]),
  rhythm('Öz ritmində', 'mascot_fox', [
    (AchievementId.streakKeeper, 3, '3 günlük seriya qur'),
    (AchievementId.dailyDisciplined, 2, '2 gün gündəlik hədəfə çat'),
  ]),
  reader('Kitab qurdu', 'izi_map_read', [
    (AchievementId.topicConqueror, 3, '3 mövzu tamamla'),
    (AchievementId.mastery, 5, '5 fərqli testdə 3 ulduz qazan'),
  ]),
  retry('Əzmkarlıq', 'mascot_fox_study', [
    (AchievementId.mistakeFixer, 10, '10 səhvi düzəlt'),
    (AchievementId.perfectionist, 3, '3 fərqli testdə 100% nəticə göstər'),
  ]),
  sprint('Sürətli start', 'izi_map_star', [
    (AchievementId.correct, 50, 'Bir gündə 50 düzgün cavab ver'),
  ]),
  week('Yeddi zirvə', 'izi_map_wave', [
    (AchievementId.goalRun, 7, '7 gün ardıcıl gündəlik hədəfə çat'),
  ]),
  scholar('Bilik ustası', 'izi_map_read', [
    (AchievementId.wisdom, 500, 'Ümumilikdə 500 düzgün cavab ver'),
    (AchievementId.topicConqueror, 10, '10 mövzu tamamla'),
  ]),
  galaxy('Ulduz dəstəsi', 'izi_map_star', [
    (AchievementId.starCollector, 100, 'Testlərdən 100 ulduz topla'),
    (AchievementId.perfectionist, 10, '10 fərqli testdə 100% nəticə göstər'),
  ]),
  marathon('Marafonçu', 'mascot_fox', [
    (AchievementId.streakKeeper, 30, '30 günlük seriya qur'),
    (AchievementId.dailyDisciplined, 20, '20 gün gündəlik hədəfə çat'),
  ]),
  legend('HazırOl əfsanəsi', 'mascot_fox_celebrate', [
    (AchievementId.topicConqueror, 20, '20 mövzu tamamla'),
    (AchievementId.mastery, 50, '50 fərqli testdə 3 ulduz qazan'),
    (AchievementId.wisdom, 1000, 'Ümumilikdə 1000 düzgün cavab ver'),
  ]);

  const Medal(this.title, this.image, this.goals);
  final String title;
  final String image;
  final List<MedalGoal> goals;

  bool qualifies(AchievementReport report) =>
      goals.every((g) => report.byId(g.$1).value >= g.$2);

  static final _byName = values.asNameMap();

  static Set<Medal> earned(AchievementReport report, Set<String> saved) => {
        for (final id in saved)
          if (_byName[id] case final medal?) medal,
        for (final m in values)
          if (m.qualifies(report)) m
      };
}
