import 'package:get/get.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/mobile_models.dart';
import 'package:hazirol_mobile/data/models/progress_api_models.dart';
import 'package:hazirol_mobile/data/repositories/mobile_repository.dart';
import 'package:hazirol_mobile/data/repositories/progress_repository.dart';
import 'package:hazirol_mobile/services/auth_service.dart';

/// Home dashboard (`/mobile/home`), daily plan and score prediction.
class HomeService extends GetxService {
  HomeService(this._auth, this._mobile, this._progress);

  final AuthService _auth;
  final MobileRepository _mobile;
  final ProgressRepository _progress;

  final home = Rxn<MobileHome>();
  final dailyPlan = const DailyPlan().obs;
  final prediction = Rxn<ScorePrediction>();
  final examPrep = Rxn<ExamPrep>();
  final isLoading = false.obs;

  bool get _canUseRemote => _auth.hasAccount;

  Future<void> refreshHome() async {
    if (!_canUseRemote) return;
    isLoading.value = true;
    try {
      await Future.wait([
        _guard(() async => home.value = await _mobile.getHome()),
        _guard(() async => dailyPlan.value = await _progress.getDailyPlan()),
        _guard(() async => prediction.value = await _progress.getPrediction()),
        _guard(() async => examPrep.value = await _progress.getExamPrep()),
      ]);
    } finally {
      isLoading.value = false;
    }
  }

  void clear() {
    home.value = null;
    dailyPlan.value = const DailyPlan();
    prediction.value = null;
    examPrep.value = null;
  }

  Future<void> _guard(Future<void> Function() body) async {
    try {
      await body();
    } on ApiException {
      // Keep last known state.
    } catch (_) {}
  }
}
