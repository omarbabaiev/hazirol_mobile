class QuizLastAttempt {
  final int correctCount;
  final int wrongCount;
  final int durationSeconds;
  final String solvedAtIso;

  const QuizLastAttempt({
    required this.correctCount,
    required this.wrongCount,
    required this.durationSeconds,
    required this.solvedAtIso,
  });

  DateTime? get solvedAt => DateTime.tryParse(solvedAtIso);

  Map<String, dynamic> toJson() => {
        'correctCount': correctCount,
        'wrongCount': wrongCount,
        'durationSeconds': durationSeconds,
        'solvedAtIso': solvedAtIso,
      };

  factory QuizLastAttempt.fromJson(Map<String, dynamic> json) {
    return QuizLastAttempt(
      correctCount: json['correctCount'] as int? ?? 0,
      wrongCount: json['wrongCount'] as int? ?? 0,
      durationSeconds: json['durationSeconds'] as int? ?? 0,
      solvedAtIso: json['solvedAtIso'] as String? ?? '',
    );
  }
}

class UserProgressState {
  final int energyPoints;
  final int testsCompleted;
  final int totalQuestionsAnswered;
  final int scoreSum;
  final int scoreCount;
  final List<String> completedTopicIds;

  /// Completed topic count from `/progress/overview`.
  final int completedTopicsTotal;
  final int streakDays;
  final String? lastActiveDate;
  final int questionsThisWeek;
  final String? weekStartDate;
  final int questionsToday;
  final int testsCompletedToday;
  final String? todayDate;
  final int correctAnswersTotal;
  final int studySecondsTotal;
  final int correctThisWeek;
  final int studySecondsThisWeek;
  final List<String> activeDayDates;

  /// Last mock-exam scores (newest first), capped at 3.
  final List<int> recentMockScores;

  /// ISO date (yyyy-MM-dd) of last claimed daily streak XP reward.
  final String? lastStreakRewardDate;

  /// Best star rating per quiz/topic id (1–5).
  final Map<String, int> quizBestStars;

  /// Best score percent per quiz/topic id (0–100).
  final Map<String, int> quizBestScores;

  /// Last attempt stats per quiz id.
  final Map<String, QuizLastAttempt> quizLastAttempts;

  const UserProgressState({
    this.energyPoints = 0,
    this.testsCompleted = 0,
    this.totalQuestionsAnswered = 0,
    this.scoreSum = 0,
    this.scoreCount = 0,
    this.completedTopicIds = const [],
    this.completedTopicsTotal = 0,
    this.streakDays = 0,
    this.lastActiveDate,
    this.questionsThisWeek = 0,
    this.weekStartDate,
    this.questionsToday = 0,
    this.testsCompletedToday = 0,
    this.todayDate,
    this.correctAnswersTotal = 0,
    this.studySecondsTotal = 0,
    this.correctThisWeek = 0,
    this.studySecondsThisWeek = 0,
    this.activeDayDates = const [],
    this.recentMockScores = const [],
    this.lastStreakRewardDate,
    this.quizBestStars = const {},
    this.quizBestScores = const {},
    this.quizLastAttempts = const {},
  });

  factory UserProgressState.initial() => const UserProgressState();

  int get averageScore => scoreCount == 0 ? 0 : (scoreSum / scoreCount).round();

  int get accuracyPercent {
    if (totalQuestionsAnswered == 0) return 0;
    return (correctAnswersTotal * 100 ~/ totalQuestionsAnswered).clamp(0, 100);
  }

  int get weekAccuracyPercent {
    if (questionsThisWeek == 0) return 0;
    return (correctThisWeek * 100 ~/ questionsThisWeek).clamp(0, 100);
  }

  int get _completed => completedTopicsTotal > 0
      ? completedTopicsTotal
      : completedTopicIds.length;

  int completedTopicsCount(int totalTopics) => _completed;

  int openTopicsCount(int totalTopics) =>
      (totalTopics - _completed).clamp(0, totalTopics);

  int overallPreparationPercent(int totalTopics) {
    if (totalTopics == 0) return 0;
    return (_completed * 100 ~/ totalTopics).clamp(0, 100);
  }

  bool get isActiveToday {
    final today = _formatDate(DateTime.now());
    return lastActiveDate == today;
  }

  int activeDaysInCurrentWeek() {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final weekDates = List.generate(7, (i) {
      final d = monday.add(Duration(days: i));
      return _formatDate(d);
    });
    return activeDayDates.where(weekDates.contains).length;
  }

  int questionsUntilNextStage(int stageSize) {
    if (stageSize <= 0) return 0;
    final remainder = totalQuestionsAnswered % stageSize;
    return remainder == 0 && totalQuestionsAnswered > 0
        ? stageSize
        : stageSize - remainder;
  }

  UserProgressState syncedForToday(String today) {
    if (todayDate == today) return this;
    return copyWith(
      questionsToday: 0,
      testsCompletedToday: 0,
      todayDate: today,
    );
  }

