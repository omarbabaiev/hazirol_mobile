import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/data/models/question.dart';

enum GameCode {
  pairMatch('PAIR_MATCH', 'Cütünü tap'),
  blitz('BLITZ', 'Sürətli Blitz'),
  trueFalse('TRUE_FALSE', 'Doğru / Yanlış'),
  sequence('SEQUENCE', 'Ardıcıllıq'),
  flashcards('FLASHCARDS', 'Kartlar'),
  rapidReview('RAPID_REVIEW', 'Mövzu Təkrarı');

  const GameCode(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static GameCode? tryParse(Object? raw) {
    final s = raw?.toString().toUpperCase();
    for (final v in values) {
      if (v.apiValue == s) return v;
    }
    return null;
  }
}

enum GamePlacement {
  leaderboardFab('LEADERBOARD_FAB'),
  pathSideNode('PATH_SIDE_NODE'),
  practiceHub('PRACTICE_HUB'),
  rewardsQuest('REWARDS_QUEST');

  const GamePlacement(this.apiValue);
  final String apiValue;

  static GamePlacement parse(Object? raw) {
    final s = raw?.toString().toUpperCase();
    for (final v in values) {
      if (v.apiValue == s) return v;
    }
    return leaderboardFab;
  }
}

enum GameSessionMode {
  rankedFab('RANKED_FAB'),
  pathBonus('PATH_BONUS'),
  freePractice('FREE_PRACTICE');

  const GameSessionMode(this.apiValue);
  final String apiValue;

  static GameSessionMode parse(Object? raw) {
    final s = raw?.toString().toUpperCase();
    for (final v in values) {
      if (v.apiValue == s) return v;
    }
    return rankedFab;
  }
}

enum GameAttemptStatus {
  inProgress('IN_PROGRESS'),
  completed('COMPLETED'),
  expired('EXPIRED'),
  abandoned('ABANDONED');

  const GameAttemptStatus(this.apiValue);
  final String apiValue;

  static GameAttemptStatus parse(Object? raw) {
    final s = raw?.toString().toUpperCase();
    for (final v in values) {
      if (v.apiValue == s) return v;
    }
    return inProgress;
  }
}

/// Backend maps `Question.difficulty = 'HARD'` -> `GameDifficulty.high`.
enum GameDifficulty {
  easy('EASY'),
  medium('MEDIUM'),
  high('HIGH');

  const GameDifficulty(this.apiValue);
  final String apiValue;

  static GameDifficulty parse(Object? raw) {
    return switch (raw?.toString().toUpperCase()) {
      'EASY' => easy,
      'HARD' || 'HIGH' => high,
      _ => medium,
    };
  }
}

enum ItemContentType {
  text('TEXT'),
  formula('FORMULA'),
  image('IMAGE');

  const ItemContentType(this.apiValue);
  final String apiValue;

  static ItemContentType parse(Object? raw) {
    return switch (raw?.toString().toUpperCase()) {
      'FORMULA' => formula,
      'IMAGE' => image,
      _ => text,
    };
  }
}

enum EligibilityState {
  hidden('HIDDEN'),
  lockedPreview('LOCKED_PREVIEW'),
  available('AVAILABLE'),
  contentNotReady('CONTENT_NOT_READY'),
  dailyCapPracticeOnly('DAILY_CAP_PRACTICE_ONLY');

  const EligibilityState(this.apiValue);
  final String apiValue;

  static EligibilityState parse(Object? raw) {
    final s = raw?.toString().toUpperCase();
    for (final v in values) {
      if (v.apiValue == s) return v;
    }
    return hidden;
  }
}

enum PlanItemType {
  reviewDue('REVIEW_DUE'),
  weakTopicQuiz('WEAK_TOPIC_QUIZ'),
  nextTopicQuiz('NEXT_TOPIC_QUIZ'),
  subjectMock('SUBJECT_MOCK'),
  generalMock('GENERAL_MOCK'),
  mistakeReplay('MISTAKE_REPLAY'),
  miniGame('MINI_GAME');

