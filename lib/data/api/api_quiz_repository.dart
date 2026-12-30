import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/network/json_read.dart';
import 'package:hazirol_mobile/data/models/question.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/repositories/quiz_repository.dart';

class ServerAnswerResult {
  const ServerAnswerResult({
    required this.questionId,
    required this.outcome,
    this.selectedLabel,
    this.answerText,
    this.correctLabel,
    this.explanation,
    this.locked = false,
    this.wasChecked = false,
    this.energy,
  });

  final String questionId;
  final String outcome;
  final String? selectedLabel;
  final String? answerText;
  final String? correctLabel;
  final String? explanation;
  final bool locked;
  final bool wasChecked;
  final Map<String, dynamic>? energy;

  bool get isCorrect => outcome.toUpperCase() == 'CORRECT';
  bool get isWrong => outcome.toUpperCase() == 'WRONG';
}

class CustomPracticeStatus {
  const CustomPracticeStatus({
    required this.available,
    required this.questionCount,
    required this.topicCount,
    required this.diamondCost,
    required this.balance,
    this.activeAttemptId,
  });

  final bool available;
  final int questionCount;
  final int topicCount;
  final int diamondCost;
  final int balance;
  final String? activeAttemptId;

  factory CustomPracticeStatus.fromJson(Map<String, dynamic> json) =>
      CustomPracticeStatus(
        available: jBool(json['available']),
        questionCount: jInt(json['questionCount']),
        topicCount: jInt(json['topicCount']),
        diamondCost: jInt(json['diamondCost']),
        balance: jInt(json['balance']),
        activeAttemptId: jStr(json['activeAttemptId']),
      );
}

class ActiveAttempt {
  ActiveAttempt._(this.id, Map<String, dynamic> json)
      : quizId = jStr(json['quizId']) ?? '',
        subjectId = jStr(json['subjectId']) ?? '',
        topicId = jStr(json['topicId']) ?? '',
        format = jStr(json['format']) ?? '',
        answered = jInt(json['answeredCount']),
        total =
            json['questions'] is List ? (json['questions'] as List).length : 0;

  final String id, quizId, subjectId, topicId, format;
  final int answered, total;

  static ActiveAttempt? parse(Map<String, dynamic> json) {
    final id = jStr(json['attemptId']);
    if (id == null || (json['status'] ?? 'IN_PROGRESS') != 'IN_PROGRESS') {
      return null;
    }
    return ActiveAttempt._(id, json);
  }
}

class AttemptConflict extends ApiException {
  const AttemptConflict(this.attempt)
      : super(
            status: 409,
            message: 'Yeni testə başlamazdan əvvəl yarımçıq testi tamamla.');
  final ActiveAttempt attempt;
}

class ApiQuizRepository implements QuizRepository {
  ApiQuizRepository({required ApiClient client}) : _client = client;

  final ApiClient _client;

  Future<List<ActiveAttempt>> activeAttempts() async {
    final items =
        await _client.getList(ApiConstants.attemptsInProgress, auth: true);
    return items
        .map(jMap)
        .whereType<Map<String, dynamic>>()
        .map(ActiveAttempt.parse)
        .whereType<ActiveAttempt>()
        .toList();
  }

  Future<QuizSession> resume(ActiveAttempt attempt) async {
    final data =
        await _client.get(ApiConstants.attempt(attempt.id), auth: true);
    if (data == null ||
        ActiveAttempt.parse(data)?.id != attempt.id ||
        (attempt.quizId.isNotEmpty && data['quizId'] != attempt.quizId)) {
      throw const ApiException(
          message: 'Bu test artıq aktiv deyil. Dərslərə qayıt.');
    }
    return _mapAttemptSession(data, fallbackQuizId: attempt.quizId);
  }

  /// Abandons an in-progress attempt on the server. Safe to retry (idempotent).
  Future<void> abandonAttempt(String attemptId) async {
    if (attemptId.trim().isEmpty) return;
    await _client.post(ApiConstants.attemptAbandon(attemptId), auth: true);
  }

  @override
  Future<List<Question>> getQuestions(String quizId) async {
    final session = await startSession(quizId);
    return session.questions;
  }

