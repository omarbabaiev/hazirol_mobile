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
  });

  final String questionId;
  final String outcome;
  final String? selectedLabel;
  final String? answerText;
  final String? correctLabel;
  final String? explanation;
  final bool locked;
  final bool wasChecked;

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

class ApiQuizRepository implements QuizRepository {
  ApiQuizRepository({required ApiClient client}) : _client = client;

  final ApiClient _client;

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
      try {
        final inProgress = await _client.getList(
          ApiConstants.attemptsInProgress,
          auth: true,
        );
        for (final item in inProgress) {
          final map = jMap(item);
          if (map != null && jStr(map['quizId']) == quizId) {
            json = map;
            break;
          }
        }
        if (json == null && inProgress.isNotEmpty) {
          throw const ApiException(
            message:
                'Hazırda davam edən başqa bir testiniz var. Əvvəlcə onu tamamlayın.',
            status: 409,
          );
        }
      } on ApiException {
        rethrow;
      } catch (_) {}
      if (json == null) rethrow;
    }

    if (json == null) {
      throw const ApiException(message: 'Test cəhdi başladılmadı.');
    }
    return _mapAttemptSession(json, fallbackQuizId: quizId);
  }

  Future<QuizSession> startMistakeReplay({
    String? subjectId,
    List<String>? questionIds,
  }) async {
    final json = await _client.post(
      ApiConstants.examMistakesReplay,
      auth: true,
      body: {
        if (subjectId != null && subjectId.isNotEmpty) 'subjectId': subjectId,
        if (questionIds != null && questionIds.isNotEmpty)
          'questionIds': questionIds,
      },
    );
    if (json == null) {
      throw const ApiException(message: 'Təkrar sınağı başladılmadı.');
    }
    return _mapAttemptSession(json, fallbackQuizId: '');
  }

  Future<QuizSession> startWeakTopicsReview({String? subjectId}) async {
    final json = await _client.post(
      ApiConstants.weakTopicsReview,
      auth: true,
      body: {
        if (subjectId != null && subjectId.isNotEmpty) 'subjectId': subjectId,
      },
    );
    if (json == null) {
      throw const ApiException(message: 'Zəif mövzu təkrarı başladılmadı.');
    }
    return _mapAttemptSession(json, fallbackQuizId: '');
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
          correctOptionId: '',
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

    return QuizSession(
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

    return QuizAttemptResult(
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
  });

  final int position;
  final String questionId;
  final String text;
  final String? imageUrl;
  final List<_OptionDto> options;
  final String? selectedLabel;

  factory _AttemptQuestionDto.fromJson(Map<String, dynamic> json) =>
      _AttemptQuestionDto(
        position: jInt(json['position']),
        questionId: jStr(json['questionId']) ?? '',
        text: jStr(json['text']) ?? '',
        imageUrl: jStr(json['imageUrl']),
        options: jList(json['options'], _OptionDto.fromJson),
        selectedLabel: jStr(json['selectedLabel']),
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
