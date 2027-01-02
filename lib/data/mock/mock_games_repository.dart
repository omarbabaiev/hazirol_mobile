import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_game_seed_data.dart';
import 'package:hazirol_mobile/data/models/game_models.dart';
import 'package:hazirol_mobile/data/models/question.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/games_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/progress_repository.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/energy/energy_controller.dart';

class _MockAttemptState {
  _MockAttemptState({
    required this.attempt,
    required this.pairPool,
    required this.pairQueueIndex,
    required this.cardToPairId,
    required this.matchedCount,
    required this.earnedXp,
    required this.correctCount,
    required this.wrongCount,
    required this.bestCombo,
    required this.boostedUnits,
    this.subjectId,
    this.topicId,
    this.statementAnswers = const {},
    this.questionAnswers = const {},
  });

  GameAttempt attempt;
  final List<SeedPair> pairPool;
  int pairQueueIndex;
  final Map<String, String> cardToPairId;
  int matchedCount;
  int earnedXp;
  int correctCount;
  int wrongCount;
  int bestCombo;
  final Set<int> boostedUnits;
  final String? subjectId;
  final String? topicId;
  final Map<String, bool> statementAnswers;
  final Map<String, String> questionAnswers;
}

/// Local offline implementation of [GamesRepository] with full canonical caps,
/// UTC+4 weekly rotation, 5-row refill, and no `pairId` leakage to cards.
class MockGamesRepository extends ChangeNotifier implements GamesRepository {
  MockGamesRepository({
    required KeyValueStore store,
    required AuthRepository auth,
    required ProgressRepository progress,
    Object? catalog,
    RewardRepository? rewards,
    EnergyController? Function()? energyProvider,
    DateTime Function()? now,
  })  : _store = store,
        _auth = auth,
        _progress = progress,
        _rewards = rewards,
        _energyProvider = energyProvider,
        _now = now ?? BakuClock.now;

  final KeyValueStore _store;
  final AuthRepository _auth;
  final ProgressRepository _progress;
  final RewardRepository? _rewards;
  final EnergyController? Function()? _energyProvider;
  final DateTime Function() _now;
  final math.Random _rng = math.Random();

  final Map<String, _MockAttemptState> _attempts = {};
  final Map<String, Object> _idemResponses = {};
  int _cardSeq = 0;

  @override
  Listenable get changes => this;

