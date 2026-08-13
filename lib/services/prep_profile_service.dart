import 'package:get/get.dart';
import 'package:hazirol_mobile/core/constants/storage_keys.dart';
import 'package:hazirol_mobile/data/models/prep_profile_models.dart';
import 'package:hazirol_mobile/services/storage_service.dart';

class PrepProfileService extends GetxService {
  PrepProfileService(this._storage);

  final StorageService _storage;
  final profile = const PrepProfile().obs;

  @override
  void onInit() {
    super.onInit();
    profile.value = _load();
  }

  PrepProfile _load() {
    final map = _storage.read<Map<String, dynamic>>(StorageKeys.prepProfile);
    if (map != null) {
      return PrepProfile.fromJson(Map<String, dynamic>.from(map));
    }

    // Legacy keys (exam date / daily goal may already exist).
    final examDate = _storage.read<String>(StorageKeys.examDate);
    final dailyGoal = _storage.read<int>(StorageKeys.dailyQuestionGoal);
    final setupDone =
        _storage.read<bool>(StorageKeys.prepGoalsSetupCompleted) ?? false;

    return PrepProfile(
      examDateIso: examDate,
      dailyQuestionGoal: dailyGoal ?? 20,
      dailyMinutes: _minutesForQuestions(dailyGoal ?? 20),
      setupCompleted: setupDone,
    );
  }

  Future<void> save(PrepProfile next) async {
    profile.value = next;
    await _storage.write(StorageKeys.prepProfile, next.toJson());
    await _storage.write(StorageKeys.prepGoalsSetupCompleted, next.setupCompleted);

    if (next.examDateIso != null) {
      await _storage.write(StorageKeys.examDate, next.examDateIso);
    } else {
      await _storage.remove(StorageKeys.examDate);
    }
    await _storage.write(StorageKeys.dailyQuestionGoal, next.dailyQuestionGoal);
  }

  Future<void> completeSetup({
    required ExamType examType,
    required List<String> subjectIds,
    required PrepLevel level,
    required DateTime? examDate,
    required int dailyMinutes,
    required int dailyQuestionGoal,
    required int daysPerWeek,
    int? targetScore,
    int? estimatedScore,
    List<String> strongTopicIds = const [],
    List<String> weakTopicIds = const [],
    bool? attendedCourse,
    int? lastPracticeScore,
    bool diagnosticCompleted = false,
  }) async {
    final iso = examDate == null
        ? null
        : '${examDate.year.toString().padLeft(4, '0')}-'
            '${examDate.month.toString().padLeft(2, '0')}-'
            '${examDate.day.toString().padLeft(2, '0')}';

    await save(
      PrepProfile(
        examType: examType,
        subjectIds: subjectIds,
        level: level,
        examDateIso: iso,
        dailyMinutes: dailyMinutes,
        dailyQuestionGoal: dailyQuestionGoal,
        daysPerWeek: daysPerWeek,
        targetScore: targetScore,
        estimatedScore: estimatedScore,
        strongTopicIds: strongTopicIds,
        weakTopicIds: weakTopicIds,
        attendedCourse: attendedCourse,
        lastPracticeScore: lastPracticeScore,
        diagnosticCompleted: diagnosticCompleted,
        setupCompleted: true,
      ),
    );
  }

  Future<void> markDiagnosticCompleted({int? score}) async {
    await save(
      profile.value.copyWith(
        diagnosticCompleted: true,
        estimatedScore: score ?? profile.value.estimatedScore,
        lastPracticeScore: score ?? profile.value.lastPracticeScore,
      ),
    );
  }

  static int _minutesForQuestions(int questions) {
    for (final option in PrepCatalog.commitments) {
      if (option.questions == questions) return option.minutes;
    }
    if (questions <= 10) return 15;
    if (questions <= 20) return 30;
    if (questions <= 30) return 45;
    return 60;
  }
}
