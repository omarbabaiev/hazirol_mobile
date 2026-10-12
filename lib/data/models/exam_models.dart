import 'package:hazirol_mobile/data/models/entitlement_models.dart';
import 'package:hazirol_mobile/data/models/json_read.dart';

class ExamOption {
  final String label;
  final String text;
  final String? imageUrl;

  const ExamOption({required this.label, required this.text, this.imageUrl});

  factory ExamOption.fromJson(Map<String, dynamic> json) => ExamOption(
        label: jStr(json['label']) ?? '',
        text: jStr(json['text']) ?? '',
        imageUrl: jStr(json['imageUrl']),
      );
}

/// `AttemptQuestionResponse`.
class AttemptQuestion {
  final int position;
  final String questionId;
  final String text;
  final String? imageUrl;
  final List<ExamOption> options;
  final String? difficulty;
  final String? selectedLabel;
  final bool flagged;

  const AttemptQuestion({
    required this.position,
    required this.questionId,
    required this.text,
    this.imageUrl,
    required this.options,
    this.difficulty,
    this.selectedLabel,
    this.flagged = false,
  });

  factory AttemptQuestion.fromJson(Map<String, dynamic> json) =>
      AttemptQuestion(
        position: jInt(json['position']),
        questionId: jStr(json['questionId']) ?? '',
        text: jStr(json['text']) ?? '',
        imageUrl: jStr(json['imageUrl']),
        options: jList(json['options'], ExamOption.fromJson),
        difficulty: jStr(json['difficulty']),
        selectedLabel: jStr(json['selectedLabel']),
        flagged: jBool(json['flagged']),
      );
}

/// `AttemptResponse`.
class ExamAttempt {
  final String attemptId;
  final String? quizId;
  final String format;
  final String? subjectId;
  final String? topicId;
  final DateTime? startedAt;
  final DateTime? expiresAt;
  final List<AttemptQuestion> questions;

  const ExamAttempt({
    required this.attemptId,
    this.quizId,
    required this.format,
    this.subjectId,
    this.topicId,
    this.startedAt,
    this.expiresAt,
    required this.questions,
  });

  factory ExamAttempt.fromJson(Map<String, dynamic> json) {
    final questions = jList(json['questions'], AttemptQuestion.fromJson)
      ..sort((a, b) => a.position.compareTo(b.position));
    return ExamAttempt(
      attemptId: jStr(json['attemptId']) ?? '',
      quizId: jStr(json['quizId']),
      format: jStr(json['format']) ?? '',
      subjectId: jStr(json['subjectId']),
      topicId: jStr(json['topicId']),
      startedAt: jDate(json['startedAt']),
      expiresAt: jDate(json['expiresAt']),
      questions: questions,
    );
  }

  int get answeredCount =>
      questions.where((q) => q.selectedLabel != null).length;
}

/// `AttemptSummaryResponse` (history).
class AttemptSummary {
  final String attemptId;
  final String? quizId;
  final String format;
  final String? subjectId;
  final String? topicId;
  final int correctCount;
  final int wrongCount;
  final int blankCount;
  final double scorePct;
  final int durationMs;
  final DateTime? finishedAt;

  const AttemptSummary({
    required this.attemptId,
    this.quizId,
    required this.format,
    this.subjectId,
    this.topicId,
    required this.correctCount,
    required this.wrongCount,
    required this.blankCount,
    required this.scorePct,
    required this.durationMs,
    this.finishedAt,
  });

  factory AttemptSummary.fromJson(Map<String, dynamic> json) => AttemptSummary(
        attemptId: jStr(json['attemptId']) ?? '',
        quizId: jStr(json['quizId']),
        format: jStr(json['format']) ?? '',
        subjectId: jStr(json['subjectId']),
        topicId: jStr(json['topicId']),
        correctCount: jInt(json['correctCount']),
        wrongCount: jInt(json['wrongCount']),
        blankCount: jInt(json['blankCount']),
        scorePct: jDouble(json['scorePct']),
        durationMs: jInt(json['durationMs']),
        finishedAt: jDate(json['finishedAt']),
      );

  int get total => correctCount + wrongCount + blankCount;
}

class SubjectScore {
  final String subjectId;
  final int correct;
  final int total;
  final double scorePct;

  const SubjectScore({
    required this.subjectId,
    required this.correct,
    required this.total,
    required this.scorePct,
  });

  factory SubjectScore.fromJson(Map<String, dynamic> json) => SubjectScore(
        subjectId: jStr(json['subjectId']) ?? '',
        correct: jInt(json['correct']),
        total: jInt(json['total']),
        scorePct: jDouble(json['scorePct']),
      );
}

/// `ResultItemResponse`.
class ResultItem {
  final int position;
  final String questionId;
  final String text;
  final String? imageUrl;
  final List<ExamOption> options;
  final String? selectedLabel;
  final String? correctLabel;

  /// CORRECT | WRONG | BLANK
  final String outcome;
  final String? explanation;
  final bool explanationVisible;
  final PaywallDecision? paywall;

  const ResultItem({
    required this.position,
    required this.questionId,
    required this.text,
    this.imageUrl,
    required this.options,
    this.selectedLabel,
    this.correctLabel,
    required this.outcome,
    this.explanation,
    this.explanationVisible = false,
    this.paywall,
  });