  @override
  Future<QuizSession> startSession(
    String quizId, {
    String? mode,
    String? paymentMethod,
    String? idempotencyKey,
  }) async {
    Map<String, dynamic>? json;
    final key = idempotencyKey ?? newIdempotencyKey();
    try {
      json = await _client.post(
        ApiConstants.attempts,
        auth: true,
        headers: {
          if (paymentMethod != null || idempotencyKey != null)
            'Idempotency-Key': key,
        },
        body: {
          'quizId': quizId,
          if (mode != null) 'mode': mode,
          if (paymentMethod != null) 'paymentMethod': paymentMethod,
          if (paymentMethod != null || idempotencyKey != null)
            'idempotencyKey': key,
        },
      );
    } on ApiException catch (e) {
      if (e.status != 409) rethrow;
      final active = await activeAttempts();
      final same = active.where((a) => a.quizId == quizId).firstOrNull;
      if (same != null) return resume(same);
      if (active.isNotEmpty) throw AttemptConflict(active.first);
      rethrow;
    }

    if (json == null) {
      throw const ApiException(message: 'Test cəhdi başladılmadı.');
    }
    return _mapAttemptSession(json, fallbackQuizId: quizId);
  }

  Future<QuizSession> startMistakeReplay({
    String? subjectId,
    List<String>? questionIds,
  }) =>
      _startReview(ApiConstants.examMistakesReplay, {
        if (subjectId != null && subjectId.isNotEmpty) 'subjectId': subjectId,
        if (questionIds != null && questionIds.isNotEmpty)
          'questionIds': questionIds,
      });

  Future<QuizSession> startWeakTopicsReview({String? subjectId}) =>
      _startReview(ApiConstants.weakTopicsReview, {
        if (subjectId != null && subjectId.isNotEmpty) 'subjectId': subjectId,
      });

  Future<QuizSession> _startReview(
      String path, Map<String, dynamic> body) async {
    try {
      final json = await _client.post(path, auth: true, body: body);
      if (json == null) {
        throw const ApiException(message: 'Təkrar sınağı başladılmadı.');
      }
      return _mapAttemptSession(json, fallbackQuizId: '');
    } on ApiException catch (e) {
      if (e.status != 409) rethrow;
      final active = await activeAttempts();
      if (active.isNotEmpty) throw AttemptConflict(active.first);
      rethrow;
    }
  }

  Future<CustomPracticeStatus> getCustomPracticeStatus() async {
    final json = await _client.get(
      ApiConstants.attemptsCustomPractice,
      auth: true,
    );
    if (json == null) {
      return const CustomPracticeStatus(
        available: false,
        questionCount: 0,
        topicCount: 0,
        diamondCost: 0,
        balance: 0,
      );
    }
    return CustomPracticeStatus.fromJson(json);
  }

  QuizSession _mapAttemptSession(
    Map<String, dynamic> json, {
    required String fallbackQuizId,
  }) {
    final attemptId = jStr(json['attemptId']) ?? '';
    if (attemptId.isEmpty) {
      throw const ApiException(message: 'Test cəhdi başladılmadı.');
    }
    final quizId = jStr(json['quizId']) ?? fallbackQuizId;
    final rawExpiresAt = jDate(json['expiresAt']);
    final expiresAt = rawExpiresAt?.add(_client.clockSkew);
    final currentPos = jIntOrNull(json['currentPosition']);
    final rawQuestions = jList(json['questions'], _AttemptQuestionDto.fromJson)
      ..sort((a, b) => a.position.compareTo(b.position));

    final questions = [
      for (final q in rawQuestions)
        Question(
          id: q.questionId,
          prompt: q.text,
          imageUrl: q.imageUrl,
          options: [
            for (final o in q.options)
              AnswerOption(id: o.label, text: o.text, imageUrl: o.imageUrl),
          ],
          correctOptionId: q.correctLabel ?? '',
          explanation: '',
        ),
    ];

    final initialAnswers = <String, String>{
      for (final q in rawQuestions)
        if (q.selectedLabel != null) q.questionId: q.selectedLabel!,
    };

    var initialIndex = 0;
    if (questions.isNotEmpty) {
      if (currentPos != null && currentPos >= 1) {
        initialIndex = (currentPos - 1).clamp(0, questions.length - 1);
      } else {
        final firstUnanswered =
            questions.indexWhere((q) => !initialAnswers.containsKey(q.id));
        if (firstUnanswered >= 0) {
          initialIndex = firstUnanswered;
        }
      }
    }

    // A checked lesson answer cannot be edited or submitted a second time.
    final locked = {
      for (final q in rawQuestions)
        if (q.locked) q.questionId
    };
    if (locked.isNotEmpty && rawQuestions[initialIndex].locked) {
      final next = rawQuestions.indexWhere((q) => !q.locked);
      if (next >= 0) initialIndex = next;
    }
    return QuizSession(
      lockedQuestionIds: locked,
      attemptId: attemptId,
      quizId: quizId,
      questions: questions,
      isServerGraded: true,
      expiresAt: expiresAt,
      initialQuestionIndex: initialIndex,
      initialAnswers: initialAnswers,
    );
  }

