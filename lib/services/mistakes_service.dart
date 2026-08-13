import 'package:get/get.dart';
import 'package:hazirol_mobile/core/constants/storage_keys.dart';
import 'package:hazirol_mobile/data/mock/question_mock_data.dart';
import 'package:hazirol_mobile/data/mock/test_mock_data.dart';
import 'package:hazirol_mobile/data/models/mistake_models.dart';
import 'package:hazirol_mobile/data/models/test_models.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';
import 'package:hazirol_mobile/services/storage_service.dart';

class MistakesService extends GetxService {
  static const _maxItems = 50;
  static const _demoSeededKey = 'mistakes_demo_seeded_v1';

  final StorageService _storage;
  final mistakes = <MistakeItem>[].obs;

  MistakesService(this._storage);

  @override
  void onInit() {
    super.onInit();
    _load();
    _seedDemoIfNeeded();
  }

  void _load() {
    final raw = _storage.read<List<dynamic>>(StorageKeys.mistakesBank);
    if (raw == null) return;
    mistakes.assignAll(
      raw
          .whereType<Map>()
          .map((e) => MistakeItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  Future<void> _persist() async {
    await _storage.write(
      StorageKeys.mistakesBank,
      mistakes.map((e) => e.toJson()).toList(),
    );
  }

  void _seedDemoIfNeeded() {
    final seeded = _storage.read<bool>(_demoSeededKey) ?? false;
    if (seeded || mistakes.isNotEmpty) return;

    final now = DateTime.now();
    mistakes.assignAll([
      MistakeItem(
        questionId: 'demo_analogies_4',
        topicId: 'analogical_logic',
        topicTitle: 'Analogiyalar',
        questionText: 'Hansı cüt analoji əlaqəni düzgün ifadə edir?',
        selectedOptionId: 'b',
        correctOptionId: 'a',
        createdAtIso: now.subtract(const Duration(days: 2)).toIso8601String(),
        subject: 'logic',
        questionNumber: 4,
      ),
      MistakeItem(
        questionId: 'demo_sequences_12',
        topicId: 'logical_expressions',
        topicTitle: 'Ardıcıllıqlar',
        questionText: 'Ardıcıllığın növbəti həddi hansıdır?',
        selectedOptionId: 'c',
        correctOptionId: 'd',
        createdAtIso: now.subtract(const Duration(days: 3)).toIso8601String(),
        subject: 'logic',
        questionNumber: 12,
        isCorrected: true,
      ),
      MistakeItem(
        questionId: 'demo_tables_7',
        topicId: 'data_structures',
        topicTitle: 'Cədvəllər',
        questionText: 'Cədvəldəki boş xananı tapın.',
        selectedOptionId: 'a',
        correctOptionId: 'c',
        createdAtIso: now.subtract(const Duration(days: 5)).toIso8601String(),
        subject: 'informatics',
        questionNumber: 7,
      ),
      MistakeItem(
        questionId: 'demo_problem_15',
        topicId: 'algorithms',
        topicTitle: 'Məsələ həlli',
        questionText: 'Məsələnin optimal həlli hansıdır?',
        selectedOptionId: 'b',
        correctOptionId: 'a',
        createdAtIso: now.subtract(const Duration(days: 7)).toIso8601String(),
        subject: 'informatics',
        questionNumber: 15,
        isCorrected: true,
      ),
      MistakeItem(
        questionId: 'demo_syllogism_3',
        topicId: 'syllogism',
        topicTitle: 'Sillogizm',
        questionText: 'Nəticə hansı seçimdə doğrudur?',
        selectedOptionId: 'd',
        correctOptionId: 'b',
        createdAtIso: now.subtract(const Duration(days: 1)).toIso8601String(),
        subject: 'logic',
        questionNumber: 3,
      ),
      MistakeItem(
        questionId: 'demo_eng_tenses_9',
        topicId: 'english_tenses',
        topicTitle: 'Feil zamanları',
        questionText: 'Choose the correct tense for the sentence.',
        selectedOptionId: 'a',
        correctOptionId: 'c',
        createdAtIso: now.subtract(const Duration(days: 4)).toIso8601String(),
        subject: 'english',
        questionNumber: 9,
      ),
      MistakeItem(
        questionId: 'demo_eng_vocab_2',
        topicId: 'english_vocab',
        topicTitle: 'Lüğət',
        questionText: 'Which word best completes the sentence?',
        selectedOptionId: 'b',
        correctOptionId: 'd',
        createdAtIso: now.subtract(const Duration(hours: 20)).toIso8601String(),
        subject: 'english',
        questionNumber: 2,
      ),
      MistakeItem(
        questionId: 'demo_networks_6',
        topicId: 'networks',
        topicTitle: 'Şəbəkə texnologiyaları',
        questionText: 'OSI modelində hansı qat məsuliyyət daşıyır?',
        selectedOptionId: 'c',
        correctOptionId: 'a',
        createdAtIso: now.subtract(const Duration(days: 6)).toIso8601String(),
        subject: 'informatics',
        questionNumber: 6,
      ),
    ]);
    _storage.write(_demoSeededKey, true);
    _persist();
  }

  static String subjectForTopic(String topicId) {
    final topic = TestMockData.course.topics.where((t) => t.id == topicId);
    if (topic.isEmpty) {
      if (topicId.contains('english') || topicId.contains('eng')) {
        return 'english';
      }
      return 'logic';
    }
    return switch (topic.first.category) {
      TestCategory.informatics => 'informatics',
      TestCategory.logic => 'logic',
    };
  }

  Future<void> recordFromSession({
    required String topicId,
    required String topicTitle,
    required List<QuestionModel> questions,
    required Map<String, String> answers,
  }) async {
    final now = DateTime.now().toIso8601String();
    final next = List<MistakeItem>.from(mistakes);
    final subject = subjectForTopic(topicId);

    for (var i = 0; i < questions.length; i++) {
      final question = questions[i];
      final selected = answers[question.id];
      if (selected == null) continue;

      final existingIndex =
          next.indexWhere((m) => m.questionId == question.id);

      if (selected == question.correctOptionId) {
        if (existingIndex >= 0) {
          next[existingIndex] = next[existingIndex].copyWith(isCorrected: true);
        }
        continue;
      }

      final item = MistakeItem(
        questionId: question.id,
        topicId: topicId,
        topicTitle: topicTitle,
        questionText: question.text,
        selectedOptionId: selected,
        correctOptionId: question.correctOptionId,
        createdAtIso: now,
        subject: subject,
        questionNumber: i + 1,
      );

      if (existingIndex >= 0) {
        next[existingIndex] = item;
      } else {
        next.insert(0, item);
      }
    }

    if (next.length > _maxItems) {
      mistakes.assignAll(next.take(_maxItems).toList());
    } else {
      mistakes.assignAll(next);
    }
    await _persist();
  }

  Future<void> remove(String questionId) async {
    mistakes.removeWhere((m) => m.questionId == questionId);
    await _persist();
  }

  Future<void> clear() async {
    mistakes.clear();
    await _storage.remove(StorageKeys.mistakesBank);
  }

  List<QuestionModel> questionsForReview({
    int limit = 20,
    String? subject,
    bool uncorrectedOnly = true,
  }) {
    var source = mistakes.toList();
    if (subject != null && subject != 'all') {
      source = source.where((m) => m.subject == subject).toList();
    }
    if (uncorrectedOnly) {
      final uncorrected = source.where((m) => !m.isCorrected).toList();
      if (uncorrected.isNotEmpty) source = uncorrected;
    }
    source = source.take(limit).toList();

    final all = <QuestionModel>[];
    for (final mistake in source) {
      final topicQs = QuestionMockData.forTopic(mistake.topicId);
      final match = topicQs.where((q) => q.id == mistake.questionId);
      if (match.isNotEmpty) {
        all.add(match.first);
      } else {
        all.add(
          QuestionModel(
            id: mistake.questionId,
            text: mistake.questionText,
            options: const [
              AnswerOption(id: 'a', text: 'A'),
              AnswerOption(id: 'b', text: 'B'),
              AnswerOption(id: 'c', text: 'C'),
              AnswerOption(id: 'd', text: 'D'),
            ],
            correctOptionId: mistake.correctOptionId,
          ),
        );
      }
    }
    return all;
  }

  Map<String, int> mistakesByTopic() {
    final map = <String, int>{};
    for (final item in mistakes) {
      map[item.topicTitle] = (map[item.topicTitle] ?? 0) + 1;
    }
    return map;
  }

  Map<String, int> countBySubject() {
    final map = <String, int>{'all': mistakes.length};
    for (final item in mistakes) {
      map[item.subject] = (map[item.subject] ?? 0) + 1;
    }
    return map;
  }
}
