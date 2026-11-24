import 'package:hazirol_mobile/core/utils/quiz_stars.dart';
import 'package:hazirol_mobile/data/models/catalog_models.dart';
import 'package:hazirol_mobile/data/models/exam_models.dart';

enum SessionMode { practice, startFresh, mockExam, mistakesReview }

/// Server-generated review attempts (no quiz id).
enum ReviewKind { mistakes, weakTopics }

/// Attempt `format` → session mode used for labels / retry.
SessionMode sessionModeForFormat(String? format) => switch (format) {
      QuizFormats.subjectMock ||
      QuizFormats.generalMock =>
        SessionMode.mockExam,
      QuizFormats.mistakeReview => SessionMode.mistakesReview,
      _ => SessionMode.practice,
    };

ReviewKind? reviewKindForFormat(String? format) => switch (format) {
      QuizFormats.mistakeReview => ReviewKind.mistakes,
      QuizFormats.weakTopicReview => ReviewKind.weakTopics,
      _ => null,
    };

class TestSessionArgs {
  /// Catalog topic id (or quiz id for mocks) — used for navigation/labels.
  final String topicId;
  final String topicTitle;
  final SessionMode mode;

  /// Quiz to start (`POST /exam/attempts`).
  final String? quizId;

  /// Resume an in-progress attempt (`GET /exam/attempts/{id}`).
  final String? attemptId;

  /// Start a mistakes / weak-topic review attempt.
  final ReviewKind? review;
  final String? subjectId;
  final int? initialQuestionIndex;

  /// Requests a single coin-funded attempt for an otherwise locked mock.
  /// The backend still verifies entitlement, balance and eligibility.
  final bool payWithCoins;

  const TestSessionArgs({
    required this.topicId,
    required this.topicTitle,
    required this.mode,
    this.quizId,
    this.attemptId,
    this.review,
    this.subjectId,
    this.initialQuestionIndex,
    this.payWithCoins = false,
  });

  factory TestSessionArgs.fromArguments(dynamic arguments) {
    if (arguments is TestSessionArgs) return arguments;
    if (arguments is Map) {
      final modeName = arguments['mode'];
      final mode =
          modeName == SessionMode.startFresh || modeName == 'startFresh'
              ? SessionMode.startFresh
              : modeName == SessionMode.mockExam || modeName == 'mockExam'
                  ? SessionMode.mockExam
                  : modeName == SessionMode.mistakesReview ||
                          modeName == 'mistakesReview'
                      ? SessionMode.mistakesReview
                      : SessionMode.practice;

      return TestSessionArgs(
        topicId: arguments['topicId'] as String? ?? '',
        topicTitle: arguments['topicTitle'] as String? ?? '',
        mode: mode,
        quizId: arguments['quizId'] as String?,
        attemptId: arguments['attemptId'] as String?,
        subjectId: arguments['subjectId'] as String?,
        initialQuestionIndex: arguments['initialQuestionIndex'] as int?,
        payWithCoins: arguments['payWithCoins'] == true,
      );
    }
    throw ArgumentError('Invalid test session arguments');
  }
}

class AnswerOption {
  /// Backend option `label` (A, B, C…).
  final String id;
  final String text;
  final String? imageUrl;

  const AnswerOption({required this.id, required this.text, this.imageUrl});
}

enum QuestionDifficulty { easy, medium, hard }

class QuestionModel {
  final String id;
  final String text;
  final String? imageUrl;
  final List<AnswerOption> options;

  /// Known only after the attempt is finished.
  final String correctOptionId;
  final String? explanation;
  final QuestionDifficulty difficulty;

  const QuestionModel({
    required this.id,
    required this.text,
    this.imageUrl,
    required this.options,
    this.correctOptionId = '',
    this.explanation,
    this.difficulty = QuestionDifficulty.medium,
  });

  factory QuestionModel.fromAttempt(AttemptQuestion q) {
    return QuestionModel(
      id: q.questionId,
      text: q.text,
      imageUrl: q.imageUrl,
      options: [
        for (final o in q.options)
          AnswerOption(id: o.label, text: o.text, imageUrl: o.imageUrl),
      ],
      difficulty: switch (q.difficulty?.toUpperCase()) {
        'EASY' => QuestionDifficulty.easy,
        'HARD' => QuestionDifficulty.hard,
        _ => QuestionDifficulty.medium,
      },
    );
  }
}

class QuestionResultStat {
  final int questionNumber;
  final String questionId;
  final int durationSeconds;
  final bool isCorrect;
  final bool wasAnswered;
  final bool wasFlagged;

  const QuestionResultStat({
    required this.questionNumber,
    required this.questionId,
    required this.durationSeconds,
    required this.isCorrect,
    required this.wasAnswered,
    this.wasFlagged = false,
  });
}

class TestResultModel {
  final String topicId;
  final String topicTitle;
  final SessionMode mode;
  final int totalQuestions;
  final int correctCount;
  final int durationSeconds;
  final List<QuestionResultStat> questionStats;
  final int earnedXp;
  final bool countsTowardProgress;

  /// Stars earned this session (0 if not counted toward progress).
  final int earnedStars;

  /// True when this session set a new best star record.
  final bool isNewStarRecord;

