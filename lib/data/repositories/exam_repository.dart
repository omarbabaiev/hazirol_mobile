import 'package:hazirol_mobile/core/constants/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/exam_models.dart';
import 'package:hazirol_mobile/data/models/json_read.dart';

class ExamRepository {
  ExamRepository(this._client);

  final ApiClient _client;

  Future<ExamAttempt> startAttempt(
    String quizId, {
    bool payWithCoins = false,
  }) async {
    final json = await _client.post(
      ApiConstants.attempts,
      auth: true,
      body: {'quizId': quizId, if (payWithCoins) 'payWithCoins': true},
    );
    return _attempt(json);
  }

  Future<ExamAttempt> getAttempt(String attemptId) async {
    final json = await _client.get(ApiConstants.attempt(attemptId), auth: true);
    return _attempt(json);
  }

  Future<List<ExamAttempt>> getInProgress() async {
    final list =
        await _client.getList(ApiConstants.attemptsInProgress, auth: true);
    return jList(list, ExamAttempt.fromJson);
  }

  Future<List<AttemptSummary>> getHistory({
    String? quizId,
    String? topicId,
    String? format,
    int page = 0,
    int size = 50,
  }) async {
    final list = await _client.getList(
      ApiConstants.attemptsHistory,
      auth: true,
      query: {
        if (quizId != null) 'quizId': quizId,
        if (topicId != null) 'topicId': topicId,
        if (format != null) 'format': format,
        'page': '$page',
        'size': '$size',
      },
    );
    return jList(list, AttemptSummary.fromJson);
  }

  /// [label] null clears the answer.
  Future<void> answer({
    required String attemptId,
    required String questionId,
    String? label,
  }) async {
    await _client.put(
      ApiConstants.attemptAnswer(attemptId, questionId),
      auth: true,
      body: {'label': label},
    );
  }

  Future<void> flag({
    required String attemptId,
    required String questionId,
    required bool flagged,
  }) async {
    await _client.put(
      ApiConstants.attemptFlag(attemptId, questionId),
      auth: true,
      body: {'flagged': flagged},
    );
  }

  Future<AttemptResult> finish(String attemptId) async {
    final json = await _client.post(
      ApiConstants.attemptFinish(attemptId),
      auth: true,
    );
    return _result(json);
  }

  Future<AttemptResult> getResult(String attemptId) async {
    final json = await _client.get(
      ApiConstants.attemptResult(attemptId),
      auth: true,
    );
    return _result(json);
  }

  Future<List<ExamMistake>> getMistakes({
    String? subjectId,
    String? status,
    int page = 0,
    int size = 50,
  }) async {
    final list = await _client.getList(
      ApiConstants.mistakes,
      auth: true,
      query: {
        if (subjectId != null) 'subjectId': subjectId,
        if (status != null) 'status': status,
        'page': '$page',
        'size': '$size',
      },
    );
    return jList(list, ExamMistake.fromJson);
  }

  Future<MistakeSummary> getMistakeSummary() async {
    final json = await _client.get(ApiConstants.mistakesSummary, auth: true);
    return json == null
        ? const MistakeSummary()
        : MistakeSummary.fromJson(json);
  }

  Future<ExamAttempt> replayMistakes({String? subjectId}) async {
    final json = await _client.post(
      ApiConstants.mistakesReplay,
      auth: true,
      body: {if (subjectId != null) 'subjectId': subjectId},
    );
    return _attempt(json);
  }

  Future<ExamAttempt> reviewWeakTopics({String? subjectId}) async {
    final json = await _client.post(
      ApiConstants.weakTopicsReview,
      auth: true,
      body: {if (subjectId != null) 'subjectId': subjectId},
    );
    return _attempt(json);
  }

  ExamAttempt _attempt(Map<String, dynamic>? json) {
    if (json == null) throw const ApiException(message: 'Boş cavab alındı');
    return ExamAttempt.fromJson(json);
  }

  AttemptResult _result(Map<String, dynamic>? json) {
    if (json == null) throw const ApiException(message: 'Boş cavab alındı');
    return AttemptResult.fromJson(json);
  }
}