  const PlanItemType(this.apiValue);
  final String apiValue;

  static PlanItemType? tryParse(Object? raw) {
    final s = raw?.toString().toUpperCase();
    for (final v in values) {
      if (v.apiValue == s) return v;
    }
    return null;
  }
}

@immutable
class DailyPlanItem {
  const DailyPlanItem({
    required this.type,
    required this.title,
    required this.count,
    required this.done,
    this.gameCode,
    this.placement,
    this.quizId,
    this.subjectId,
    this.topicId,
  });

  final PlanItemType type;
  final String title;
  final int count;
  final bool done;
  final GameCode? gameCode;
  final GamePlacement? placement;
  final String? quizId;
  final String? subjectId;
  final String? topicId;

  static DailyPlanItem? fromJson(Map<String, dynamic> json) {
    final type = PlanItemType.tryParse(json['type']);
    if (type == null) return null;
    return DailyPlanItem(
      type: type,
      title: json['title']?.toString() ?? '',
      count: (json['count'] as num?)?.toInt() ?? 1,
      done: json['done'] == true,
      gameCode: GameCode.tryParse(json['gameCode']),
      placement:
          json['placement'] == null ? null : GamePlacement.parse(json['placement']),
      quizId: json['quizId']?.toString(),
      subjectId: json['subjectId']?.toString(),
      topicId: json['topicId']?.toString(),
    );
  }
}

@immutable
class GameCatalog {
  const GameCatalog({
    required this.trackId,
    required this.timezone,
    required this.serverTime,
    required this.globalKillSwitch,
    required this.fabXpAttemptsUsed,
    required this.fabXpAttemptsCap,
    required this.fabXpAttemptsRemaining,
    required this.practiceXpSessionsUsed,
    required this.practiceXpSessionsCap,
    required this.postCapPracticeAllowed,
    required this.xpBoostActive,
    this.xpBoostUntil,
    this.leaderboardFab,
    this.practiceHub = const [],
    this.pathNodes = const [],
  });

  final String trackId;
  final String timezone;
  final DateTime serverTime;
  final bool globalKillSwitch;
  final int fabXpAttemptsUsed;
  final int fabXpAttemptsCap;
  final int fabXpAttemptsRemaining;
  final int practiceXpSessionsUsed;
  final int practiceXpSessionsCap;
  final bool postCapPracticeAllowed;
  final bool xpBoostActive;
  final DateTime? xpBoostUntil;
  final GameConfig? leaderboardFab;
  final List<PracticeHubEntry> practiceHub;
  final List<PathNodeGame> pathNodes;

  PathNodeGame? pathNodeForTopic(String topicId) {
    for (final node in pathNodes) {
      if (node.topicId == topicId) return node;
    }
    return null;
  }

