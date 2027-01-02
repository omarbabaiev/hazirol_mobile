import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/game_models.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/games_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';

class ApiGamesRepository extends ChangeNotifier implements GamesRepository {
  ApiGamesRepository({
    required ApiClient client,
    required KeyValueStore store,
    required AuthRepository auth,
  })  : _client = client,
        _store = store,
        _auth = auth {
    _auth.changes.addListener(notifyListeners);
  }

  final ApiClient _client;
  final KeyValueStore _store;
  final AuthRepository _auth;

  Duration _serverOffset = Duration.zero;
  GameCatalog? _lastCatalog;

  /// Approximate `serverTime - deviceUtcNow` learned from `/games/catalog`.
  Duration get serverOffset => _serverOffset;

  GameCatalog? get lastCatalog => _lastCatalog;

  DateTime get estimatedServerNowUtc => DateTime.now().toUtc().add(_serverOffset);

  String get scope {
    final user = _auth.currentUser;
    return '${user?.id}|${user?.activeTrackId}';
  }

  @override
  Listenable get changes => this;

  @override
  void dispose() {
    _auth.changes.removeListener(notifyListeners);
    super.dispose();
  }

  Future<void> clearKey(String storageKey) => _store.remove(storageKey);

  String getOrCreateKey(String storageKey) {
    final existing = _store.read<String>(storageKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final created = newIdempotencyKey();
    _store.write(storageKey, created);
    return created;
  }

  @override
  Future<GameCatalog> getCatalog() async {
    final data = await _client.get(ApiConstants.gamesCatalog, auth: true);
    if (data == null) throw const FormatException('Empty games catalog');
    final catalog = GameCatalog.fromJson(data);
    _serverOffset = catalog.serverTime.difference(DateTime.now().toUtc());
    _lastCatalog = catalog;
    notifyListeners();
    return catalog;
  }

  @override
  Future<List<DailyPlanItem>> getDailyPlan() async {
    final data = await _client.get(ApiConstants.progressDailyPlan, auth: true);
    final raw = data?['items'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => DailyPlanItem.fromJson(Map<String, dynamic>.from(e)))
        .whereType<DailyPlanItem>()
        .toList();
  }

  @override
  Future<List<GameAttempt>> getInProgressAttempts() async {
    final raw =
        await _client.getList(ApiConstants.gamesAttemptsInProgress, auth: true);
    return raw
        .whereType<Map>()
        .map((e) => GameAttempt.fromJson(Map<String, dynamic>.from(e)))
        .toList();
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
    final expectedScope = scope;
    final data = await _client.post(
      ApiConstants.gameStartAttempt(gameCode.apiValue),
      auth: true,
      headers: {'Idempotency-Key': idempotencyKey},
      body: {
        'placement': placement.apiValue,
        'expectedEnergyCost': expectedEnergyCost,
        if (subjectId != null) 'subjectId': subjectId,
        if (topicId != null) 'topicId': topicId,
      },
    );
    if (scope != expectedScope) {
      throw StateError('Account or track changed');
    }
    if (data == null) throw const FormatException('Empty attempt response');
    return GameAttempt.fromJson(data);
  }

  @override
  Future<GameAttempt> getAttempt(String attemptId) async {
    final data =
        await _client.get(ApiConstants.gameAttempt(attemptId), auth: true);
    if (data == null) throw const FormatException('Attempt not found');
    return GameAttempt.fromJson(data);
  }

  @override
  Future<GameAttempt> beginTimer(String attemptId) async {
    final data = await _client.post(
      ApiConstants.gameAttemptBeginTimer(attemptId),
      auth: true,
    );
    if (data == null) throw const FormatException('Empty begin-timer response');
    final attempt = GameAttempt.fromJson(data);
    if (attempt.serverTime != null) {
      _serverOffset = attempt.serverTime!.difference(DateTime.now().toUtc());
    }
    return attempt;
  }

  @override
  Future<GameBatchResult> submitPairBatch({
    required String attemptId,
    required int stepNo,
    required int batchSeq,
    required List<({String leftId, String rightId})> matchedPairs,
    required String idempotencyKey,
  }) async {
    final data = await _client.post(
      ApiConstants.gameAttemptBatch(attemptId),
      auth: true,
      headers: {'Idempotency-Key': idempotencyKey},
      body: {
        'stepNo': stepNo,
        'batchSeq': batchSeq,
        'matchedPairs': [
          for (final p in matchedPairs)
            {'leftId': p.leftId, 'rightId': p.rightId},
        ],
      },
    );
    if (data == null) throw const FormatException('Empty batch response');
    return GameBatchResult.fromJson(data);
  }

  @override
  Future<GameStepResult> completeStep({
    required String attemptId,
    required int stepNo,
    required Map<String, dynamic> answerPayload,
    required String idempotencyKey,
  }) async {
    final expectedScope = scope;
    final data = await _client.post(
      ApiConstants.gameAttemptStepComplete(attemptId, stepNo),
      auth: true,
      headers: {'Idempotency-Key': idempotencyKey},
      body: answerPayload,
    );
    if (scope != expectedScope) {
      throw StateError('Account or track changed');
    }
    if (data == null) throw const FormatException('Empty step response');
    notifyListeners();
    return GameStepResult.fromJson(data);
  }

  @override
  Future<TimeBoostResult> purchaseTimeBoost({
    required String attemptId,
    required int stepNo,
    required int expectedPriceDiamonds,
    required String idempotencyKey,
  }) async {
    final data = await _client.post(
      ApiConstants.gameAttemptTimeBoost(attemptId),
      auth: true,
      headers: {'Idempotency-Key': idempotencyKey},
      body: {
        'stepNo': stepNo,
        'expectedPriceDiamonds': expectedPriceDiamonds,
      },
    );
    if (data == null) throw const FormatException('Empty time-boost response');
    return TimeBoostResult.fromJson(data);
  }

  @override
  Future<GameAttemptSummary> finishAttempt({
    required String attemptId,
    required String idempotencyKey,
  }) async {
    final data = await _client.post(
      ApiConstants.gameAttemptFinish(attemptId),
      auth: true,
      headers: {'Idempotency-Key': idempotencyKey},
    );
    if (data == null) throw const FormatException('Empty finish response');
    notifyListeners();
    return GameAttemptSummary.fromJson(data);
  }

  @override
  Future<void> abandonAttempt({
    required String attemptId,
    required String idempotencyKey,
  }) async {
    try {
      await _client.post(
        ApiConstants.gameAttemptAbandon(attemptId),
        auth: true,
        headers: {'Idempotency-Key': idempotencyKey},
      );
    } on ApiException catch (e) {
      if (e.status != 409 && e.status != 404) rethrow;
    } finally {
      notifyListeners();
    }
  }
}
