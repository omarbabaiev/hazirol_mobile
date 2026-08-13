import 'package:hazirol_mobile/data/mock/test_mock_data.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';

abstract class QuestionMockData {
  static const _fallbackQuestionCount = 5;

  static List<QuestionModel> forTopic(String topicId) {
    final count = _countForTopic(topicId);
    final base = _questionsByTopic[topicId] ?? const <QuestionModel>[];

    if (base.isEmpty) {
      return _defaultQuestions(topicId, count);
    }

    if (base.length >= count) {
      return base.take(count).toList();
    }

    return [
      ...base,
      ..._defaultQuestions(topicId, count - base.length, startAt: base.length),
    ];
  }

  /// Mixed pool from all quizzes for mock exams.
  static List<QuestionModel> pooled({required int limit}) {
    final all = <QuestionModel>[];
    for (final quiz in TestMockData.course.allQuizzes) {
      all.addAll(forTopic(quiz.id));
    }
    all.shuffle();
    if (all.length <= limit) return all;
    return all.take(limit).toList();
  }

  static List<QuestionModel> pooledWeak({
    required List<String> topicIds,
    required int limit,
  }) {
    final all = <QuestionModel>[];
    for (final id in topicIds) {
      final topic = TestMockData.course.topicById(id);
      if (topic != null) {
        for (final quiz in topic.quizzes) {
          all.addAll(forTopic(quiz.id));
        }
      } else {
        all.addAll(forTopic(id));
      }
    }
    all.shuffle();
    if (all.isEmpty) return pooled(limit: limit);
    if (all.length <= limit) return all;
    return all.take(limit).toList();
  }

  static int _countForTopic(String topicId) {
    final quiz = TestMockData.course.quizById(topicId);
    if (quiz != null) return quiz.questionCount;

    for (final topic in TestMockData.course.topics) {
      if (topic.id == topicId) return topic.questionCount;
    }
    return _fallbackQuestionCount;
  }