  static GameCatalog fromJson(Map<String, dynamic> json) {
    final limits = json['dailyLimits'] is Map
        ? Map<String, dynamic>.from(json['dailyLimits'] as Map)
        : const <String, dynamic>{};
    final fabRaw = json['leaderboardFab'];
    final practiceRaw = json['practiceHub'];
    final pathRaw = json['pathNodes'];
    return GameCatalog(
      trackId: json['trackId']?.toString() ?? '',
      timezone: json['timezone']?.toString() ?? 'Asia/Baku',
      serverTime:
          DateTime.tryParse(json['serverTime']?.toString() ?? '')?.toUtc() ??
              DateTime.now().toUtc(),
      globalKillSwitch: json['globalKillSwitch'] == true,
      fabXpAttemptsUsed: (limits['fabXpAttemptsUsed'] as num?)?.toInt() ?? 0,
      fabXpAttemptsCap: (limits['fabXpAttemptsCap'] as num?)?.toInt() ?? 5,
      fabXpAttemptsRemaining:
          (limits['fabXpAttemptsRemaining'] as num?)?.toInt() ?? 5,
      practiceXpSessionsUsed:
          (limits['practiceXpSessionsUsed'] as num?)?.toInt() ?? 0,
      practiceXpSessionsCap:
          (limits['practiceXpSessionsCap'] as num?)?.toInt() ?? 3,
      postCapPracticeAllowed: limits['postCapPracticeAllowed'] != false,
      xpBoostActive: json['xpBoostActive'] == true,
      xpBoostUntil:
          DateTime.tryParse(json['xpBoostUntil']?.toString() ?? '')?.toUtc(),
      leaderboardFab: fabRaw is Map
          ? GameConfig.fromJson(Map<String, dynamic>.from(fabRaw))
          : null,
      practiceHub: practiceRaw is List
          ? practiceRaw
              .whereType<Map>()
              .map((e) =>
                  PracticeHubEntry.fromJson(Map<String, dynamic>.from(e)))
              .whereType<PracticeHubEntry>()
              .toList()
          : const [],
      pathNodes: pathRaw is List
          ? pathRaw
              .whereType<Map>()
              .map((e) => PathNodeGame.fromJson(Map<String, dynamic>.from(e)))
              .whereType<PathNodeGame>()
              .toList()
          : const [],
    );
  }
}

@immutable
class GameConfig {
  const GameConfig({
    required this.gameCode,
    required this.title,
    required this.placement,
    required this.eligibilityState,
    required this.energyCost,
    required this.timeLimitSec,
    required this.graceSec,
    required this.levelCount,
    required this.levelTargets,
    required this.levelXp,
    required this.maxXp,
    required this.xpBoostEligible,
    required this.entranceAnimationEnabled,
    required this.timeBoostEnabled,
    required this.timeBoostAddSec,
    required this.timeBoostPriceDiamonds,
    required this.contentReady,
    required this.publishedCount,
    required this.minRequired,
    this.minWeeklyLessons = 1,
    this.completedWeeklyLessons = 0,
    this.lockReason,
    this.windowStartsAt,
    this.windowEndsAt,
    this.inProgressAttemptId,
  });

  final GameCode gameCode;
  final String title;
  final GamePlacement placement;
  final EligibilityState eligibilityState;
  final int energyCost;
  final int? timeLimitSec;
  final int graceSec;
  final int levelCount;
  final List<int> levelTargets;
  final List<int> levelXp;
  final int maxXp;
  final bool xpBoostEligible;
  final bool entranceAnimationEnabled;
  final bool timeBoostEnabled;
  final int timeBoostAddSec;
  final int timeBoostPriceDiamonds;
  final bool contentReady;
  final int publishedCount;
  final int minRequired;
  final int minWeeklyLessons;
  final int completedWeeklyLessons;
  final String? lockReason;
  final DateTime? windowStartsAt;
  final DateTime? windowEndsAt;
  final String? inProgressAttemptId;

