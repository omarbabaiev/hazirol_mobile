import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';

class QuizProgressRecord {
  const QuizProgressRecord({
    required this.quizId,
    required this.bestScorePercent,
    required this.earnedStars,
    required this.attemptsCount,
    required this.updatedAt,
  });

  final String quizId;
  final int bestScorePercent;
  final int earnedStars;
  final int attemptsCount;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
        'quizId': quizId,
        'bestScorePercent': bestScorePercent,
        'earnedStars': earnedStars,
        'attemptsCount': attemptsCount,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory QuizProgressRecord.fromJson(Map<String, dynamic> json) {
    return QuizProgressRecord(
      quizId: json['quizId'] as String? ?? '',
      bestScorePercent: (json['bestScorePercent'] as num?)?.toInt() ?? 0,
      earnedStars: (json['earnedStars'] as num?)?.toInt() ?? 0,
      attemptsCount: (json['attemptsCount'] as num?)?.toInt() ?? 0,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// Contract for reading and persisting user quiz progress.
abstract class ProgressRepository {
  Listenable get changes;
  Future<void> saveQuizResult(QuizAttemptResult result);
  QuizProgressRecord? getQuizProgress(String quizId);
  Iterable<QuizProgressRecord> get allQuizProgress;
  int getCompletedQuizzesCount();
  int getDailySolvedCount();
  String? getLastSubjectId();
  String? getLastTopicId();
}