  static final Map<String, List<QuestionModel>> _questionsByTopic = {
    'algorithms': [
      _q(
        'algorithms_1',
        'Aşağıdakılardan hansı O(n log n) orta vaxt mürəkkəbliyinə malikdir?',
        [
          ('a', 'Bubble sort'),
          ('b', 'Quick sort'),
          ('c', 'Selection sort'),
          ('d', 'Insertion sort'),
        ],
        'b',
      ),
      _q(
        'algorithms_2',
        'DFS (Depth-First Search) hansı məlumat strukturundan istifadə edir?',
        [
          ('a', 'Queue'),
          ('b', 'Stack'),
          ('c', 'Heap'),
          ('d', 'Hash table'),
        ],
        'b',
      ),
      _q(
        'algorithms_3',
        'Binary search hansı şərtlə işləyir?',
        [
          ('a', 'Massiv təsadüfi olmalıdır'),
          ('b', 'Massiv sıralanmış olmalıdır'),
          ('c', 'Massiv tək ölçülü olmalıdır'),
          ('d', 'Massiv boş olmamalıdır'),
        ],
        'b',
      ),
      _q(
        'algorithms_4',
        'Dijkstra alqoritmi nə üçün istifadə olunur?',
        [
          ('a', 'Sıralama'),
          ('b', 'Qrafda ən qısa yol'),
          ('c', 'Sıxışdırma'),
          ('d', 'Axtarış ağacı'),
        ],
        'b',
      ),
      _q(
        'algorithms_5',
        'Merge sort-un əsas xüsusiyyəti nədir?',
        [
          ('a', 'Yalnız in-place işləyir'),
          ('b', 'Divide and conquer prinsipi'),
          ('c', 'Adaptiv deyil'),
          ('d', 'O(n²) vaxt mürəkkəbliyi'),
        ],
        'b',
      ),
    ],
    'programming_basics': [
      _q(
        'programming_basics_1',
        'Döngədə dəyişənə daxil olmaq üçün hansı açar söz istifadə olunur?',
        [
          ('a', 'static'),
          ('b', 'const'),
          ('c', 'final'),
          ('d', 'Heç biri'),
        ],
        'd',
      ),
      _q(
        'programming_basics_2',
        'Funksiyanın özünü çağırmasına nə deyilir?',
        [
          ('a', 'İterasiya'),
          ('b', 'Rekursiya'),
          ('c', 'Abstraksiya'),
          ('d', 'Polimorfizm'),
        ],
        'b',
      ),
      _q(
        'programming_basics_3',
        'Boolean tipi hansı dəyərləri saxlaya bilər?',
        [
          ('a', '0 və 1'),
          ('b', 'true və false'),
          ('c', 'yes və no'),
          ('d', 'on və off'),
        ],
        'b',
      ),
      _q(
        'programming_basics_4',
        'Massivin ilk elementinin indeksi adətən nədir?',
        [
          ('a', '1'),
          ('b', '0'),
          ('c', '-1'),
          ('d', 'null'),
        ],
        'b',
      ),
      _q(
        'programming_basics_5',
        'if-else strukturu nə üçün istifadə olunur?',
        [
          ('a', 'Döngü yaratmaq'),
          ('b', 'Şərtli qərar qəbul etmək'),
          ('c', 'Funksiya təyin etmək'),
          ('d', 'Dəyişən elan etmək'),
        ],
        'b',
      ),
    ],
    'logical_expressions': [
      _q(
        'logical_expressions_1',
        'p ∧ q ifadəsi nə vaxt doğrudur?',
        [
          ('a', 'Yalnız p doğru olduqda'),
          ('b', 'Hər ikisi doğru olduqda'),
          ('c', 'Ən azı biri doğru olduqda'),
          ('d', 'Heç vaxt'),
        ],
        'b',
      ),
      _q(
        'logical_expressions_2',
        'p ∨ q ifadəsi nə vaxt yanlışdır?',
        [
          ('a', 'Hər ikisi yanlış olduqda'),
          ('b', 'Yalnız p yanlış olduqda'),
          ('c', 'Hər ikisi doğru olduqda'),
          ('d', 'Heç vaxt'),
        ],
        'a',
      ),
      _q(
        'logical_expressions_3',
        '¬p ifadəsi nə deməkdir?',
        [
          ('a', 'p-nin cəmi'),
          ('b', 'p-nin inkarı'),
          ('c', 'p-nin təkrarı'),
          ('d', 'p-nin bərabəri'),
        ],
        'b',
      ),
      _q(
        'logical_expressions_4',
        'p → q (implikasiya) nə vaxt yanlışdır?',
        [
          ('a', 'p doğru, q yanlış'),
          ('b', 'p yanlış, q doğru'),
          ('c', 'Hər ikisi doğru'),
          ('d', 'Hər ikisi yanlış'),
        ],
        'a',
      ),
      _q(
        'logical_expressions_5',
        'De Morgan qaydasına görə ¬(p ∧ q) bərabərdir:',
        [
          ('a', '¬p ∧ ¬q'),
          ('b', '¬p ∨ ¬q'),
          ('c', 'p ∨ q'),
          ('d', 'p ∧ q'),
        ],
        'b',
      ),
    ],
  };

  static List<QuestionModel> _defaultQuestions(
    String topicId,
    int count, {
    int startAt = 0,
  }) {
    return List.generate(
      count,
      (index) {
        final number = startAt + index + 1;
        return _q(
          '${topicId}_$number',
          'Sual $number: Bu mövzuya aid nümunə sual. Düzgün cavabı seçin.',
          [
            ('a', 'Cavab A'),
            ('b', 'Cavab B'),
            ('c', 'Cavab C'),
            ('d', 'Cavab D'),
          ],
          index.isEven ? 'a' : 'b',
        );
      },
    );
  }

  static QuestionModel _q(
    String id,
    String text,
    List<(String, String)> options,
    String correctId, {
    String? explanation,
    QuestionDifficulty difficulty = QuestionDifficulty.medium,
  }) {
    return QuestionModel(
      id: id,
      text: text,
      options: options.map((o) => AnswerOption(id: o.$1, text: o.$2)).toList(),
      correctOptionId: correctId,
      explanation: explanation ??
          'Düzgün cavab ($correctId) bu mövzunun əsas qaydasına uyğundur. '
              'Digər variantlar ya natamamdır, ya da tipik səhv yanaşmanı əks etdirir.',
      difficulty: difficulty,
    );
  }
}