  static GameConfig? fromJson(Map<String, dynamic> json) {
    final code = GameCode.tryParse(json['gameCode']);
    if (code == null) return null;
    final xpList = (json['levelXp'] is List
            ? (json['levelXp'] as List)
                .whereType<num>()
                .map((e) => e.toInt())
                .toList()
            : <int>[])
        .toList();
    final targetList = (json['levelTargets'] is List
            ? (json['levelTargets'] as List)
                .whereType<num>()
                .map((e) => e.toInt())
                .toList()
            : <int>[])
        .toList();
    final boost = json['timeBoost'] is Map
        ? Map<String, dynamic>.from(json['timeBoost'] as Map)
        : const <String, dynamic>{};
    final readiness = json['readiness'] is Map
        ? Map<String, dynamic>.from(json['readiness'] as Map)
        : const <String, dynamic>{};
    final maxXp = (json['maxXp'] as num?)?.toInt() ??
        xpList.fold<int>(0, (sum, n) => sum + n);
    if (maxXp < 0 || xpList.any((n) => n < 0)) return null;
    return GameConfig(
      gameCode: code,
      title: json['title']?.toString() ?? code.label,
      placement: GamePlacement.parse(json['placement']),
      eligibilityState: EligibilityState.parse(json['eligibilityState']),
      energyCost: ((json['energyCost'] as num?)?.toInt() ?? 0).clamp(0, 25),
      timeLimitSec: (json['timeLimitSec'] as num?)?.toInt(),
      graceSec: (json['graceSec'] as num?)?.toInt() ?? 3,
      levelCount: (json['levelCount'] as num?)?.toInt() ?? xpList.length,
      levelTargets: targetList,
      levelXp: xpList,
      maxXp: maxXp,
      xpBoostEligible: json['xpBoostEligible'] != false,
      entranceAnimationEnabled: json['entranceAnimationEnabled'] != false,
      timeBoostEnabled: boost['enabled'] != false,
      timeBoostAddSec: (boost['addSec'] as num?)?.toInt() ?? 30,
      timeBoostPriceDiamonds: (boost['priceDiamonds'] as num?)?.toInt() ?? 10,
      contentReady: readiness['ready'] != false,
      publishedCount: (readiness['publishedCount'] as num?)?.toInt() ?? 0,
      minRequired: (readiness['minRequired'] as num?)?.toInt() ?? 15,
      minWeeklyLessons: (json['minWeeklyLessons'] as num?)?.toInt() ?? 1,
      completedWeeklyLessons:
          (json['completedWeeklyLessons'] as num?)?.toInt() ?? 0,
      lockReason: json['lockReason']?.toString(),
      windowStartsAt:
          DateTime.tryParse(json['windowStartsAt']?.toString() ?? '')?.toUtc(),
      windowEndsAt:
          DateTime.tryParse(json['windowEndsAt']?.toString() ?? '')?.toUtc(),
      inProgressAttemptId: json['inProgressAttemptId']?.toString(),
    );
  }
}

@immutable
class PracticeHubEntry {
  const PracticeHubEntry({
    required this.gameCode,
    required this.title,
    required this.energyCost,
    required this.timed,
    required this.sessionXp,
    required this.xpBoostEligible,
    required this.available,
    this.readyTopicCount = 0,
    this.reason,
  });

  final GameCode gameCode;
  final String title;
  final int energyCost;
  final bool timed;
  final int sessionXp;
  final bool xpBoostEligible;
  final bool available;
  final int readyTopicCount;
  final String? reason;

  static PracticeHubEntry? fromJson(Map<String, dynamic> json) {
    final code = GameCode.tryParse(json['gameCode']);
    if (code == null) return null;
    return PracticeHubEntry(
      gameCode: code,
      title: json['title']?.toString() ?? code.label,
      energyCost: (json['energyCost'] as num?)?.toInt() ?? 0,
      timed: json['timed'] == true,
      sessionXp: (json['sessionXp'] as num?)?.toInt() ?? 10,
      xpBoostEligible: json['xpBoostEligible'] == true,
      available: json['available'] == true,
      readyTopicCount: (json['readyTopicCount'] as num?)?.toInt() ?? 0,
      reason: json['reason']?.toString(),
    );
  }
}

@immutable
class PathNodeGame {
  const PathNodeGame({
    required this.topicId,
    required this.subjectId,
    required this.gameCode,
    required this.title,
    required this.energyCost,
    required this.timeLimitSec,
    required this.levelXp,
    required this.replayXpCap,
    required this.bestStars,
    required this.xpBoostEligible,
    required this.available,
  });

  final String topicId;
  final String subjectId;
  final GameCode gameCode;
  final String title;
  final int energyCost;
  final int timeLimitSec;
  final List<int> levelXp;
  final int replayXpCap;
  final int bestStars;
  final bool xpBoostEligible;
  final bool available;

