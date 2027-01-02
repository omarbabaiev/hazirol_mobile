import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/data/models/game_models.dart';

abstract interface class GamesRepository {
  Listenable get changes;

  Future<GameCatalog> getCatalog();

  Future<List<DailyPlanItem>> getDailyPlan();

  Future<List<GameAttempt>> getInProgressAttempts();

  Future<GameAttempt> startAttempt({
    required GameCode gameCode,
    required GamePlacement placement,
    required int expectedEnergyCost,
    required String idempotencyKey,
    String? subjectId,
    String? topicId,
  });

  Future<GameAttempt> getAttempt(String attemptId);

  Future<GameAttempt> beginTimer(String attemptId);

  Future<GameBatchResult> submitPairBatch({
    required String attemptId,
    required int stepNo,
    required int batchSeq,
    required List<({String leftId, String rightId})> matchedPairs,
    required String idempotencyKey,
  });

  Future<GameStepResult> completeStep({
    required String attemptId,
    required int stepNo,
    required Map<String, dynamic> answerPayload,
    required String idempotencyKey,
  });

  Future<TimeBoostResult> purchaseTimeBoost({
    required String attemptId,
    required int stepNo,
    required int expectedPriceDiamonds,
    required String idempotencyKey,
  });

  Future<GameAttemptSummary> finishAttempt({
    required String attemptId,
    required String idempotencyKey,
  });

  Future<void> abandonAttempt({
    required String attemptId,
    required String idempotencyKey,
  });
}