  int get _dayOrdinal {
    final dt = _now();
    return DateTime.utc(dt.year, dt.month, dt.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
  }

  String get _account => _auth.currentUser?.accountKey ?? 'guest';

  String get _trackId => _auth.currentUser?.activeTrackId ?? 'track_mag';

  String _capKey(String kind) => 'games.$kind.$_account.$_dayOrdinal';

  String _starsKey(String topicId) => 'games.stars.$_account.$topicId';

  int get _fabUsed => _store.read<int>(_capKey('dailyAttempts')) ?? 0;

  int get _practiceUsed => _store.read<int>(_capKey('practiceXp')) ?? 0;

  int bestStarsForTopic(String topicId) =>
      (_store.read<int>(_starsKey(topicId)) ?? 0).clamp(0, 3);

  /// Default `Asia/Baku` weekly rotation:
  /// Mon–Tue: BLITZ, Wed–Thu: TRUE_FALSE, Fri–Sun: PAIR_MATCH.
  static GameCode defaultRotationGame(DateTime bakuNow) =>
      switch (bakuNow.weekday) {
        DateTime.monday || DateTime.tuesday => GameCode.blitz,
        DateTime.wednesday || DateTime.thursday => GameCode.trueFalse,
        _ => GameCode.pairMatch,
      };

  static (DateTime start, DateTime end) rotationWindow(DateTime bakuNow) {
    final d = DateTime.utc(bakuNow.year, bakuNow.month, bakuNow.day);
    return switch (bakuNow.weekday) {
      DateTime.monday => (d, d.add(const Duration(days: 2))),
      DateTime.tuesday => (
          d.subtract(const Duration(days: 1)),
          d.add(const Duration(days: 1)),
        ),
      DateTime.wednesday => (d, d.add(const Duration(days: 2))),
      DateTime.thursday => (
          d.subtract(const Duration(days: 1)),
          d.add(const Duration(days: 1)),
        ),
      DateTime.friday => (d, d.add(const Duration(days: 3))),
      DateTime.saturday => (
          d.subtract(const Duration(days: 1)),
          d.add(const Duration(days: 2)),
        ),
      _ => (
          d.subtract(const Duration(days: 2)),
          d.add(const Duration(days: 1)),
        ),
    };
  }

  /// Helper for mock/unit tests to check a statement answer cleanly.
  bool? statementAnswer(String id) {
    for (final s in MockGameSeedData.statements) {
      if (s.id == id) return s.isTrue;
    }
    return null;
  }

  /// Helper for mock/unit tests to check a blitz question's correct option.
  String? blitzCorrectOption(String id) {
    for (final q in MockGameSeedData.blitzQuestions) {
      if (q.id == id) return q.correctOptionId;
    }
    return null;
  }

  int _multiplierFor(GamePlacement placement) {
    if (placement == GamePlacement.practiceHub) return 1;
    final until = _rewards?.state.xpBoostUntil;
    if (until != null && until.isAfter(_now())) return 2;
    return 1;
  }

  GameConfig _fabConfig(GameCode gameCode, DateTime now) {
    final (start, end) = rotationWindow(now);
    final used = _fabUsed;
    final eligibility = used >= MockGameSeedData.dailyXpAttemptCap
        ? EligibilityState.dailyCapPracticeOnly
        : EligibilityState.available;
    return switch (gameCode) {
      GameCode.blitz => GameConfig(
          gameCode: GameCode.blitz,
          title: 'Sürətli Blitz',
          placement: GamePlacement.leaderboardFab,
          eligibilityState: eligibility,
          energyCost: MockGameSeedData.fabBlitzEnergy,
          timeLimitSec: 105,
          graceSec: 3,
          levelCount: 3,
          levelTargets: const [4, 8, 12],
          levelXp: MockGameSeedData.blitzCheckpointXp,
          maxXp: 70,
          xpBoostEligible: true,
          entranceAnimationEnabled: true,
          timeBoostEnabled: true,
          timeBoostAddSec: MockGameSeedData.timeBoostSec,
          timeBoostPriceDiamonds: MockGameSeedData.timeBoostDiamonds,
          contentReady: true,
          publishedCount: MockGameSeedData.blitzQuestions.length,
          minRequired: 15,
          windowStartsAt: start,
          windowEndsAt: end,
        ),
      GameCode.trueFalse => GameConfig(
          gameCode: GameCode.trueFalse,
          title: 'Doğru / Yanlış',
          placement: GamePlacement.leaderboardFab,
          eligibilityState: eligibility,
          energyCost: MockGameSeedData.fabTrueFalseEnergy,
          timeLimitSec: 90,
          graceSec: 3,
          levelCount: 3,
          levelTargets: const [5, 10, 15],
          levelXp: MockGameSeedData.trueFalseCheckpointXp,
          maxXp: 55,
          xpBoostEligible: true,
          entranceAnimationEnabled: true,
          timeBoostEnabled: true,
          timeBoostAddSec: MockGameSeedData.timeBoostSec,
          timeBoostPriceDiamonds: MockGameSeedData.timeBoostDiamonds,
          contentReady: true,
          publishedCount: MockGameSeedData.statements.length,
          minRequired: 15,
          windowStartsAt: start,
          windowEndsAt: end,
        ),
      _ => GameConfig(
          gameCode: GameCode.pairMatch,
          title: 'Cütünü tap',
          placement: GamePlacement.leaderboardFab,
          eligibilityState: eligibility,
          energyCost: MockGameSeedData.fabPairEnergy,
          timeLimitSec: 105,
          graceSec: 3,
          levelCount: 9,
          levelTargets: MockGameSeedData.pairLevelTargets,
          levelXp: MockGameSeedData.pairLevelXp,
          maxXp: 320,
          xpBoostEligible: true,
          entranceAnimationEnabled: true,
          timeBoostEnabled: true,
          timeBoostAddSec: MockGameSeedData.timeBoostSec,
          timeBoostPriceDiamonds: MockGameSeedData.timeBoostDiamonds,
          contentReady: true,
          publishedCount: MockGameSeedData.pairs.length,
          minRequired: 20,
          windowStartsAt: start,
          windowEndsAt: end,
        ),
    };
  }

  @override
  Future<GameCatalog> getCatalog() async {
    final now = _now();
    final activeCode = defaultRotationGame(now);
    return GameCatalog(
      trackId: _trackId,
      timezone: 'Asia/Baku',
      serverTime: now.toUtc(),
      globalKillSwitch: false,
      fabXpAttemptsUsed: _fabUsed,
      fabXpAttemptsCap: MockGameSeedData.dailyXpAttemptCap,
      fabXpAttemptsRemaining:
          math.max(0, MockGameSeedData.dailyXpAttemptCap - _fabUsed),
      practiceXpSessionsUsed: _practiceUsed,
      practiceXpSessionsCap: MockGameSeedData.dailyPracticeXpCap,
      postCapPracticeAllowed: true,
      xpBoostActive: _multiplierFor(GamePlacement.leaderboardFab) > 1,
      xpBoostUntil: _rewards?.state.xpBoostUntil,
      leaderboardFab: _fabConfig(activeCode, now),
      practiceHub: const [],
      pathNodes: const [],
    );
  }

  @override
  Future<List<DailyPlanItem>> getDailyPlan() async => const [];

  @override
  Future<List<GameAttempt>> getInProgressAttempts() async => [
        for (final s in _attempts.values)
          if (s.attempt.status == GameAttemptStatus.inProgress) s.attempt,
      ];

  List<SeedPair> _poolFor(String? subjectId) {
    final filtered = subjectId == null
        ? List<SeedPair>.from(MockGameSeedData.pairs)
        : MockGameSeedData.pairs
            .where((p) => p.subjectId == subjectId)
            .toList();
    if (filtered.length < 5) {
      return List<SeedPair>.from(MockGameSeedData.pairs)..shuffle(_rng);
    }
    filtered.shuffle(_rng);
    return filtered;
  }

  (List<PairCardItem>, List<PairCardItem>) _dealCards(
    List<SeedPair> items,
    Map<String, String> cardToPairId,
  ) {
    final left = <PairCardItem>[];
    final right = <PairCardItem>[];
    for (final p in items) {
      final lid = 'l_${++_cardSeq}';
      final rid = 'r_${++_cardSeq}';
      cardToPairId[lid] = p.id;
      cardToPairId[rid] = p.id;
      left.add(PairCardItem(id: lid, type: p.type, text: p.left));
      right.add(PairCardItem(id: rid, type: p.type, text: p.right));
    }
    right.shuffle(_rng);
    return (left, right);
  }

  @override
  Future<GameAttempt> startAttempt({
    required GameCode gameCode,
    required GamePlacement placement,
    required int expectedEnergyCost,
    required String idempotencyKey,
    String? subjectId,
    String? topicId,
  }) async {
    final cacheKey = 'START:$idempotencyKey';
    final cached = _idemResponses[cacheKey];
    if (cached is GameAttempt) return cached;

    final energy = _energyProvider?.call();
    final isFree = placement == GamePlacement.practiceHub ||
        (energy?.state.unlimited ?? false);
    final cost = isFree
        ? 0
        : switch (placement) {
            GamePlacement.pathSideNode => MockGameSeedData.pathSideEnergy,
            _ => switch (gameCode) {
                GameCode.trueFalse => MockGameSeedData.fabTrueFalseEnergy,
                GameCode.blitz => MockGameSeedData.fabBlitzEnergy,
                _ => MockGameSeedData.fabPairEnergy,
              },
          };

    if (!isFree && energy != null) {
      energy.sync();
      if (energy.state.current < cost) {
        throw ApiException(
          status: 409,
          code: 'INSUFFICIENT_ENERGY',
          message: 'Başlamaq üçün kifayət qədər enerji yoxdur.',
        );
      }
      final ok = await energy.consume(cost);
      if (!ok) {
        throw ApiException(
          status: 409,
          code: 'INSUFFICIENT_ENERGY',
          message: 'Enerji çıxılmadı.',
        );
      }
    }

    final now = DateTime.now().toUtc();
    final isTimed = placement != GamePlacement.practiceHub;
    final limitSec = !isTimed
        ? null
        : placement == GamePlacement.pathSideNode
            ? 90
            : gameCode == GameCode.trueFalse
                ? 90
                : 105;
    final xpEligible = switch (placement) {
      GamePlacement.leaderboardFab =>
        _fabUsed < MockGameSeedData.dailyXpAttemptCap,
      GamePlacement.practiceHub =>
        _practiceUsed < MockGameSeedData.dailyPracticeXpCap,
      _ => true,
    };
    final sessionMode = switch (placement) {
      GamePlacement.pathSideNode => GameSessionMode.pathBonus,
      GamePlacement.practiceHub => GameSessionMode.freePractice,
      _ => GameSessionMode.rankedFab,
    };

    final attemptId = newIdempotencyKey();
    final pairPool = _poolFor(subjectId);
    final cardToPairId = <String, String>{};
    final initialPairs = pairPool.take(5).toList();
    final (leftCards, rightCards) = gameCode == GameCode.pairMatch
        ? _dealCards(initialPairs, cardToPairId)
        : (const <PairCardItem>[], const <PairCardItem>[]);

    final stmts = gameCode == GameCode.trueFalse
        ? ([...MockGameSeedData.statements]..shuffle(_rng))
            .take(isTimed ? 15 : 10)
            .map((s) => StatementItem(
                  id: s.id,
                  statementText: s.text,
                  shortNote: s.shortNote,
                ))
            .toList()
        : const <StatementItem>[];

    final questions = gameCode == GameCode.blitz
        ? ([...MockGameSeedData.blitzQuestions]..shuffle(_rng))
            .take(12)
            .map((q) => Question(
                  id: q.id,
                  prompt: q.prompt,
                  options: q.options,
                  correctOptionId: '',
                  explanation: q.explanation,
                ))
            .toList()
        : const <Question>[];

    final totalSteps = gameCode == GameCode.pairMatch && isTimed
        ? (placement == GamePlacement.pathSideNode ? 3 : 9)
        : gameCode == GameCode.pairMatch
            ? 1
            : 3;
    final stepTarget = gameCode == GameCode.pairMatch
        ? (placement == GamePlacement.practiceHub
            ? 10
            : placement == GamePlacement.pathSideNode
                ? 10
                : MockGameSeedData.pairLevelTargets.first)
        : gameCode == GameCode.blitz
            ? 12
            : stmts.length;

    final attempt = GameAttempt(
      attemptId: attemptId,
      gameCode: gameCode,
      placement: placement,
      sessionMode: sessionMode,
      status: GameAttemptStatus.inProgress,
      xpEligible: xpEligible,
      xpMultiplier: _multiplierFor(placement),
      chargedEnergy: cost,
      currentStep: 1,
      totalSteps: totalSteps,
      stepTarget: stepTarget,
      timeLimitSec: limitSec,
      startedAt: now,
      expiresAt: limitSec == null
          ? null
          : now.add(Duration(seconds: limitSec + 3)),
      timeBoostUsedForUnit: false,
      timeBoostPriceDiamonds: MockGameSeedData.timeBoostDiamonds,
      timeBoostAddSec: MockGameSeedData.timeBoostSec,
      leftCards: leftCards,
      rightCards: rightCards,
      statements: stmts,
      questions: questions,
    );

    _attempts[attemptId] = _MockAttemptState(
      attempt: attempt,
      pairPool: pairPool,
      pairQueueIndex: initialPairs.length,
      cardToPairId: cardToPairId,
      matchedCount: 0,
      earnedXp: 0,
      correctCount: 0,
      wrongCount: 0,
      bestCombo: 0,
      boostedUnits: <int>{},
      subjectId: subjectId,
      topicId: topicId,
      statementAnswers: {
        for (final s in MockGameSeedData.statements) s.id: s.isTrue,
      },
      questionAnswers: {
        for (final q in MockGameSeedData.blitzQuestions)
          q.id: q.correctOptionId,
      },
    );

    _idemResponses[cacheKey] = attempt;
    notifyListeners();
    return attempt;
  }

  @override
  Future<GameAttempt> getAttempt(String attemptId) async {
    final s = _attempts[attemptId];
    if (s == null) {
      throw ApiException(status: 404, code: 'NOT_FOUND', message: 'Cəhd tapılmadı.');
    }
    return s.attempt;
  }

  @override
  Future<GameAttempt> beginTimer(String attemptId) async {
    final s = _attempts[attemptId];
    if (s == null) {
      throw ApiException(status: 404, code: 'NOT_FOUND', message: 'Cəhd tapılmadı.');
    }
    if (s.attempt.timerBegun) return s.attempt;
    final now = DateTime.now().toUtc();
    final limit = s.attempt.timeLimitSec;
    final updated = GameAttempt(
      attemptId: s.attempt.attemptId,
      gameCode: s.attempt.gameCode,
      placement: s.attempt.placement,
      sessionMode: s.attempt.sessionMode,
      status: s.attempt.status,
      xpEligible: s.attempt.xpEligible,
      xpMultiplier: s.attempt.xpMultiplier,
      chargedEnergy: s.attempt.chargedEnergy,
      currentStep: s.attempt.currentStep,
      totalSteps: s.attempt.totalSteps,
      stepTarget: s.attempt.stepTarget,
      timeLimitSec: limit,
      graceSec: s.attempt.graceSec,
      timerBegun: true,
      serverTime: now,
      startedAt: s.attempt.startedAt,
      expiresAt: limit == null
          ? null
          : now.add(Duration(seconds: limit + s.attempt.graceSec)),
      attemptXp: s.attempt.attemptXp,
      timeBoostUsedForUnit: s.attempt.timeBoostUsedForUnit,
      timeBoostPriceDiamonds: s.attempt.timeBoostPriceDiamonds,
      timeBoostAddSec: s.attempt.timeBoostAddSec,
      batchSeq: s.attempt.batchSeq,
      leftCards: s.attempt.leftCards,
      rightCards: s.attempt.rightCards,
      statements: s.attempt.statements,
      questions: s.attempt.questions,
    );
    s.attempt = updated;
    notifyListeners();
    return updated;
  }

  @override
  Future<GameBatchResult> submitPairBatch({
    required String attemptId,
    required int stepNo,
    required int batchSeq,
    required List<({String leftId, String rightId})> matchedPairs,
    required String idempotencyKey,
  }) async {
    final cacheKey = 'BATCH:$idempotencyKey';
    final cached = _idemResponses[cacheKey];
    if (cached is GameBatchResult) return cached;

    final s = _attempts[attemptId];
    if (s == null) {
      throw ApiException(status: 404, code: 'NOT_FOUND', message: 'Cəhd tapılmadı.');
    }

    final accepted = <({String leftId, String rightId, bool correct})>[];
    final wrong = <({String leftId, String rightId})>[];
    for (final p in matchedPairs) {
      final lPair = s.cardToPairId[p.leftId];
      final rPair = s.cardToPairId[p.rightId];
      if (lPair != null && lPair == rPair) {
        accepted.add((leftId: p.leftId, rightId: p.rightId, correct: true));
        s.matchedCount++;
        s.correctCount++;
      } else {
        wrong.add((leftId: p.leftId, rightId: p.rightId));
        s.wrongCount++;
      }
    }

    final remainingToDeal =
        math.max(0, s.attempt.stepTarget - s.pairQueueIndex);
    final refillCount = math.min(accepted.length, remainingToDeal);
    final refillItems = <SeedPair>[];
    for (var i = 0; i < refillCount; i++) {
      refillItems.add(s.pairPool[s.pairQueueIndex % s.pairPool.length]);
      s.pairQueueIndex++;
    }
    final (refillLeft, refillRight) = _dealCards(refillItems, s.cardToPairId);

    final result = GameBatchResult(
      acceptedPairs: accepted,
      wrongPairs: wrong,
      matchedCount: s.matchedCount,
      targetCount: s.attempt.stepTarget,
      nextBatchSeq: batchSeq + 1,
      refillLeftCards: refillLeft,
      refillRightCards: refillRight,
      expiresAt: s.attempt.expiresAt,
    );
    _idemResponses[cacheKey] = result;
    return result;
  }

  @override
  Future<GameStepResult> completeStep({
    required String attemptId,
    required int stepNo,
    required Map<String, dynamic> answerPayload,
    required String idempotencyKey,
  }) async {
    final cacheKey = 'STEP:$idempotencyKey';
    final cached = _idemResponses[cacheKey];
    if (cached is GameStepResult) return cached;

    final s = _attempts[attemptId];
    if (s == null) {
      throw ApiException(status: 404, code: 'NOT_FOUND', message: 'Cəhd tapılmadı.');
    }

    final placement = s.attempt.placement;
    final code = s.attempt.gameCode;
    var baseXp = 0;
    var starsEarned = 0;
    var finished = false;
    int? nextStep;
    int? nextTarget;

    if (placement == GamePlacement.practiceHub) {
      baseXp = s.attempt.xpEligible ? MockGameSeedData.practiceSessionXp : 0;
      starsEarned = 3;
      finished = true;
      await _store.write(_capKey('practiceXp'), _practiceUsed + 1);
    } else if (placement == GamePlacement.pathSideNode) {
      final correct = (answerPayload['correctCount'] as num?)?.toInt() ?? s.correctCount;
      final total = math.max(1, (answerPayload['totalCount'] as num?)?.toInt() ?? s.attempt.stepTarget);
      final ratio = correct / total;
      starsEarned = ratio >= 0.85 ? 3 : ratio >= 0.6 ? 2 : 1;
      final prev = s.topicId == null ? 0 : bestStarsForTopic(s.topicId!);
      if (s.topicId != null && starsEarned > prev) {
        await _store.write(_starsKey(s.topicId!), starsEarned);
      }
      if (prev == 0) {
        baseXp = MockGameSeedData.pathSideLevelXp
            .take(starsEarned)
            .fold<int>(0, (a, b) => a + b);
      } else {
        baseXp = 10; // anti-farm replay cap
      }
      finished = true;
      await _store.write(_capKey('miniGameDone'), true);
    } else {
      final xpTable = switch (code) {
        GameCode.blitz => MockGameSeedData.blitzCheckpointXp,
        GameCode.trueFalse => MockGameSeedData.trueFalseCheckpointXp,
        _ => MockGameSeedData.pairLevelXp,
      };
      final idx = (stepNo - 1).clamp(0, xpTable.length - 1);
      baseXp = s.attempt.xpEligible ? xpTable[idx] : 0;
      starsEarned = 3;
      if (stepNo >= s.attempt.totalSteps) {
        finished = true;
        await _store.write(_capKey('dailyAttempts'), _fabUsed + 1);
      } else {
        nextStep = stepNo + 1;
        nextTarget = code == GameCode.pairMatch
            ? MockGameSeedData.pairLevelTargets[stepNo]
            : s.attempt.stepTarget;
        s.matchedCount = 0;
        s.pairQueueIndex = 0;
        final nextItems = s.pairPool.take(5).toList();
        s.pairQueueIndex = nextItems.length;
        final (nl, nr) = _dealCards(nextItems, s.cardToPairId);
        final now = DateTime.now().toUtc();
        final limit = s.attempt.timeLimitSec;
        s.attempt = GameAttempt(
          attemptId: s.attempt.attemptId,
          gameCode: code,
          placement: placement,
          sessionMode: s.attempt.sessionMode,
          status: GameAttemptStatus.inProgress,
          xpEligible: s.attempt.xpEligible,
          xpMultiplier: s.attempt.xpMultiplier,
          chargedEnergy: s.attempt.chargedEnergy,
          currentStep: nextStep,
          totalSteps: s.attempt.totalSteps,
          stepTarget: nextTarget,
          timeLimitSec: limit,
          startedAt: now,
          expiresAt: limit == null ? null : now.add(Duration(seconds: limit + 3)),
          timeBoostUsedForUnit: false,
          timeBoostPriceDiamonds: s.attempt.timeBoostPriceDiamonds,
          timeBoostAddSec: s.attempt.timeBoostAddSec,
          leftCards: nl,
          rightCards: nr,
          statements: s.attempt.statements,
          questions: s.attempt.questions,
        );
      }
      await _store.write(_capKey('miniGameDone'), true);
    }

    final mult = _multiplierFor(placement);
    final awardedXp = baseXp * mult;
    s.earnedXp += awardedXp;

    final progress = _progress;
    var weeklyXp = 0;
    var totalXp = _auth.currentUser?.xpPoints ?? 0;
    if (progress is LocalProgressRepository && awardedXp > 0) {
      await progress.recordGameStep(
        attemptId: attemptId,
        stepNo: stepNo,
        baseXp: baseXp,
        xpBoostEligible: placement != GamePlacement.practiceHub,
      );
      weeklyXp = progress.weeklyXp;
      totalXp = _auth.currentUser?.xpPoints ?? totalXp + awardedXp;
    }

    if (finished) {
      s.attempt = GameAttempt(
        attemptId: s.attempt.attemptId,
        gameCode: s.attempt.gameCode,
        placement: s.attempt.placement,
        sessionMode: s.attempt.sessionMode,
        status: GameAttemptStatus.completed,
        xpEligible: s.attempt.xpEligible,
        xpMultiplier: mult,
        chargedEnergy: s.attempt.chargedEnergy,
        currentStep: s.attempt.currentStep,
        totalSteps: s.attempt.totalSteps,
        stepTarget: s.attempt.stepTarget,
        timeLimitSec: s.attempt.timeLimitSec,
        startedAt: s.attempt.startedAt,
        expiresAt: s.attempt.expiresAt,
        timeBoostUsedForUnit: s.attempt.timeBoostUsedForUnit,
        timeBoostPriceDiamonds: s.attempt.timeBoostPriceDiamonds,
        timeBoostAddSec: s.attempt.timeBoostAddSec,
      );
    }

    final result = GameStepResult(
      attemptId: attemptId,
      stepNo: stepNo,
      passed: true,
      correctCount: s.correctCount,
      wrongCount: s.wrongCount,
      baseXp: baseXp,
      xpMultiplier: mult,
      awardedXp: awardedXp,
      attemptXp: s.earnedXp,
      weeklyXp: weeklyXp,
      totalXp: totalXp,
      mistakesLogged: 0,
      attemptStatus:
          finished ? GameAttemptStatus.completed : GameAttemptStatus.inProgress,
      leagueJoinedNow: false,
      starsEarned: starsEarned,
      nextStep: nextStep,
      nextStepTarget: nextTarget,
      nextExpiresAt: s.attempt.expiresAt,
    );
    _idemResponses[cacheKey] = result;
    notifyListeners();
    return result;
  }

  @override
  Future<TimeBoostResult> purchaseTimeBoost({
    required String attemptId,
    required int stepNo,
    required int expectedPriceDiamonds,
    required String idempotencyKey,
  }) async {
    final s = _attempts[attemptId];
    if (s == null) {
      throw ApiException(status: 404, code: 'NOT_FOUND', message: 'Cəhd tapılmadı.');
    }
    if (s.boostedUnits.contains(stepNo)) {
      throw ApiException(
        status: 409,
        code: 'TIME_BOOST_ALREADY_USED',
        message: 'Bu səviyyə üçün taymer artırması artıq istifadə olunub.',
      );
    }
    final price = MockGameSeedData.timeBoostDiamonds;
    if (expectedPriceDiamonds != price) {
      throw ApiException(
        status: 409,
        code: 'PRICE_CHANGED',
        message: 'Qiymət dəyişib. Yenidən təsdiqlə.',
      );
    }
    final rewards = _rewards;
    final balance = rewards?.state.balance ?? 0;
    if (balance < price) {
      throw ApiException(
        status: 409,
        code: 'INSUFFICIENT_DIAMONDS',
        message: 'Almaz balansınız kifayət deyil.',
      );
    }
    s.boostedUnits.add(stepNo);
    final currentExp = s.attempt.expiresAt ?? DateTime.now().toUtc();
    final nextExp = currentExp.add(const Duration(seconds: MockGameSeedData.timeBoostSec));
    s.attempt = GameAttempt(
      attemptId: s.attempt.attemptId,
      gameCode: s.attempt.gameCode,
      placement: s.attempt.placement,
      sessionMode: s.attempt.sessionMode,
      status: s.attempt.status,
      xpEligible: s.attempt.xpEligible,
      xpMultiplier: s.attempt.xpMultiplier,
      chargedEnergy: s.attempt.chargedEnergy,
      currentStep: s.attempt.currentStep,
      totalSteps: s.attempt.totalSteps,
      stepTarget: s.attempt.stepTarget,
      timeLimitSec: s.attempt.timeLimitSec,
      startedAt: s.attempt.startedAt,
      expiresAt: nextExp,
      timeBoostUsedForUnit: true,
      timeBoostPriceDiamonds: price,
      timeBoostAddSec: MockGameSeedData.timeBoostSec,
      leftCards: s.attempt.leftCards,
      rightCards: s.attempt.rightCards,
      statements: s.attempt.statements,
      questions: s.attempt.questions,
    );
    notifyListeners();
    return TimeBoostResult(
      attemptId: attemptId,
      stepNo: stepNo,
      addedSec: MockGameSeedData.timeBoostSec,
      chargedDiamonds: price,
      newDiamondBalance: math.max(0, balance - price),
      expiresAt: nextExp,
      timeBoostUsedForUnit: true,
    );
  }

  @override
  Future<GameAttemptSummary> finishAttempt({
    required String attemptId,
    required String idempotencyKey,
  }) async {
    final s = _attempts[attemptId];
    if (s == null) {
      return GameAttemptSummary(
        attemptId: attemptId,
        status: GameAttemptStatus.completed,
        bestCombo: 0,
        correctCount: 0,
        wrongCount: 0,
        totalXpAwarded: 0,
      );
    }
    return GameAttemptSummary(
      attemptId: attemptId,
      status: s.attempt.status == GameAttemptStatus.inProgress
          ? GameAttemptStatus.completed
          : s.attempt.status,
      bestCombo: s.bestCombo,
      correctCount: s.correctCount,
      wrongCount: s.wrongCount,
      totalXpAwarded: s.earnedXp,
    );
  }

  @override
  Future<void> abandonAttempt({
    required String attemptId,
    required String idempotencyKey,
  }) async {
    final s = _attempts[attemptId];
    if (s == null) return;
    s.attempt = GameAttempt(
      attemptId: s.attempt.attemptId,
      gameCode: s.attempt.gameCode,
      placement: s.attempt.placement,
      sessionMode: s.attempt.sessionMode,
      status: GameAttemptStatus.abandoned,
      xpEligible: s.attempt.xpEligible,
      xpMultiplier: s.attempt.xpMultiplier,
      chargedEnergy: s.attempt.chargedEnergy,
      currentStep: s.attempt.currentStep,
      totalSteps: s.attempt.totalSteps,
      stepTarget: s.attempt.stepTarget,
      timeLimitSec: s.attempt.timeLimitSec,
      startedAt: s.attempt.startedAt,
      expiresAt: s.attempt.expiresAt,
      timeBoostUsedForUnit: s.attempt.timeBoostUsedForUnit,
      timeBoostPriceDiamonds: s.attempt.timeBoostPriceDiamonds,
      timeBoostAddSec: s.attempt.timeBoostAddSec,
    );
    notifyListeners();
  }
}