  int get totalFirstClearXp => levelXp.fold<int>(0, (a, b) => a + b);

  static PathNodeGame? fromJson(Map<String, dynamic> json) {
    final code = GameCode.tryParse(json['gameCode']);
    final topicId = json['topicId']?.toString();
    final subjectId = json['subjectId']?.toString();
    if (code == null || topicId == null || subjectId == null) return null;
    return PathNodeGame(
      topicId: topicId,
      subjectId: subjectId,
      gameCode: code,
      title: json['title']?.toString() ?? code.label,
      energyCost: (json['energyCost'] as num?)?.toInt() ?? 5,
      timeLimitSec: (json['timeLimitSec'] as num?)?.toInt() ?? 90,
      levelXp: json['levelXp'] is List
          ? (json['levelXp'] as List)
              .whereType<num>()
              .map((e) => e.toInt())
              .toList()
          : const [15, 20, 30],
      replayXpCap: (json['replayXpCap'] as num?)?.toInt() ?? 10,
      bestStars: ((json['bestStars'] as num?)?.toInt() ?? 0).clamp(0, 3),
      xpBoostEligible: json['xpBoostEligible'] != false,
      available: json['available'] == true,
    );
  }
}

/// Server never leaks `pairId`; `leftCards` and `rightCards` are shuffled.
@immutable
class PairCardItem {
  const PairCardItem({
    required this.id,
    required this.type,
    required this.text,
    this.imageUrl,
  });

  final String id;
  final ItemContentType type;
  final String text;
  final String? imageUrl;

  static PairCardItem fromJson(Map<String, dynamic> json) => PairCardItem(
        id: json['id']?.toString() ?? '',
        type: ItemContentType.parse(json['type']),
        text: json['text']?.toString() ?? '',
        imageUrl: json['imageUrl']?.toString(),
      );
}

@immutable
class FlashcardItem {
  const FlashcardItem({
    required this.id,
    required this.frontText,
    required this.backText,
    this.exampleNote,
    this.explanation,
  });

  final String id;
  final String frontText;
  final String backText;
  final String? exampleNote;
  final String? explanation;
}

@immutable
class StatementItem {
  const StatementItem({
    required this.id,
    required this.statementText,
    this.shortNote,
  });

  final String id;
  final String statementText;
  final String? shortNote;

  static StatementItem fromJson(Map<String, dynamic> json) => StatementItem(
        id: json['statementId']?.toString() ?? json['id']?.toString() ?? '',
        statementText: json['text']?.toString() ??
            json['statementText']?.toString() ??
            json['statement']?.toString() ??
            '',
        shortNote: json['shortNote']?.toString(),
      );
}

@immutable
class SequenceItem {
  const SequenceItem({
    required this.id,
    required this.prompt,
    required this.steps,
  });

  final String id;
  final String prompt;
  final List<({String id, String text})> steps;
}

@immutable
class GameBatchResult {
  const GameBatchResult({
    required this.acceptedPairs,
    required this.wrongPairs,
    required this.matchedCount,
    required this.targetCount,
    required this.nextBatchSeq,
    required this.refillLeftCards,
    required this.refillRightCards,
    this.expiresAt,
  });

  final List<({String leftId, String rightId, bool correct})> acceptedPairs;
  final List<({String leftId, String rightId})> wrongPairs;
  final int matchedCount;
  final int targetCount;
  final int nextBatchSeq;
  final List<PairCardItem> refillLeftCards;
  final List<PairCardItem> refillRightCards;
  final DateTime? expiresAt;

