enum SessionMode { practice, startFresh, mockExam, mistakesReview }

class TestSessionArgs {
  final String topicId;
  final String topicTitle;
  final SessionMode mode;
  final int? initialQuestionIndex;
  final int? questionLimit;
  final List<QuestionModel>? presetQuestions;

  const TestSessionArgs({
    required this.topicId,
    required this.topicTitle,
    required this.mode,
    this.initialQuestionIndex,
    this.questionLimit,
    this.presetQuestions,
  });

  factory TestSessionArgs.fromArguments(dynamic arguments) {
    if (arguments is TestSessionArgs) return arguments;
    if (arguments is Map) {
      final modeName = arguments['mode'];
      final mode = modeName == SessionMode.startFresh ||
              modeName == 'startFresh'
          ? SessionMode.startFresh
          : modeName == SessionMode.mockExam || modeName == 'mockExam'
              ? SessionMode.mockExam
              : modeName == SessionMode.mistakesReview ||
                      modeName == 'mistakesReview'
                  ? SessionMode.mistakesReview
                  : SessionMode.practice;

      return TestSessionArgs(
        topicId: arguments['topicId'] as String,
        topicTitle: arguments['topicTitle'] as String,
        mode: mode,
        initialQuestionIndex: arguments['initialQuestionIndex'] as int?,
        questionLimit: arguments['questionLimit'] as int?,
      );
    }
    throw ArgumentError('Invalid test session arguments');
  }

  static String draftKey(String topicId, SessionMode mode) =>
      '${topicId}_${mode.name}';
}

class SavedTestSession {
  final String topicId;
  final String topicTitle;
  final SessionMode mode;
  final int currentIndex;
  final Map<String, String> answers;
  final List<String> flaggedQuestionIds;
  final Map<String, int> questionDurations;
  final String startedAtIso;
  final String savedAtIso;

  const SavedTestSession({
    required this.topicId,
    required this.topicTitle,
    required this.mode,
    required this.currentIndex,
    required this.answers,
    required this.flaggedQuestionIds,
    required this.questionDurations,
    required this.startedAtIso,
    required this.savedAtIso,
  });

  String get storageKey => TestSessionArgs.draftKey(topicId, mode);

  Map<String, dynamic> toJson() => {
        'topicId': topicId,
        'topicTitle': topicTitle,
        'mode': mode.name,
        'currentIndex': currentIndex,
        'answers': answers,
        'flaggedQuestionIds': flaggedQuestionIds,
        'questionDurations': questionDurations,
        'startedAtIso': startedAtIso,
        'savedAtIso': savedAtIso,
      };

  factory SavedTestSession.fromJson(Map<String, dynamic> json) {
    return SavedTestSession(
      topicId: json['topicId'] as String,
      topicTitle: json['topicTitle'] as String,
      mode: () {
        final name = json['mode'] as String?;
        if (name == SessionMode.startFresh.name) return SessionMode.startFresh;
        if (name == SessionMode.mockExam.name) return SessionMode.mockExam;
        if (name == SessionMode.mistakesReview.name) {
          return SessionMode.mistakesReview;
        }
        return SessionMode.practice;
      }(),
      currentIndex: json['currentIndex'] as int? ?? 0,
      answers: Map<String, String>.from(json['answers'] as Map? ?? {}),
      flaggedQuestionIds: List<String>.from(
        json['flaggedQuestionIds'] as List? ?? [],
      ),
      questionDurations: Map<String, int>.from(
        (json['questionDurations'] as Map? ?? {}).map(
          (key, value) => MapEntry(key as String, value as int),
        ),
      ),
      startedAtIso: json['startedAtIso'] as String,
      savedAtIso: json['savedAtIso'] as String,
    );
  }
}

class AnswerOption {
  final String id;
  final String text;

  const AnswerOption({required this.id, required this.text});
}

enum QuestionDifficulty { easy, medium, hard }

class QuestionModel {
  final String id;
  final String text;
  final List<AnswerOption> options;
  final String correctOptionId;
  /// Short explanation why the correct option is right (PDF §0.1 / §1.1).
  final String? explanation;
  final QuestionDifficulty difficulty;

  const QuestionModel({
    required this.id,
    required this.text,
    required this.options,
    required this.correctOptionId,
    this.explanation,
    this.difficulty = QuestionDifficulty.medium,
  });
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
  });

  int get wrongCount {
    if (questionStats.isEmpty) return totalQuestions - correctCount;
    return questionStats.where((s) => s.wasAnswered && !s.isCorrect).length;
  }

  int get emptyCount {
    if (questionStats.isEmpty) return 0;
    return questionStats.where((s) => !s.wasAnswered).length;
  }

  int get scorePercent =>
      totalQuestions == 0 ? 0 : (correctCount * 100 ~/ totalQuestions);

  bool get isGreatScore => scorePercent >= 80;
}