  factory ResultItem.fromJson(Map<String, dynamic> json) => ResultItem(
        position: jInt(json['position']),
        questionId: jStr(json['questionId']) ?? '',
        text: jStr(json['text']) ?? '',
        imageUrl: jStr(json['imageUrl']),
        options: jList(json['options'], ExamOption.fromJson),
        selectedLabel: jStr(json['selectedLabel']),
        correctLabel: jStr(json['correctLabel']),
        outcome: jStr(json['outcome']) ?? 'BLANK',
        explanation: jStr(json['explanation']),
        explanationVisible: jBool(json['explanationVisible']),
        paywall: PaywallDecision.tryParse(json['paywall']),
      );

  bool get isCorrect => outcome == 'CORRECT';
  bool get isBlank => outcome == 'BLANK';
}

/// `AttemptResultResponse`.
class AttemptResult {
  final String attemptId;
  final String? quizId;
  final String format;
  final int correctCount;
  final int wrongCount;
  final int blankCount;
  final double scorePct;
  final int durationMs;
  final DateTime? finishedAt;
  final List<SubjectScore> subjectScores;
  final List<ResultItem> items;

  const AttemptResult({
    required this.attemptId,
    this.quizId,
    required this.format,
    required this.correctCount,
    required this.wrongCount,
    required this.blankCount,
    required this.scorePct,
    required this.durationMs,
    this.finishedAt,
    this.subjectScores = const [],
    this.items = const [],
  });

  factory AttemptResult.fromJson(Map<String, dynamic> json) {
    final items = jList(json['items'], ResultItem.fromJson)
      ..sort((a, b) => a.position.compareTo(b.position));
    return AttemptResult(
      attemptId: jStr(json['attemptId']) ?? '',
      quizId: jStr(json['quizId']),
      format: jStr(json['format']) ?? '',
      correctCount: jInt(json['correctCount']),
      wrongCount: jInt(json['wrongCount']),
      blankCount: jInt(json['blankCount']),
      scorePct: jDouble(json['scorePct']),
      durationMs: jInt(json['durationMs']),
      finishedAt: jDate(json['finishedAt']),
      subjectScores: jList(json['subjectScores'], SubjectScore.fromJson),
      items: items,
    );
  }

  int get total => correctCount + wrongCount + blankCount;
}

/// `MistakeResponse`.
class ExamMistake {
  final String questionId;
  final String? subjectId;
  final String? topicId;
  final String text;
  final String? imageUrl;
  final List<ExamOption> options;

  /// NOT_FIXED | FIXED
  final String status;
  final int mistakeCount;
  final DateTime? lastMistakeAt;
  final DateTime? fixedAt;
  final DateTime? nextReviewAt;

  const ExamMistake({
    required this.questionId,
    this.subjectId,
    this.topicId,
    required this.text,
    this.imageUrl,
    required this.options,
    required this.status,
    required this.mistakeCount,
    this.lastMistakeAt,
    this.fixedAt,
    this.nextReviewAt,
  });

  factory ExamMistake.fromJson(Map<String, dynamic> json) => ExamMistake(
        questionId: jStr(json['questionId']) ?? '',
        subjectId: jStr(json['subjectId']),
        topicId: jStr(json['topicId']),
        text: jStr(json['text']) ?? '',
        imageUrl: jStr(json['imageUrl']),
        options: jList(json['options'], ExamOption.fromJson),
        status: jStr(json['status']) ?? 'NOT_FIXED',
        mistakeCount: jInt(json['mistakeCount'], 1),
        lastMistakeAt: jDate(json['lastMistakeAt']),
        fixedAt: jDate(json['fixedAt']),
        nextReviewAt: jDate(json['nextReviewAt']),
      );

  bool get isFixed => status == 'FIXED';
}

class MistakeSubjectCount {
  final String subjectId;
  final int notFixed;
  final int fixed;

  const MistakeSubjectCount({
    required this.subjectId,
    required this.notFixed,
    required this.fixed,
  });

  factory MistakeSubjectCount.fromJson(Map<String, dynamic> json) =>
      MistakeSubjectCount(
        subjectId: jStr(json['subjectId']) ?? '',
        notFixed: jInt(json['notFixed']),
        fixed: jInt(json['fixed']),
      );
}

/// `MistakeSummaryResponse`.
class MistakeSummary {
  final int notFixed;
  final int fixed;
  final int dueNow;
  final int? visibleLimit;
  final List<MistakeSubjectCount> subjects;
  final bool replayAvailable;
  final PaywallDecision? replayPaywall;

  const MistakeSummary({
    this.notFixed = 0,
    this.fixed = 0,
    this.dueNow = 0,
    this.visibleLimit,
    this.subjects = const [],
    this.replayAvailable = false,
    this.replayPaywall,
  });

  factory MistakeSummary.fromJson(Map<String, dynamic> json) => MistakeSummary(
        notFixed: jInt(json['notFixed']),
        fixed: jInt(json['fixed']),
        dueNow: jInt(json['dueNow']),
        visibleLimit: jIntOrNull(json['visibleLimit']),
        subjects: jList(json['subjects'], MistakeSubjectCount.fromJson),
        replayAvailable: jBool(json['replayAvailable']),
        replayPaywall: PaywallDecision.tryParse(json['replayPaywall']),
      );
}