  /// Best stars for this quiz after recording (0 if none).
  final int bestStars;

  final String? attemptId;
  final String? quizId;
  final ReviewKind? review;
  final String? subjectId;

  /// Backend `scorePct` (0–100).
  final double? apiScorePct;

  /// Per-question review with correct labels and explanations.
  final List<ResultItem> reviewItems;
  final List<SubjectScore> subjectScores;

  /// Reopened from attempt history — no XP / record / celebration.
  final bool fromHistory;

  const TestResultModel({
    required this.topicId,
    required this.topicTitle,
    required this.mode,
    required this.totalQuestions,
    required this.correctCount,
    required this.durationSeconds,
    this.questionStats = const [],
    this.earnedXp = 0,
    this.countsTowardProgress = true,
    this.earnedStars = 0,
    this.isNewStarRecord = false,
    this.bestStars = 0,
    this.attemptId,
    this.quizId,
    this.review,
    this.subjectId,
    this.apiScorePct,
    this.reviewItems = const [],
    this.subjectScores = const [],
    this.fromHistory = false,
  });

  /// Maps a finished attempt (`/finish` or `/result`) to the result screen
  /// model. [questionIds] keeps the session order; defaults to item order.
  factory TestResultModel.fromAttemptResult(
    AttemptResult api, {
    required String topicId,
    required String topicTitle,
    required SessionMode mode,
    List<String>? questionIds,
    Map<String, String> answers = const {},
    Set<String> flaggedQuestionIds = const {},
    Map<String, int> questionDurations = const {},
    int previousBest = 0,
    int fallbackDurationSeconds = 0,
    String? fallbackQuizId,
    ReviewKind? review,
    String? subjectId,
    int earnedXp = 0,
    bool fromHistory = false,
  }) {
    final itemsById = {for (final i in api.items) i.questionId: i};
    final ids = questionIds ?? [for (final i in api.items) i.questionId];
    final stats = <QuestionResultStat>[
      for (var i = 0; i < ids.length; i++)
        QuestionResultStat(
          questionNumber: i + 1,
          questionId: ids[i],
          durationSeconds: questionDurations[ids[i]] ?? 0,
          isCorrect: itemsById[ids[i]]?.isCorrect ?? false,
          wasAnswered: itemsById[ids[i]] == null
              ? answers.containsKey(ids[i])
              : !itemsById[ids[i]]!.isBlank,
          wasFlagged: flaggedQuestionIds.contains(ids[i]),
        ),
    ];

    final countsTowardProgress =
        mode == SessionMode.practice || mode == SessionMode.mockExam;
    final earnedStars =
        countsTowardProgress ? QuizStars.fromScore(api.scorePct.round()) : 0;
    final isNewStarRecord =
        !fromHistory && countsTowardProgress && earnedStars > previousBest;
    final total = api.total > 0 ? api.total : ids.length;

    return TestResultModel(
      topicId: topicId,
      topicTitle: topicTitle,
      mode: mode,
      totalQuestions: total,
      correctCount: api.correctCount,
      durationSeconds:
          api.durationMs > 0 ? api.durationMs ~/ 1000 : fallbackDurationSeconds,
      questionStats: stats,
      earnedXp: earnedXp,
      countsTowardProgress: countsTowardProgress,
      earnedStars: earnedStars,
      isNewStarRecord: isNewStarRecord,
      bestStars: isNewStarRecord
          ? earnedStars
          : (previousBest > 0 ? previousBest : earnedStars),
      attemptId: api.attemptId,
      quizId: api.quizId ?? fallbackQuizId,
      review: review,
      subjectId: subjectId,
      apiScorePct: api.scorePct,
      reviewItems: api.items,
      subjectScores: api.subjectScores,
      fromHistory: fromHistory,
    );
  }

  TestResultModel copyWithAttemptResult(AttemptResult api) {
    return TestResultModel(
      topicId: topicId,
      topicTitle: topicTitle,
      mode: mode,
      totalQuestions: totalQuestions,
      correctCount: api.correctCount,
      durationSeconds: durationSeconds,
      questionStats: questionStats,
      earnedXp: earnedXp,
      countsTowardProgress: countsTowardProgress,
      earnedStars: earnedStars,
      isNewStarRecord: isNewStarRecord,
      bestStars: bestStars,
      attemptId: api.attemptId,
      quizId: api.quizId ?? quizId,
      review: review,
      subjectId: subjectId,
      apiScorePct: api.scorePct,
      reviewItems: api.items,
      subjectScores:
          api.subjectScores.isNotEmpty ? api.subjectScores : subjectScores,
      fromHistory: fromHistory,
    );
  }

  int get wrongCount {
    if (questionStats.isEmpty) return totalQuestions - correctCount;
    return questionStats.where((s) => s.wasAnswered && !s.isCorrect).length;
  }

  int get emptyCount {
    if (questionStats.isEmpty) return 0;
    return questionStats.where((s) => !s.wasAnswered).length;
  }

  int get scorePercent {
    final api = apiScorePct;
    if (api != null) return api.round().clamp(0, 100);
    return totalQuestions == 0 ? 0 : (correctCount * 100 ~/ totalQuestions);
  }

  bool get isGreatScore => scorePercent >= 80;
}