  @override
  Future<void> submitAnswer({
    required String attemptId,
    required String questionId,
    required String? optionId,
  }) async {
    await _client.put(
      ApiConstants.attemptAnswer(attemptId, questionId),
      auth: true,
      body: {'label': optionId},
    );
  }

  Future<ServerAnswerResult> submitAndCheckAnswer({
    required String attemptId,
    required String questionId,
    required String? optionId,
    String? answerText,
    bool check = true,
  }) async {
    final json = await _client.put(
      ApiConstants.attemptAnswer(attemptId, questionId),
      auth: true,
      body: {
        'label': optionId,
        if (answerText != null) 'answerText': answerText,
        'check': check,
      },
    );
    final rawOutcome = jStr(json?['outcome']);
    return ServerAnswerResult(
      questionId: jStr(json?['questionId']) ?? questionId,
      outcome: rawOutcome ?? 'BLANK',
      selectedLabel: jStr(json?['selectedLabel']) ?? optionId,
      answerText: jStr(json?['answerText']) ?? answerText,
      correctLabel: jStr(json?['correctLabel']),
      explanation: jStr(json?['explanation']),
      locked: jBool(json?['locked']),
      wasChecked: rawOutcome != null,
      energy: jMap(json?['energy']),
    );
  }

  Future<bool> setFlag({
    required String attemptId,
    required String questionId,
    required bool flagged,
  }) async {
    final json = await _client.put(
      ApiConstants.attemptFlag(attemptId, questionId),
      auth: true,
      body: {'flagged': flagged},
    );
    return jBool(json?['flagged'], flagged);
  }

  @override
  Future<void> savePosition({
    required String attemptId,
    required int position,
  }) async {
    await _client.put(
      ApiConstants.attemptProgress(attemptId),
      auth: true,
      body: {'position': position},
    );
  }

