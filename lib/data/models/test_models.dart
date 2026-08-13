import 'package:flutter/material.dart';

enum TestTopicStatus { open, inProgress, completed }

enum TestCategory { informatics, logic }

/// Playable quiz unit inside a mövzu (topic).
class TestQuizModel {
  final String id;
  final String title;
  final int questionCount;

  const TestQuizModel({
    required this.id,
    required this.title,
    required this.questionCount,
  });
}

/// Mövzu (topic group) that contains one or more quizzes.
class TestTopicModel {
  final String id;
  final String title;
  final TestCategory category;
  final List<TestQuizModel> quizzes;
  final TestTopicStatus status;
  final int? bestScore;
  final int? progressPercent;

  const TestTopicModel({
    required this.id,
    required this.title,
    required this.category,
    required this.quizzes,
    this.status = TestTopicStatus.open,
    this.bestScore,
    this.progressPercent,
  });

  int get questionCount =>
      quizzes.fold<int>(0, (sum, q) => sum + q.questionCount);

  int get quizCount => quizzes.length;

  bool get isCompleted => status == TestTopicStatus.completed;
  bool get isOpen => status == TestTopicStatus.open;

  TestQuizModel? quizById(String quizId) {
    for (final quiz in quizzes) {
      if (quiz.id == quizId) return quiz;
    }
    return null;
  }
}

class TestCourseModel {
  final String title;
  final String level;
  final Color accentColor;
  final List<TestTopicModel> topics;

  const TestCourseModel({
    required this.title,
    required this.level,
    required this.accentColor,
    required this.topics,
  });

  List<TestQuizModel> get allQuizzes => [
        for (final topic in topics) ...topic.quizzes,
      ];

  TestTopicModel? topicById(String id) {
    for (final topic in topics) {
      if (topic.id == id) return topic;
    }
    return null;
  }

  TestQuizModel? quizById(String quizId) {
    for (final topic in topics) {
      final quiz = topic.quizById(quizId);
      if (quiz != null) return quiz;
    }
    return null;
  }
}
