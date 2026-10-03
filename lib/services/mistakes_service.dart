import 'package:get/get.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/exam_models.dart';
import 'package:hazirol_mobile/data/repositories/exam_repository.dart';
import 'package:hazirol_mobile/services/auth_service.dart';

/// Mistake archive (`/exam/mistakes*`). The backend records mistakes when an
/// attempt is finished and marks them fixed when answered correctly later.
class MistakesService extends GetxService {
  MistakesService(this._auth, this._exam);

  static const statusNotFixed = 'NOT_FIXED';
  static const statusFixed = 'FIXED';

  final AuthService _auth;
  final ExamRepository _exam;

  final mistakes = <ExamMistake>[].obs;
  final summary = const MistakeSummary().obs;
  final isLoading = false.obs;

  bool get _canUseRemote => _auth.hasAccount;

  int get openCount => summary.value.notFixed;

  Future<void> syncRemote() async {
    if (!_canUseRemote) return;
    await Future.wait([
      _guard(() async => summary.value = await _exam.getMistakeSummary()),
      _guard(() async => mistakes.assignAll(await _exam.getMistakes())),
    ]);
  }

  Future<List<ExamMistake>> loadMistakes({
    String? subjectId,
    String? status,
    int page = 0,
    int size = 50,
  }) async {
    if (!_canUseRemote) return const [];
    isLoading.value = true;
    try {
      final list = await _exam.getMistakes(
        subjectId: subjectId,
        status: status,
        page: page,
        size: size,
      );
      if (subjectId == null && status == null && page == 0) {
        mistakes.assignAll(list);
      }
      return list;
    } finally {
      isLoading.value = false;
    }
  }

  Future<MistakeSummary> loadSummary() async {
    if (!_canUseRemote) return summary.value;
    summary.value = await _exam.getMistakeSummary();
    return summary.value;
  }

  /// Not-fixed counts keyed by subject id, plus `all`.
  Map<String, int> countBySubject() {
    final s = summary.value;
    final map = <String, int>{'all': s.notFixed};
    for (final item in s.subjects) {
      map[item.subjectId] = item.notFixed;
    }
    return map;
  }

  Future<void> clear() async {
    mistakes.clear();
    summary.value = const MistakeSummary();
  }

  Future<void> _guard(Future<void> Function() body) async {
    try {
      await body();
    } on ApiException {
      // Keep last known state.
    } catch (_) {}
  }
}