  @override
  Future<QuizAttemptResult> finishSession({
    required String attemptId,
    required String quizId,
    required String topicId,
    required String subjectId,
    required String quizTitle,
    required List<Question> questions,
    required Duration fallbackElapsed,
  }) async {
    Map<String, dynamic>? json;
    try {
      json = await _client.post(
        ApiConstants.attemptFinish(attemptId),
        auth: true,
      );
    } on ApiException catch (e) {
      if (e.status != 409) rethrow;
      json = await _client.get(
        ApiConstants.attemptResult(attemptId),
        auth: true,
      );
    }
    if (json == null) {
      throw const ApiException(message: 'Test nəticəsi alınmadı.');
    }

    final correctCount = jInt(json['correctCount']);
    final wrongCount = jInt(json['wrongCount']);
    final blankCount = jInt(json['blankCount']);
    final scorePct = jDouble(json['scorePct']).round().clamp(0, 100);
    final durationMs = jInt(json['durationMs']);
    final items = jList(json['items'], _ResultItemDto.fromJson)
      ..sort((a, b) => a.position.compareTo(b.position));

    final answered = <AnsweredQuestion>[
      for (final item in items)
        AnsweredQuestion(
          question: Question(
            id: item.questionId,
            prompt: item.text,
            imageUrl: item.imageUrl,
            options: [
              for (final o in item.options)
                AnswerOption(id: o.label, text: o.text, imageUrl: o.imageUrl),
            ],
            correctOptionId: item.correctLabel ?? '',
            explanation: item.explanationVisible
                ? (item.explanation ?? '')
                : (item.explanation?.isNotEmpty == true
                    ? item.explanation!
                    : 'Bu sualın izahı ödənişli plana daxildir.'),
            explanationVisible: item.explanationVisible,
          ),
          selectedOptionId: item.selectedLabel ?? '',
          outcome: item.outcome,
        ),
    ];

    final scores = jList(json['topicScores'], (row) {
      final correct = jInt(row['correctCount']);
      final total = correct + jInt(row['wrongCount']) + jInt(row['blankCount']);
      final percent = jDoubleOrNull(row['scorePct']);
      if (total <= 0 && percent == null) return null;
      return TopicScore(
        topicId: jStr(row['topicId']) ?? '',
        title: jStr(row['title'])?.trim() ?? '',
        correct: correct,
        total: total,
        percent: (percent ?? 100 * correct / total).clamp(0, 100).round(),
      );
    }).whereType<TopicScore>().toList()
      ..sort((a, b) => a.percent.compareTo(b.percent));
    final recommendations = jList(
        json['recommendations'],
        (row) => StudyRecommendation(
              topicId: jStr(row['topicId']) ?? '',
              reason: jStr(row['reason'])?.trim() ?? '',
              questionCount: jInt(row['suggestedQuestionCount']),
              highPriority: row['priority'] == 'HIGH',
            ));

    return QuizAttemptResult(
      topicScores: scores,
      recommendations: recommendations,
      attemptId: attemptId,
      quizId: quizId,
      topicId: topicId,
      subjectId: subjectId,
      quizTitle: quizTitle,
      answers: answered,
      elapsed:
          durationMs > 0 ? Duration(milliseconds: durationMs) : fallbackElapsed,
      serverCorrectCount: correctCount,
      serverWrongCount: wrongCount,
      serverBlankCount: blankCount,
      serverScorePercent: scorePct,
    );
  }
}

class _OptionDto {
  const _OptionDto({
    required this.label,
    required this.text,
    this.imageUrl,
  });

  final String label;
  final String text;
  final String? imageUrl;

  factory _OptionDto.fromJson(Map<String, dynamic> json) => _OptionDto(
        label: jStr(json['label']) ?? '',
        text: jStr(json['text']) ?? '',
        imageUrl: jStr(json['imageUrl']),
      );
}

class _AttemptQuestionDto {
  const _AttemptQuestionDto({
    required this.position,
    required this.questionId,
    required this.text,
    required this.options,
    this.imageUrl,
    this.selectedLabel,
    this.correctLabel,
    required this.locked,
  });

  final int position;
  final String questionId;
  final String text;
  final String? imageUrl;
  final List<_OptionDto> options;
  final String? selectedLabel;
  final String? correctLabel;
  final bool locked;

  factory _AttemptQuestionDto.fromJson(Map<String, dynamic> json) =>
      _AttemptQuestionDto(
        position: jInt(json['position']),
        questionId: jStr(json['questionId']) ?? '',
        text: jStr(json['text']) ?? '',
        imageUrl: jStr(json['imageUrl']),
        options: jList(json['options'], _OptionDto.fromJson),
        selectedLabel: jStr(json['selectedLabel']),
        correctLabel: jStr(json['correctLabel']),
        locked: jBool(json['answerLocked']),
      );
}

class _ResultItemDto {
  const _ResultItemDto({
    required this.position,
    required this.questionId,
    required this.text,
    required this.options,
    required this.explanationVisible,
    this.imageUrl,
    this.selectedLabel,
    this.correctLabel,
    this.explanation,
    this.outcome,
  });

  final int position;
  final String questionId;
  final String text;
  final String? imageUrl;
  final List<_OptionDto> options;
  final String? selectedLabel;
  final String? correctLabel;
  final String? explanation;
  final bool explanationVisible;
  final String? outcome;

  factory _ResultItemDto.fromJson(Map<String, dynamic> json) => _ResultItemDto(
        position: jInt(json['position']),
        questionId: jStr(json['questionId']) ?? '',
        text: jStr(json['text']) ?? '',
        imageUrl: jStr(json['imageUrl']),
        options: jList(json['options'], _OptionDto.fromJson),
        selectedLabel: jStr(json['selectedLabel']),
        correctLabel: jStr(json['correctLabel']),
        explanation: jStr(json['explanation']),
        explanationVisible: jBool(json['explanationVisible'], true),
        outcome: jStr(json['outcome']),
      );
}
