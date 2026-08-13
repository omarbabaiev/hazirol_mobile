import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/data/models/test_models.dart';

abstract class TestMockData {
  static const course = TestCourseModel(
    title: 'Magistratura hazırlığı',
    level: 'İnformatika · Məntiq',
    accentColor: AppColors.sky,
    topics: [
      TestTopicModel(
        id: 'algorithms',
        title: 'Alqoritmlər',
        category: TestCategory.informatics,
        status: TestTopicStatus.completed,
        bestScore: 88,
        quizzes: [
          TestQuizModel(
            id: 'algorithms_q1',
            title: 'Alqoritm 1',
            questionCount: 10,
          ),
          TestQuizModel(
            id: 'algorithms_q2',
            title: 'Alqoritm 2',
            questionCount: 10,
          ),
          TestQuizModel(
            id: 'algorithms_q3',
            title: 'Alqoritm 3',
            questionCount: 10,
          ),
        ],
      ),
      TestTopicModel(
        id: 'programming_basics',
        title: 'Proqramlaşdırma əsasları',
        category: TestCategory.informatics,
        status: TestTopicStatus.inProgress,
        progressPercent: 57,
        bestScore: 57,
        quizzes: [
          TestQuizModel(
            id: 'programming_basics_q1',
            title: 'Əsaslar 1',
            questionCount: 10,
          ),
          TestQuizModel(
            id: 'programming_basics_q2',
            title: 'Əsaslar 2',
            questionCount: 10,
          ),
          TestQuizModel(
            id: 'programming_basics_q3',
            title: 'Əsaslar 3',
            questionCount: 10,
          ),
        ],
      ),
      TestTopicModel(
        id: 'data_structures',
        title: 'Verilənlər strukturları',
        category: TestCategory.informatics,
        status: TestTopicStatus.inProgress,
        progressPercent: 48,
        bestScore: 48,
        quizzes: [
          TestQuizModel(
            id: 'data_structures_q1',
            title: 'Struktur 1',
            questionCount: 10,
          ),
          TestQuizModel(
            id: 'data_structures_q2',
            title: 'Struktur 2',
            questionCount: 10,
          ),
        ],
      ),
      TestTopicModel(
        id: 'operating_systems',
        title: 'Əməliyyat sistemləri',
        category: TestCategory.informatics,
        status: TestTopicStatus.open,
        quizzes: [
          TestQuizModel(
            id: 'operating_systems_q1',
            title: 'OS 1',
            questionCount: 9,
          ),
          TestQuizModel(
            id: 'operating_systems_q2',
            title: 'OS 2',
            questionCount: 9,
          ),
        ],
      ),
      TestTopicModel(
        id: 'networks',
        title: 'Şəbəkə texnologiyaları',
        category: TestCategory.informatics,
        status: TestTopicStatus.inProgress,
        progressPercent: 63,
        bestScore: 63,
        quizzes: [
          TestQuizModel(
            id: 'networks_q1',
            title: 'Şəbəkə 1',
            questionCount: 11,
          ),
          TestQuizModel(
            id: 'networks_q2',
            title: 'Şəbəkə 2',
            questionCount: 11,
          ),
        ],
      ),
      TestTopicModel(
        id: 'logical_expressions',
        title: 'Məntiqi ifadələr',
        category: TestCategory.logic,
        status: TestTopicStatus.completed,
        bestScore: 82,
        quizzes: [
          TestQuizModel(
            id: 'logical_expressions_q1',
            title: 'İfadə 1',
            questionCount: 8,
          ),
          TestQuizModel(
            id: 'logical_expressions_q2',
            title: 'İfadə 2',
            questionCount: 8,
          ),
          TestQuizModel(
            id: 'logical_expressions_q3',
            title: 'İfadə 3',
            questionCount: 8,
          ),
        ],
      ),
      TestTopicModel(
        id: 'premise_conclusion',
        title: 'Töhfə və nəticə',
        category: TestCategory.logic,
        status: TestTopicStatus.inProgress,
        progressPercent: 65,
        bestScore: 65,
        quizzes: [
          TestQuizModel(
            id: 'premise_conclusion_q1',
            title: 'Nəticə 1',
            questionCount: 10,
          ),
          TestQuizModel(
            id: 'premise_conclusion_q2',
            title: 'Nəticə 2',
            questionCount: 10,
          ),
        ],
      ),
      TestTopicModel(
        id: 'syllogism',
        title: 'Sillogizm',
        category: TestCategory.logic,
        status: TestTopicStatus.inProgress,
        progressPercent: 42,
        bestScore: 42,
        quizzes: [
          TestQuizModel(
            id: 'syllogism_q1',
            title: 'Sillogizm 1',
            questionCount: 8,
          ),
          TestQuizModel(
            id: 'syllogism_q2',
            title: 'Sillogizm 2',
            questionCount: 8,
          ),
        ],
      ),
      TestTopicModel(
        id: 'analogical_logic',
        title: 'Analoji məntiqi',
        category: TestCategory.logic,
        status: TestTopicStatus.inProgress,
        progressPercent: 31,
        bestScore: 31,
        quizzes: [
          TestQuizModel(
            id: 'analogical_logic_q1',
            title: 'Analogiya 1',
            questionCount: 7,
          ),
          TestQuizModel(
            id: 'analogical_logic_q2',
            title: 'Analogiya 2',
            questionCount: 7,
          ),
          TestQuizModel(
            id: 'analogical_logic_q3',
            title: 'Analogiya 3',
            questionCount: 7,
          ),
          TestQuizModel(
            id: 'analogical_logic_q4',
            title: 'Analogiya 4',
            questionCount: 7,
          ),
        ],
      ),
      TestTopicModel(
        id: 'graph_logic',
        title: 'Qrafik məntiqi',
        category: TestCategory.logic,
        status: TestTopicStatus.inProgress,
        progressPercent: 67,
        bestScore: 67,
        quizzes: [
          TestQuizModel(
            id: 'graph_logic_q1',
            title: 'Qrafik 1',
            questionCount: 6,
          ),
          TestQuizModel(
            id: 'graph_logic_q2',
            title: 'Qrafik 2',
            questionCount: 6,
          ),
        ],
      ),
    ],
  );
}
