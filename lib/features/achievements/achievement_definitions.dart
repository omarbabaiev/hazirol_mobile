import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';

enum AchievementId {
  quizExplorer,
  perfectionist,
  starCollector,
  topicConqueror,
  streakKeeper,
  leagueClimber,
  dailyDisciplined,
  mistakeFixer,
  chestHunter,
  answered,
  correct,
  goalRun,
  topics,
  variety,
  triple,
  flawless,
  mastery,
  comeback,
  days,
  wisdom,
  doubleChest,
  weekCorrect,
  weekStars,
  weekPerfect,
  weekDays,
  weekTopics,
  weekImproved,
  recoveries,
  steadyWeeks,
  strongDays,
}

enum BadgeFrameShape {
  shield,
  hexagon,
  rosette,
  medallion,
}

@immutable
class AchievementTierSpec {
  const AchievementTierSpec({
    required this.level,
    required this.target,
    required this.title,
    required this.requirement,
  });

  final int level;
  final int target;
  final String title;
  final String requirement;
}

@immutable
class AchievementSpec {
  const AchievementSpec({
    required this.id,
    required this.title,
    required this.description,
    required this.unit,
    required this.svgAsset,
    required this.primaryColor,
    required this.shadowColor,
    required this.tintLight,
    required this.tintDark,
    required this.frameShape,
    required this.tiers,
  });

  final AchievementId id;
  final String title;
  final String description;
  final String unit;
  final String svgAsset;
  final Color primaryColor;
  final Color shadowColor;
  final Color tintLight;
  final Color tintDark;
  final BadgeFrameShape frameShape;
  final List<AchievementTierSpec> tiers;

  Color tint(Brightness brightness) =>
      brightness == Brightness.dark ? tintDark : tintLight;
}