  static GameBatchResult fromJson(Map<String, dynamic> json) {
    return GameBatchResult(
      acceptedPairs: json['acceptedPairs'] is List
          ? (json['acceptedPairs'] as List)
              .whereType<Map>()
              .map((e) => (
                    leftId: e['leftId']?.toString() ?? '',
                    rightId: e['rightId']?.toString() ?? '',
                    correct: e['correct'] != false,
                  ))
              .toList()
          : const [],
      wrongPairs: json['wrongPairs'] is List
          ? (json['wrongPairs'] as List)
              .whereType<Map>()
              .map((e) => (
                    leftId: e['leftId']?.toString() ?? '',
                    rightId: e['rightId']?.toString() ?? '',
                  ))
              .toList()
          : const [],
      matchedCount: (json['matchedCount'] as num?)?.toInt() ?? 0,
      targetCount: (json['targetCount'] as num?)?.toInt() ?? 0,
      nextBatchSeq: (json['nextBatchSeq'] as num?)?.toInt() ?? 1,
      refillLeftCards: json['refillLeftCards'] is List
          ? (json['refillLeftCards'] as List)
              .whereType<Map>()
              .map((e) => PairCardItem.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
      refillRightCards: json['refillRightCards'] is List
          ? (json['refillRightCards'] as List)
              .whereType<Map>()
              .map((e) => PairCardItem.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
      expiresAt:
          DateTime.tryParse(json['expiresAt']?.toString() ?? '')?.toUtc(),
    );
  }
}

@immutable
class GameAttempt {
  const GameAttempt({
    required this.attemptId,
    required this.gameCode,
    required this.placement,
    required this.sessionMode,
    required this.status,
    required this.xpEligible,
    required this.xpMultiplier,
    required this.chargedEnergy,
    required this.currentStep,
    required this.totalSteps,
    required this.stepTarget,
    required this.startedAt,
    required this.timeBoostUsedForUnit,
    required this.timeBoostPriceDiamonds,
    required this.timeBoostAddSec,
    this.timeLimitSec,
    this.graceSec = 3,
    this.timerBegun = false,
    this.serverTime,
    this.expiresAt,
    this.attemptXp = 0,
    this.batchSeq = 1,
    this.leftCards = const [],
    this.rightCards = const [],
    this.statements = const [],
    this.questions = const [],
    this.sequences = const [],
  });

  final String attemptId;
  final GameCode gameCode;
  final GamePlacement placement;
  final GameSessionMode sessionMode;
  final GameAttemptStatus status;
  final bool xpEligible;
  final int xpMultiplier;
  final int chargedEnergy;
  final int currentStep;
  final int totalSteps;
  final int stepTarget;
  final int? timeLimitSec;
  final int graceSec;
  final bool timerBegun;
  final DateTime? serverTime;
  final DateTime startedAt;
  final DateTime? expiresAt;
  final int attemptXp;
  final bool timeBoostUsedForUnit;
  final int timeBoostPriceDiamonds;
  final int timeBoostAddSec;
  final int batchSeq;
  final List<PairCardItem> leftCards;
  final List<PairCardItem> rightCards;
  final List<StatementItem> statements;
  final List<Question> questions;
  final List<SequenceItem> sequences;

  static List<Question> _parseQuestions(Object? raw) {
    if (raw is! List) return const [];
    final out = <Question>[];
    for (final item in raw.whereType<Map>()) {
      final map = Map<String, dynamic>.from(item);
      final optsRaw = map['options'];
      final options = <AnswerOption>[];
      if (optsRaw is List) {
        for (final opt in optsRaw.whereType<Map>()) {
          options.add(AnswerOption(
            id: opt['label']?.toString() ?? opt['id']?.toString() ?? '',
            text: opt['text']?.toString() ?? '',
            imageUrl: opt['imageUrl']?.toString(),
          ));
        }
      }
      out.add(Question(
        id: map['questionId']?.toString() ?? map['id']?.toString() ?? '',
        prompt: map['prompt']?.toString() ?? map['text']?.toString() ?? '',
        options: options,
        correctOptionId: '',
        explanation: '',
      ));
    }
    return out;
  }

  static GameAttempt fromJson(Map<String, dynamic> json) {
    final payload = json['payload'] is Map
        ? Map<String, dynamic>.from(json['payload'] as Map)
        : const <String, dynamic>{};
    return GameAttempt(
      attemptId: json['attemptId']?.toString() ?? '',
      gameCode: GameCode.tryParse(json['gameCode']) ?? GameCode.pairMatch,
      placement: GamePlacement.parse(json['placement']),
      sessionMode: GameSessionMode.parse(json['sessionMode']),
      status: GameAttemptStatus.parse(json['status']),
      xpEligible: json['xpEligible'] != false,
      xpMultiplier: (json['xpMultiplier'] as num?)?.toInt() ?? 1,
      chargedEnergy: (json['chargedEnergy'] as num?)?.toInt() ?? 0,
      currentStep: (json['currentStep'] as num?)?.toInt() ?? 1,
      totalSteps: (json['totalSteps'] as num?)?.toInt() ?? 1,
      stepTarget: (json['stepTarget'] as num?)?.toInt() ?? 5,
      timeLimitSec: (json['timeLimitSec'] as num?)?.toInt(),
      graceSec: (json['graceSec'] as num?)?.toInt() ?? 3,
      timerBegun: json['timerBegun'] == true,
      serverTime:
          DateTime.tryParse(json['serverTime']?.toString() ?? '')?.toUtc(),
      startedAt:
          DateTime.tryParse(json['startedAt']?.toString() ?? '')?.toUtc() ??
              DateTime.now().toUtc(),
      expiresAt:
          DateTime.tryParse(json['expiresAt']?.toString() ?? '')?.toUtc(),
      attemptXp: (json['attemptXp'] as num?)?.toInt() ?? 0,
      timeBoostUsedForUnit: json['timeBoostUsedForUnit'] == true,
      timeBoostPriceDiamonds:
          (json['timeBoostPriceDiamonds'] as num?)?.toInt() ?? 10,
      timeBoostAddSec: (json['timeBoostAddSec'] as num?)?.toInt() ?? 30,
      batchSeq: (payload['batchSeq'] as num?)?.toInt() ?? 1,
      leftCards: payload['leftCards'] is List
          ? (payload['leftCards'] as List)
              .whereType<Map>()
              .map((e) => PairCardItem.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
      rightCards: payload['rightCards'] is List
          ? (payload['rightCards'] as List)
              .whereType<Map>()
              .map((e) => PairCardItem.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
      statements: payload['statements'] is List
          ? (payload['statements'] as List)
              .whereType<Map>()
              .map((e) => StatementItem.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
      questions: _parseQuestions(payload['questions']),
    );
  }
}

@immutable
class GameStepResult {
  const GameStepResult({
    required this.attemptId,
    required this.stepNo,
    required this.passed,
    required this.correctCount,
    required this.wrongCount,
    required this.baseXp,
    required this.xpMultiplier,
    required this.awardedXp,
    required this.attemptXp,
    required this.weeklyXp,
    required this.totalXp,
    required this.mistakesLogged,
    required this.attemptStatus,
    required this.leagueJoinedNow,
    this.starsEarned,
    this.nextStep,
    this.nextStepTarget,
    this.nextExpiresAt,
    this.nextPayload,
  });

  final String attemptId;
  final int stepNo;
  final bool passed;
  final int correctCount;
  final int wrongCount;
  final int baseXp;
  final int xpMultiplier;
  final int awardedXp;
  final int attemptXp;
  final int weeklyXp;
  final int totalXp;
  final int mistakesLogged;
  final GameAttemptStatus attemptStatus;
  final bool leagueJoinedNow;
  final int? starsEarned;
  final int? nextStep;
  final int? nextStepTarget;
  final DateTime? nextExpiresAt;
  final Map<String, dynamic>? nextPayload;

  static GameStepResult fromJson(Map<String, dynamic> json) => GameStepResult(
        attemptId: json['attemptId']?.toString() ?? '',
        stepNo: (json['stepNo'] as num?)?.toInt() ?? 1,
        passed: json['passed'] != false,
        correctCount: (json['correctCount'] as num?)?.toInt() ?? 0,
        wrongCount: (json['wrongCount'] as num?)?.toInt() ?? 0,
        baseXp: (json['baseXp'] as num?)?.toInt() ?? 0,
        xpMultiplier: (json['xpMultiplier'] as num?)?.toInt() ?? 1,
        awardedXp: (json['awardedXp'] as num?)?.toInt() ?? 0,
        attemptXp: (json['attemptXp'] as num?)?.toInt() ?? 0,
        weeklyXp: (json['weeklyXp'] as num?)?.toInt() ?? 0,
        totalXp: (json['totalXp'] as num?)?.toInt() ?? 0,
        mistakesLogged: (json['mistakesLogged'] as num?)?.toInt() ?? 0,
        attemptStatus: GameAttemptStatus.parse(json['attemptStatus']),
        leagueJoinedNow: json['leagueJoinedNow'] == true,
        starsEarned: (json['starsEarned'] as num?)?.toInt(),
        nextStep: (json['nextStep'] as num?)?.toInt(),
        nextStepTarget: (json['nextStepTarget'] as num?)?.toInt(),
        nextExpiresAt:
            DateTime.tryParse(json['nextExpiresAt']?.toString() ?? '')?.toUtc(),
        nextPayload: json['nextPayload'] is Map
            ? Map<String, dynamic>.from(json['nextPayload'] as Map)
            : null,
      );
}

@immutable
class TimeBoostResult {
  const TimeBoostResult({
    required this.attemptId,
    required this.stepNo,
    required this.addedSec,
    required this.chargedDiamonds,
    required this.newDiamondBalance,
    required this.expiresAt,
    required this.timeBoostUsedForUnit,
  });

  final String attemptId;
  final int stepNo;
  final int addedSec;
  final int chargedDiamonds;
  final int newDiamondBalance;
  final DateTime expiresAt;
  final bool timeBoostUsedForUnit;

  static TimeBoostResult fromJson(Map<String, dynamic> json) => TimeBoostResult(
        attemptId: json['attemptId']?.toString() ?? '',
        stepNo: (json['stepNo'] as num?)?.toInt() ?? 0,
        addedSec: (json['addedSec'] as num?)?.toInt() ?? 30,
        chargedDiamonds: (json['chargedDiamonds'] as num?)?.toInt() ?? 10,
        newDiamondBalance: (json['newDiamondBalance'] as num?)?.toInt() ?? 0,
        expiresAt:
            DateTime.tryParse(json['expiresAt']?.toString() ?? '')?.toUtc() ??
                DateTime.now().toUtc().add(const Duration(seconds: 30)),
        timeBoostUsedForUnit: json['timeBoostUsedForUnit'] != false,
      );
}

@immutable
class GameAttemptSummary {
  const GameAttemptSummary({
    required this.attemptId,
    required this.status,
    required this.bestCombo,
    required this.correctCount,
    required this.wrongCount,
    required this.totalXpAwarded,
  });

  final String attemptId;
  final GameAttemptStatus status;
  final int bestCombo;
  final int correctCount;
  final int wrongCount;
  final int totalXpAwarded;

  static GameAttemptSummary fromJson(Map<String, dynamic> json) =>
      GameAttemptSummary(
        attemptId: json['attemptId']?.toString() ?? '',
        status: GameAttemptStatus.parse(json['status']),
        bestCombo: (json['bestCombo'] as num?)?.toInt() ?? 0,
        correctCount: (json['correctCount'] as num?)?.toInt() ?? 0,
        wrongCount: (json['wrongCount'] as num?)?.toInt() ?? 0,
        totalXpAwarded: (json['totalXpAwarded'] as num?)?.toInt() ?? 0,
      );
}