  UserProgressState copyWith({
    int? energyPoints,
    int? testsCompleted,
    int? totalQuestionsAnswered,
    int? scoreSum,
    int? scoreCount,
    List<String>? completedTopicIds,
    int? completedTopicsTotal,
    int? streakDays,
    String? lastActiveDate,
    int? questionsThisWeek,
    String? weekStartDate,
    int? questionsToday,
    int? testsCompletedToday,
    String? todayDate,
    int? correctAnswersTotal,
    int? studySecondsTotal,
    int? correctThisWeek,
    int? studySecondsThisWeek,
    List<String>? activeDayDates,
    List<int>? recentMockScores,
    String? lastStreakRewardDate,
    Map<String, int>? quizBestStars,
    Map<String, int>? quizBestScores,
    Map<String, QuizLastAttempt>? quizLastAttempts,
  }) {
    return UserProgressState(
      energyPoints: energyPoints ?? this.energyPoints,
      testsCompleted: testsCompleted ?? this.testsCompleted,
      totalQuestionsAnswered:
          totalQuestionsAnswered ?? this.totalQuestionsAnswered,
      scoreSum: scoreSum ?? this.scoreSum,
      scoreCount: scoreCount ?? this.scoreCount,
      completedTopicIds: completedTopicIds ?? this.completedTopicIds,
      completedTopicsTotal: completedTopicsTotal ?? this.completedTopicsTotal,
      streakDays: streakDays ?? this.streakDays,
      lastActiveDate: lastActiveDate ?? this.lastActiveDate,
      questionsThisWeek: questionsThisWeek ?? this.questionsThisWeek,
      weekStartDate: weekStartDate ?? this.weekStartDate,
      questionsToday: questionsToday ?? this.questionsToday,
      testsCompletedToday: testsCompletedToday ?? this.testsCompletedToday,
      todayDate: todayDate ?? this.todayDate,
      correctAnswersTotal: correctAnswersTotal ?? this.correctAnswersTotal,
      studySecondsTotal: studySecondsTotal ?? this.studySecondsTotal,
      correctThisWeek: correctThisWeek ?? this.correctThisWeek,
      studySecondsThisWeek: studySecondsThisWeek ?? this.studySecondsThisWeek,
      activeDayDates: activeDayDates ?? this.activeDayDates,
      recentMockScores: recentMockScores ?? this.recentMockScores,
      lastStreakRewardDate: lastStreakRewardDate ?? this.lastStreakRewardDate,
      quizBestStars: quizBestStars ?? this.quizBestStars,
      quizBestScores: quizBestScores ?? this.quizBestScores,
      quizLastAttempts: quizLastAttempts ?? this.quizLastAttempts,
    );
  }

  Map<String, dynamic> toJson() => {
        'energyPoints': energyPoints,
        'testsCompleted': testsCompleted,
        'totalQuestionsAnswered': totalQuestionsAnswered,
        'scoreSum': scoreSum,
        'scoreCount': scoreCount,
        'completedTopicIds': completedTopicIds,
        'completedTopicsTotal': completedTopicsTotal,
        'streakDays': streakDays,
        'lastActiveDate': lastActiveDate,
        'questionsThisWeek': questionsThisWeek,
        'weekStartDate': weekStartDate,
        'questionsToday': questionsToday,
        'testsCompletedToday': testsCompletedToday,
        'todayDate': todayDate,
        'correctAnswersTotal': correctAnswersTotal,
        'studySecondsTotal': studySecondsTotal,
        'correctThisWeek': correctThisWeek,
        'studySecondsThisWeek': studySecondsThisWeek,
        'activeDayDates': activeDayDates,
        'recentMockScores': recentMockScores,
        'lastStreakRewardDate': lastStreakRewardDate,
        'quizBestStars': quizBestStars,
        'quizBestScores': quizBestScores,
        'quizLastAttempts': quizLastAttempts.map(
          (key, value) => MapEntry(key, value.toJson()),
        ),
      };

  factory UserProgressState.fromJson(Map<String, dynamic> json) {
    return UserProgressState(
      energyPoints: json['energyPoints'] as int? ?? 0,
      testsCompleted: json['testsCompleted'] as int? ?? 0,
      totalQuestionsAnswered: json['totalQuestionsAnswered'] as int? ?? 0,
      scoreSum: json['scoreSum'] as int? ?? 0,
      scoreCount: json['scoreCount'] as int? ?? 0,
      completedTopicIds: (json['completedTopicIds'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      completedTopicsTotal: json['completedTopicsTotal'] as int? ?? 0,
      streakDays: json['streakDays'] as int? ?? 0,
      lastActiveDate: json['lastActiveDate'] as String?,
      questionsThisWeek: json['questionsThisWeek'] as int? ?? 0,
      weekStartDate: json['weekStartDate'] as String?,
      questionsToday: json['questionsToday'] as int? ?? 0,
      testsCompletedToday: json['testsCompletedToday'] as int? ?? 0,
      todayDate: json['todayDate'] as String?,
      correctAnswersTotal: json['correctAnswersTotal'] as int? ?? 0,
      studySecondsTotal: json['studySecondsTotal'] as int? ?? 0,
      correctThisWeek: json['correctThisWeek'] as int? ?? 0,
      studySecondsThisWeek: json['studySecondsThisWeek'] as int? ?? 0,
      activeDayDates: (json['activeDayDates'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      recentMockScores: (json['recentMockScores'] as List<dynamic>?)
              ?.map((e) => e as int)
              .toList() ??
          const [],
      lastStreakRewardDate: json['lastStreakRewardDate'] as String?,
      quizBestStars: _stringIntMap(json['quizBestStars']),
      quizBestScores: _stringIntMap(json['quizBestScores']),
      quizLastAttempts: _quizLastAttemptsMap(json['quizLastAttempts']),
    );
  }

  static Map<String, int> _stringIntMap(dynamic raw) {
    if (raw is! Map) return const {};
    return raw.map(
      (key, value) => MapEntry(key.toString(), (value as num).toInt()),
    );
  }

  static Map<String, QuizLastAttempt> _quizLastAttemptsMap(dynamic raw) {
    if (raw is! Map) return const {};
    final out = <String, QuizLastAttempt>{};
    raw.forEach((key, value) {
      if (value is Map) {
        out[key.toString()] = QuizLastAttempt.fromJson(
          Map<String, dynamic>.from(value),
        );
      }
    });
    return out;
  }

  static String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