abstract final class AchievementCatalog {
  static const List<AchievementSpec> all = [
    AchievementSpec(
      id: AchievementId.quizExplorer,
      title: 'İlk test',
      description: 'Müxtəlif mövzularda testləri bitirib təcrübə topla.',
      unit: 'test',
      svgAsset: AppIconAssets.achQuiz,
      primaryColor: AppColors.secondary,
      shadowColor: AppColors.secondaryDark,
      tintLight: Color(0xFFD5F5F1),
      tintDark: Color(0xFF103537),
      frameShape: BadgeFrameShape.shield,
      tiers: [
        AchievementTierSpec(
          level: 1,
          target: 1,
          title: 'İlk test',
          requirement: 'İlk testini tamamla',
        ),
        AchievementTierSpec(
          level: 2,
          target: 5,
          title: 'Sınaqçı',
          requirement: '5 fərqli testdə ən azı 50% nəticə göstər',
        ),
        AchievementTierSpec(
          level: 3,
          target: 10,
          title: 'Test ustası',
          requirement: '10 fərqli testdə ən azı 50% nəticə göstər',
        ),
      ],
    ),
    AchievementSpec(
      id: AchievementId.perfectionist,
      title: 'Qüsursuz zəka',
      description: 'Testləri səhvsiz, 100% nəticə ilə tamamla.',
      unit: 'qüsursuz test',
      svgAsset: AppIconAssets.achPerfect,
      primaryColor: AppColors.info,
      shadowColor: Color(0xFF0369A1),
      tintLight: Color(0xFFE0F2FE),
      tintDark: Color(0xFF112C44),
      frameShape: BadgeFrameShape.hexagon,
      tiers: [
        AchievementTierSpec(
          level: 1,
          target: 1,
          title: 'Dəqiq başlanğıc',
          requirement: '1 testdə 100% nəticə göstər',
        ),
        AchievementTierSpec(
          level: 2,
          target: 3,
          title: 'Səhvsiz ritm',
          requirement: '3 fərqli testdə 100% nəticə göstər',
        ),
        AchievementTierSpec(
          level: 3,
          target: 6,
          title: 'Qüsursuz usta',
          requirement: '6 fərqli testdə 100% nəticə göstər',
        ),
      ],
    ),
    AchievementSpec(
      id: AchievementId.starCollector,
      title: 'Ulduz ovçusu',
      description: 'Yüksək ballarla testlərdən ulduzlar topla.',
      unit: 'ulduz',
      svgAsset: AppIconAssets.achStars,
      primaryColor: AppColors.primary,
      shadowColor: AppColors.primaryShadow,
      tintLight: Color(0xFFFFF4D4),
      tintDark: Color(0xFF332A14),
      frameShape: BadgeFrameShape.rosette,
      tiers: [
        AchievementTierSpec(
          level: 1,
          target: 6,
          title: 'İlk parıltı',
          requirement: 'Cəmi 6 test ulduzu qazan',
        ),
        AchievementTierSpec(
          level: 2,
          target: 15,
          title: 'Parlaq nəticə',
          requirement: 'Cəmi 15 test ulduzu qazan',
        ),
        AchievementTierSpec(
          level: 3,
          target: 25,
          title: 'Ulduz kolleksiyası',
          requirement: 'Cəmi 25 test ulduzu qazan',
        ),
      ],
    ),
    AchievementSpec(
      id: AchievementId.topicConqueror,
      title: 'Mövzu fatehi',
      description: 'Öyrənmə yolundakı mövzuları tam mənimsə.',
      unit: 'mövzu',
      svgAsset: AppIconAssets.achTopics,
      primaryColor: AppColors.success,
      shadowColor: AppColors.successShadow,
      tintLight: Color(0xFFE5F9D6),
      tintDark: Color(0xFF193310),
      frameShape: BadgeFrameShape.shield,
      tiers: [
        AchievementTierSpec(
          level: 1,
          target: 1,
          title: 'İlk mövzu',
          requirement: '1 mövzunu tam tamamla',
        ),
        AchievementTierSpec(
          level: 2,
          target: 4,
          title: 'Yol yoldaşı',
          requirement: '4 mövzunu tam tamamla',
        ),
        AchievementTierSpec(
          level: 3,
          target: 9,
          title: 'Fənn fatehi',
          requirement: '9 mövzunu tam tamamla',
        ),
      ],
    ),
    AchievementSpec(
      id: AchievementId.streakKeeper,
      title: 'Alov qoruyucusu',
      description: 'Hər gün məşq edərək İzi alovunu söndürmə.',
      unit: 'gün',
      svgAsset: AppIconAssets.streakFlame,
      primaryColor: AppColors.streakAccent,
      shadowColor: AppColors.streakShadow,
      tintLight: Color(0xFFFFE6F0),
      tintDark: Color(0xFF48192F),
      frameShape: BadgeFrameShape.medallion,
      tiers: [
        AchievementTierSpec(
          level: 1,
          target: 3,
          title: 'Alov qığılcımı',
          requirement: '3 gün ardıcıl məşq et',
        ),
        AchievementTierSpec(
          level: 2,
          target: 7,
          title: 'Bir həftə',
          requirement: '7 gün ardıcıl məşq et',
        ),
        AchievementTierSpec(
          level: 3,
          target: 30,
          title: 'Davamlılıq',
          requirement: '30 gün ardıcıl məşq et',
        ),
      ],
    ),
    AchievementSpec(
      id: AchievementId.leagueClimber,
      title: 'Zəfər yolu',
      description: 'Düzgün cavablarla XP toplayıb İzi liqasına yüksəl.',
      unit: 'XP',
      svgAsset: AppIconAssets.achLeague,
      primaryColor: Color(0xFF7C3AED),
      shadowColor: Color(0xFF5B21B6),
      tintLight: Color(0xFFF3E8FF),
      tintDark: Color(0xFF2B1B4D),
      frameShape: BadgeFrameShape.hexagon,
      tiers: [
        AchievementTierSpec(
          level: 1,
          target: 250,
          title: 'Gümüş pillə',
          requirement: '250 XP toplayıb Gümüş liqaya çat',
        ),
        AchievementTierSpec(
          level: 2,
          target: 1000,
          title: 'Almaz zirvəsi',
          requirement: '1000 XP toplayıb Almaz liqaya çat',
        ),
        AchievementTierSpec(
          level: 3,
          target: 2500,
          title: 'HazırOl əfsanəsi',
          requirement: '2500 XP toplayıb İzi liqasına çat',
        ),
      ],
    ),
    AchievementSpec(
      id: AchievementId.dailyDisciplined,
      title: 'Hədəf çempionu',
      description: 'Gündəlik sual hədəfinə müntəzəm çat.',
      unit: 'gün',
      svgAsset: AppIconAssets.achGoal,
      primaryColor: Color(0xFFEC4899),
      shadowColor: Color(0xFFBE185D),
      tintLight: Color(0xFFFCE7F3),
      tintDark: Color(0xFF3D172E),
      frameShape: BadgeFrameShape.medallion,
      tiers: [
        AchievementTierSpec(
          level: 1,
          target: 1,
          title: 'Günün qalibi',
          requirement: 'İlk dəfə gündəlik hədəfə çat',
        ),
        AchievementTierSpec(
          level: 2,
          target: 5,
          title: 'Planlı hazırlıq',
          requirement: '5 fərqli gündə gündəlik hədəfə çat',
        ),
        AchievementTierSpec(
          level: 3,
          target: 14,
          title: 'İntizam ustası',
          requirement: '14 fərqli gündə gündəlik hədəfə çat',
        ),
      ],
    ),
    AchievementSpec(
      id: AchievementId.mistakeFixer,
      title: 'Səhv düzəldən',
      description:
          'İzi ilə təkrarda səhvlərini düzəlt və nəticəni yaxşılaşdır.',
      unit: 'düzəliş',
      svgAsset: AppIconAssets.achFix,
      primaryColor: Color(0xFF0D9488),
      shadowColor: Color(0xFF115E59),
      tintLight: Color(0xFFCCFBF1),
      tintDark: Color(0xFF0F2E2C),
      frameShape: BadgeFrameShape.shield,
      tiers: [
        AchievementTierSpec(
          level: 1,
          target: 1,
          title: 'İlk düzəliş',
          requirement: '1 səhvi düzəlt və ya test ulduzunu artır',
        ),
        AchievementTierSpec(
          level: 2,
          target: 5,
          title: 'Təhlilçi',
          requirement: '5 səhvi düzəlt və ya nəticəni yaxşılaşdır',
        ),
        AchievementTierSpec(
          level: 3,
          target: 15,
          title: 'HazırOl təkrarçısı',
          requirement: '15 səhvi düzəlt və ya nəticəni yaxşılaşdır',
        ),
      ],
    ),
    AchievementSpec(
      id: AchievementId.chestHunter,
      title: 'Xəzinə ovçusu',
      description: 'Gündəlik, hədəf və mövzu sandıqlarını kəşf et.',
      unit: 'sandıq',
      svgAsset: AppIconAssets.achChest,
      primaryColor: Color(0xFFF59E0B),
      shadowColor: Color(0xFFB45309),
      tintLight: Color(0xFFFEF3C7),
      tintDark: Color(0xFF3A290D),
      frameShape: BadgeFrameShape.rosette,
      tiers: [
        AchievementTierSpec(
          level: 1,
          target: 1,
          title: 'İlk xəzinə',
          requirement: '1 mükafat sandığı aç',
        ),
        AchievementTierSpec(
          level: 2,
          target: 4,
          title: 'Sandıq toplayan',
          requirement: '4 fərqli sandıq aç',
        ),
        AchievementTierSpec(
          level: 3,
          target: 10,
          title: 'Xəzinə ustası',
          requirement: '10 fərqli sandıq aç',
        ),
      ],
    ),
    AchievementSpec(
        id: AchievementId.answered,
        title: 'Sual marafonu',
        description: 'Boş buraxılan suallar hesaba alınmır.',
        unit: 'sual',
        svgAsset: 'assets/icons/achievements/ach_answered.svg',
        primaryColor: Color(0xff026FBB),
        shadowColor: Color(0xff08336A),
        tintLight: Color(0x4081EAFF),
        tintDark: Color(0x5508336A),
        frameShape: BadgeFrameShape.shield,
        tiers: [
          AchievementTierSpec(
              level: 1,
              target: 20,
              title: 'İsinmə',
              requirement: 'Bir gündə 20 suala cavab ver'),
          AchievementTierSpec(
              level: 2,
              target: 50,
              title: 'Yarım məsafə',
              requirement: 'Bir gündə 50 suala cavab ver'),
          AchievementTierSpec(
              level: 3,
              target: 100,
              title: 'Marafonçu',
              requirement: 'Bir gündə 100 suala cavab ver'),
        ]),
    AchievementSpec(
        id: AchievementId.correct,
        title: 'Dəqiq atış',
        description:
            'Gün ərzində bütün testlərdəki düzgün cavabların toplanır.',
        unit: 'düzgün cavab',
        svgAsset: 'assets/icons/achievements/ach_correct.svg',
        primaryColor: Color(0xff009779),
        shadowColor: Color(0xff064842),
        tintLight: Color(0x4076FFCF),
        tintDark: Color(0x55064842),
        frameShape: BadgeFrameShape.rosette,
        tiers: [
          AchievementTierSpec(
              level: 1,
              target: 15,
              title: 'Sərrast atış',
              requirement: 'Bir gündə 15 suala düzgün cavab ver'),
          AchievementTierSpec(
              level: 2,
              target: 40,
              title: 'Hədəfin mərkəzi',
              requirement: 'Bir gündə 40 suala düzgün cavab ver'),
          AchievementTierSpec(
              level: 3,
              target: 80,
              title: 'Sərrast nişançı',
              requirement: 'Bir gündə 80 suala düzgün cavab ver'),
        ]),
    AchievementSpec(
        id: AchievementId.goalRun,
        title: 'Hədəf seriyası',
        description: 'Hər gün sual hədəfinə çat və seriyanı uzat.',
        unit: 'gün',
        svgAsset: 'assets/icons/achievements/ach_goalRun.svg',
        primaryColor: Color(0xffAC428F),
        shadowColor: Color(0xff551B50),
        tintLight: Color(0x40FFB3E5),
        tintDark: Color(0x55551B50),
        frameShape: BadgeFrameShape.medallion,
        tiers: [
          AchievementTierSpec(
              level: 1,
              target: 2,
              title: 'İki addım',
              requirement: 'Ardıcıl 2 gün gündəlik hədəfə çat'),
          AchievementTierSpec(
              level: 2,
              target: 5,
              title: 'Sabit temp',
              requirement: 'Ardıcıl 5 gün gündəlik hədəfə çat'),
          AchievementTierSpec(
              level: 3,
              target: 10,
              title: 'On günlük zəfər',
              requirement: 'Ardıcıl 10 gün gündəlik hədəfə çat'),
        ]),
    AchievementSpec(
        id: AchievementId.topics,
        title: 'Xəritəçi',
        description: 'Eyni mövzu gün ərzində bir dəfə sayılır.',
        unit: 'mövzu',
        svgAsset: 'assets/icons/achievements/ach_topics.svg',
        primaryColor: Color(0xff118B9D),
        shadowColor: Color(0xff073F57),
        tintLight: Color(0x408EFFF7),
        tintDark: Color(0x55073F57),
        frameShape: BadgeFrameShape.hexagon,
        tiers: [
          AchievementTierSpec(
              level: 1,
              target: 2,
              title: 'İki cığır',
              requirement: 'Bir gündə 2 fərqli mövzuda sual cavablandır'),
          AchievementTierSpec(
              level: 2,
              target: 3,
              title: 'Yeni üfüqlər',
              requirement: 'Bir gündə 3 fərqli mövzuda sual cavablandır'),
          AchievementTierSpec(
              level: 3,
              target: 5,
              title: 'Səyyah',
              requirement: 'Bir gündə 5 fərqli mövzuda sual cavablandır'),
        ]),
    AchievementSpec(
        id: AchievementId.variety,
        title: 'Yeni yollar',
        description:
            'Hər testdən ən azı 50% nəticə ilə keç. Təkrarlar sayılmır.',
        unit: 'test',
        svgAsset: 'assets/icons/achievements/ach_variety.svg',
        primaryColor: Color(0xff6455DB),
        shadowColor: Color(0xff32247D),
        tintLight: Color(0x40C3BCFF),
        tintDark: Color(0x5532247D),
        frameShape: BadgeFrameShape.shield,
        tiers: [
          AchievementTierSpec(
              level: 1,
              target: 3,
              title: 'İlk yürüş',
              requirement: 'Bir gündə 3 fərqli testdən keç'),
          AchievementTierSpec(
              level: 2,
              target: 6,
              title: 'Kəşfiyyatçı',
              requirement: 'Bir gündə 6 fərqli testdən keç'),
          AchievementTierSpec(
              level: 3,
              target: 10,
              title: 'Yol ustası',
              requirement: 'Bir gündə 10 fərqli testdən keç'),
        ]),
    AchievementSpec(
        id: AchievementId.triple,
        title: 'Ulduz yağışı',
        description: 'Hər dəfə ən azı 90% nəticə göstər.',
        unit: 'test',
        svgAsset: 'assets/icons/achievements/ach_triple.svg',
        primaryColor: Color(0xffD36A08),
        shadowColor: Color(0xff673109),
        tintLight: Color(0x40FFE586),
        tintDark: Color(0x55673109),
        frameShape: BadgeFrameShape.rosette,
        tiers: [
          AchievementTierSpec(
              level: 1,
              target: 2,
              title: 'Qoşa parıltı',
              requirement: 'Bir gündə 2 dəfə üç ulduz qazan'),
          AchievementTierSpec(
              level: 2,
              target: 5,
              title: 'Ulduz axını',
              requirement: 'Bir gündə 5 dəfə üç ulduz qazan'),
          AchievementTierSpec(
              level: 3,
              target: 9,
              title: 'Qalaktika',
              requirement: 'Bir gündə 9 dəfə üç ulduz qazan'),
        ]),
    AchievementSpec(
        id: AchievementId.flawless,
        title: 'Səhvsiz seriya',
        description:
            'Hər testi 100% nəticə ilə bitir. Yeni gün yeni seriyadır.',
        unit: 'test',
        svgAsset: 'assets/icons/achievements/ach_flawless.svg',
        primaryColor: Color(0xffD33F56),
        shadowColor: Color(0xff691D36),
        tintLight: Color(0x40FFAFB6),
        tintDark: Color(0x55691D36),
        frameShape: BadgeFrameShape.medallion,
        tiers: [
          AchievementTierSpec(
              level: 1,
              target: 2,
              title: 'Qoşa uğur',
              requirement: 'Bir gündə ardıcıl 2 testi səhvsiz bitir'),
          AchievementTierSpec(
              level: 2,
              target: 4,
              title: 'Qırılmaz zəncir',
              requirement: 'Bir gündə ardıcıl 4 testi səhvsiz bitir'),
          AchievementTierSpec(
              level: 3,
              target: 7,
              title: 'Məğlubedilməz',
              requirement: 'Bir gündə ardıcıl 7 testi səhvsiz bitir'),
        ]),
    AchievementSpec(
        id: AchievementId.mastery,
        title: 'Almaz kolleksiyası',
        description: 'Fərqli testlərdə ən azı 90% nəticə göstər.',
        unit: 'test',
        svgAsset: 'assets/icons/achievements/ach_mastery.svg',
        primaryColor: Color(0xff7251CA),
        shadowColor: Color(0xff39206E),
        tintLight: Color(0x40CFC2FF),
        tintDark: Color(0x5539206E),
        frameShape: BadgeFrameShape.hexagon,
        tiers: [
          AchievementTierSpec(
              level: 1,
              target: 4,
              title: 'İlk kristal',
              requirement: '4 fərqli testdə üç ulduz qazan'),
          AchievementTierSpec(
              level: 2,
              target: 12,
              title: 'Cəvahir ustası',
              requirement: '12 fərqli testdə üç ulduz qazan'),
          AchievementTierSpec(
              level: 3,
              target: 30,
              title: 'Almaz tacı',
              requirement: '30 fərqli testdə üç ulduz qazan'),
        ]),
    AchievementSpec(
        id: AchievementId.comeback,
        title: 'İkinci nəfəs',
        description:
            'Keçdiyin testləri yenidən həll edərək biliyini möhkəmləndir.',
        unit: 'test',
        svgAsset: 'assets/icons/achievements/ach_comeback.svg',
        primaryColor: Color(0xff06A6BF),
        shadowColor: Color(0xff064D6C),
        tintLight: Color(0x4092F5FF),
        tintDark: Color(0x55064D6C),
        frameShape: BadgeFrameShape.shield,
        tiers: [
          AchievementTierSpec(
              level: 1,
              target: 2,
              title: 'Yenidən cəhd',
              requirement:
                  '2 fərqli testi bir neçə dəfə həll et və ən azı bir dəfə keç'),
          AchievementTierSpec(
              level: 2,
              target: 6,
              title: 'Əzmkar',
              requirement:
                  '6 fərqli testi bir neçə dəfə həll et və ən azı bir dəfə keç'),
          AchievementTierSpec(
              level: 3,
              target: 15,
              title: 'İnadkar usta',
              requirement:
                  '15 fərqli testi bir neçə dəfə həll et və ən azı bir dəfə keç'),
        ]),
    AchievementSpec(
        id: AchievementId.days,
        title: 'Məşq təqvimi',
        description: 'Fasilə versən də məşq etdiyin günlər sayılır.',
        unit: 'gün',
        svgAsset: 'assets/icons/achievements/ach_days.svg',
        primaryColor: Color(0xffDA4778),
        shadowColor: Color(0xff701E45),
        tintLight: Color(0x40FFBDD9),
        tintDark: Color(0x55701E45),
        frameShape: BadgeFrameShape.rosette,
        tiers: [
          AchievementTierSpec(
              level: 1,
              target: 3,
              title: 'Ritm',
              requirement: '3 fərqli gündə ən azı bir suala cavab ver'),
          AchievementTierSpec(
              level: 2,
              target: 14,
              title: 'İki həftəlik məşq',
              requirement: '14 fərqli gündə ən azı bir suala cavab ver'),
          AchievementTierSpec(
              level: 3,
              target: 60,
              title: 'Təcrübəli',
              requirement: '60 fərqli gündə ən azı bir suala cavab ver'),
        ]),
    AchievementSpec(
        id: AchievementId.wisdom,
        title: 'Bilik xəzinəsi',
        description: 'Hər düzgün cavabla bilik xəzinəni böyüt.',
        unit: 'düzgün cavab',
        svgAsset: 'assets/icons/achievements/ach_wisdom.svg',
        primaryColor: Color(0xff338F3A),
        shadowColor: Color(0xff164D32),
        tintLight: Color(0x40C1FF87),
        tintDark: Color(0x55164D32),
        frameShape: BadgeFrameShape.medallion,
        tiers: [
          AchievementTierSpec(
              level: 1,
              target: 50,
              title: 'İlk fəsil',
              requirement: 'Ümumilikdə 50 suala düzgün cavab ver'),
          AchievementTierSpec(
              level: 2,
              target: 250,
              title: 'Bilik toplayan',
              requirement: 'Ümumilikdə 250 suala düzgün cavab ver'),
          AchievementTierSpec(
              level: 3,
              target: 1000,
              title: 'Min cavab',
              requirement: 'Ümumilikdə 1000 suala düzgün cavab ver'),
        ]),
    AchievementSpec(
        id: AchievementId.doubleChest,
        title: 'Qoşa xəzinə',
        description: 'Eyni gündə iki sandıq açaraq açarları topla.',
        unit: 'gün',
        svgAsset: 'assets/icons/achievements/ach_doubleChest.svg',
        primaryColor: Color(0xffC57909),
        shadowColor: Color(0xff673508),
        tintLight: Color(0x40FFE46F),
        tintDark: Color(0x55673508),
        frameShape: BadgeFrameShape.hexagon,
        tiers: [
          AchievementTierSpec(
              level: 1,
              target: 2,
              title: 'Qoşa açar',
              requirement:
                  '2 fərqli gündə həm gündəlik, həm də hədəf sandığını aç'),
          AchievementTierSpec(
              level: 2,
              target: 7,
              title: 'Xəzinədar',
              requirement:
                  '7 fərqli gündə həm gündəlik, həm də hədəf sandığını aç'),
          AchievementTierSpec(
              level: 3,
              target: 21,
              title: 'Qızıl açar',
              requirement:
                  '21 fərqli gündə həm gündəlik, həm də hədəf sandığını aç'),
        ]),
    AchievementSpec(
        id: AchievementId.weekCorrect,
        title: 'Zəka zirvəsi',
        description: 'Həftə ərzində düzgün cavablarının sayı artır.',
        unit: 'cavab',
        svgAsset: 'assets/icons/achievements/ach_weekCorrect.svg',
        primaryColor: Color(0xff0E93BA),
        shadowColor: Color(0xff064268),
        tintLight: Color(0x4086F6FF),
        tintDark: Color(0x55064268),
        frameShape: BadgeFrameShape.shield,
        tiers: [
          AchievementTierSpec(
              level: 1,
              target: 35,
              title: 'İlk yüksəliş',
              requirement: 'Bir həftədə 35 suala düzgün cavab ver'),
          AchievementTierSpec(
              level: 2,
              target: 100,
              title: 'Yüksək zirvə',
              requirement: 'Bir həftədə 100 suala düzgün cavab ver'),
          AchievementTierSpec(
              level: 3,
              target: 250,
              title: 'Zirvələrin fəthi',
              requirement: 'Bir həftədə 250 suala düzgün cavab ver'),
        ]),
    AchievementSpec(
        id: AchievementId.weekStars,
        title: 'Süd yolu',
        description:
            'Hər testdən qazandığın ulduzlar həftəlik hesaba əlavə olunur.',
        unit: 'ulduz',
        svgAsset: 'assets/icons/achievements/ach_weekStars.svg',
        primaryColor: Color(0xff7145CC),
        shadowColor: Color(0xff351D79),
        tintLight: Color(0x40E1BCFF),
        tintDark: Color(0x55351D79),
        frameShape: BadgeFrameShape.rosette,
        tiers: [
          AchievementTierSpec(
              level: 1,
              target: 12,
              title: 'Ulduz izi',
              requirement: 'Bir həftədə 12 ulduz qazan'),
          AchievementTierSpec(
              level: 2,
              target: 30,
              title: 'Parlaq səma',
              requirement: 'Bir həftədə 30 ulduz qazan'),
          AchievementTierSpec(
              level: 3,
              target: 75,
              title: 'Kainat',
              requirement: 'Bir həftədə 75 ulduz qazan'),
        ]),
    AchievementSpec(
        id: AchievementId.weekPerfect,
        title: 'Qızıl qələm',
        description:
            'Səhvsiz bitirdiyin hər test səni növbəti pilləyə yaxınlaşdırır.',
        unit: 'test',
        svgAsset: 'assets/icons/achievements/ach_weekPerfect.svg',
        primaryColor: Color(0xffC35A19),
        shadowColor: Color(0xff722F16),
        tintLight: Color(0x40FFD574),
        tintDark: Color(0x55722F16),
        frameShape: BadgeFrameShape.hexagon,
        tiers: [
          AchievementTierSpec(
              level: 1,
              target: 3,
              title: 'Səliqəli iş',
              requirement: 'Bir həftədə 3 testi səhvsiz bitir'),
          AchievementTierSpec(
              level: 2,
              target: 8,
              title: 'Dəqiq qələm',
              requirement: 'Bir həftədə 8 testi səhvsiz bitir'),
          AchievementTierSpec(
              level: 3,
              target: 20,
              title: 'Qızıl imza',
              requirement: 'Bir həftədə 20 testi səhvsiz bitir'),
        ]),
    AchievementSpec(
        id: AchievementId.weekDays,
        title: 'Yeddi gün',
        description:
            'Həftə bazar ertəsi başlayır. Hər məşq günündə ən azı bir suala cavab ver.',
        unit: 'gün',
        svgAsset: 'assets/icons/achievements/ach_weekDays.svg',
        primaryColor: Color(0xff109B70),
        shadowColor: Color(0xff06503D),
        tintLight: Color(0x408DFFD6),
        tintDark: Color(0x5506503D),
        frameShape: BadgeFrameShape.medallion,
        tiers: [
          AchievementTierSpec(
              level: 1,
              target: 3,
              title: 'Ritm tutdun',
              requirement: 'Bir həftədə 3 fərqli gündə məşq et'),
          AchievementTierSpec(
              level: 2,
              target: 5,
              title: 'Beş günlük temp',
              requirement: 'Bir həftədə 5 fərqli gündə məşq et'),
          AchievementTierSpec(
              level: 3,
              target: 7,
              title: 'Tam həftə',
              requirement: 'Bir həftədə 7 fərqli gündə məşq et'),
        ]),
    AchievementSpec(
        id: AchievementId.weekTopics,
        title: 'Bilik körpüsü',
        description: 'Bir həftədə eyni mövzu yalnız bir dəfə sayılır.',
        unit: 'mövzu',
        svgAsset: 'assets/icons/achievements/ach_weekTopics.svg',
        primaryColor: Color(0xff2777D4),
        shadowColor: Color(0xff113675),
        tintLight: Color(0x40A2DFFF),
        tintDark: Color(0x55113675),
        frameShape: BadgeFrameShape.shield,
        tiers: [
          AchievementTierSpec(
              level: 1,
              target: 3,
              title: 'Yeni sahil',
              requirement: 'Bir həftədə 3 fərqli mövzuda sual cavablandır'),
          AchievementTierSpec(
              level: 2,
              target: 6,
              title: 'Körpü ustası',
              requirement: 'Bir həftədə 6 fərqli mövzuda sual cavablandır'),
          AchievementTierSpec(
              level: 3,
              target: 10,
              title: 'Geniş üfüq',
              requirement: 'Bir həftədə 10 fərqli mövzuda sual cavablandır'),
        ]),
    AchievementSpec(
        id: AchievementId.weekImproved,
        title: 'Yüksələn xətt',
        description:
            'Həmin həftədə əvvəlki ən yaxşı nəticəndən daha çox ulduz qazan. Hər test bir dəfə sayılır.',
        unit: 'test',
        svgAsset: 'assets/icons/achievements/ach_weekImproved.svg',
        primaryColor: Color(0xffC53877),
        shadowColor: Color(0xff681542),
        tintLight: Color(0x40FFADD9),
        tintDark: Color(0x55681542),
        frameShape: BadgeFrameShape.rosette,
        tiers: [
          AchievementTierSpec(
              level: 1,
              target: 2,
              title: 'İlk sıçrayış',
              requirement: 'Bir həftədə 2 fərqli testin ulduz sayını artır'),
          AchievementTierSpec(
              level: 2,
              target: 5,
              title: 'İrəli addım',
              requirement: 'Bir həftədə 5 fərqli testin ulduz sayını artır'),
          AchievementTierSpec(
              level: 3,
              target: 10,
              title: 'Böyük yüksəliş',
              requirement: 'Bir həftədə 10 fərqli testin ulduz sayını artır'),
        ]),
    AchievementSpec(
        id: AchievementId.recoveries,
        title: 'Geri dönüş',
        description:
            'Həftəyə sıfır ulduzla başladığın testi həmin həftə yenidən həll edib keç.',
        unit: 'uğurlu təkrar',
        svgAsset: 'assets/icons/achievements/ach_recoveries.svg',
        primaryColor: Color(0xffDB4C36),
        shadowColor: Color(0xff702820),
        tintLight: Color(0x40FFA98F),
        tintDark: Color(0x55702820),
        frameShape: BadgeFrameShape.hexagon,
        tiers: [
          AchievementTierSpec(
              level: 1,
              target: 2,
              title: 'İkinci şans',
              requirement:
                  '2 dəfə eyni həftə ərzində sıfır ulduzdan ən azı bir ulduza yüksəl'),
          AchievementTierSpec(
              level: 2,
              target: 6,
              title: 'Əzmli addım',
              requirement:
                  '6 dəfə eyni həftə ərzində sıfır ulduzdan ən azı bir ulduza yüksəl'),
          AchievementTierSpec(
              level: 3,
              target: 15,
              title: 'Dönüş ustası',
              requirement:
                  '15 dəfə eyni həftə ərzində sıfır ulduzdan ən azı bir ulduza yüksəl'),
        ]),
    AchievementSpec(
        id: AchievementId.steadyWeeks,
        title: 'Sabit addımlar',
        description:
            'Ardıcıl olmasa da, üç və daha çox gün məşq etdiyin həftələr sayılır.',
        unit: 'həftə',
        svgAsset: 'assets/icons/achievements/ach_steadyWeeks.svg',
        primaryColor: Color(0xff0B8B9E),
        shadowColor: Color(0xff134161),
        tintLight: Color(0x409CF4FF),
        tintDark: Color(0x55134161),
        frameShape: BadgeFrameShape.medallion,
        tiers: [
          AchievementTierSpec(
              level: 1,
              target: 2,
              title: 'İki həftəlik yol',
              requirement:
                  '2 fərqli həftənin hər birində ən azı 3 gün məşq et'),
          AchievementTierSpec(
              level: 2,
              target: 5,
              title: 'Sabit ritm',
              requirement:
                  '5 fərqli həftənin hər birində ən azı 3 gün məşq et'),
          AchievementTierSpec(
              level: 3,
              target: 12,
              title: 'Uzun yol',
              requirement:
                  '12 fərqli həftənin hər birində ən azı 3 gün məşq et'),
        ]),
    AchievementSpec(
        id: AchievementId.strongDays,
        title: 'Onluqlar klubu',
        description:
            'Gün ərzində on düzgün cavaba çatdıqda həmin gün hesaba əlavə olunur.',
        unit: 'gün',
        svgAsset: 'assets/icons/achievements/ach_strongDays.svg',
        primaryColor: Color(0xff944BCF),
        shadowColor: Color(0xff461C6F),
        tintLight: Color(0x40E7BFFF),
        tintDark: Color(0x55461C6F),
        frameShape: BadgeFrameShape.shield,
        tiers: [
          AchievementTierSpec(
              level: 1,
              target: 3,
              title: 'İlk onluqlar',
              requirement: '3 fərqli gündə ən azı 10 düzgün cavab ver'),
          AchievementTierSpec(
              level: 2,
              target: 10,
              title: 'Yüzə doğru',
              requirement: '10 fərqli gündə ən azı 10 düzgün cavab ver'),
          AchievementTierSpec(
              level: 3,
              target: 30,
              title: 'Onluq ustası',
              requirement: '30 fərqli gündə ən azı 10 düzgün cavab ver'),
        ]),
  ];

  static AchievementSpec byId(AchievementId id) =>
      all.firstWhere((spec) => spec.id == id);
}
