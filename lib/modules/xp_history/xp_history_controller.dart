import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/models/gamification_models.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

class XpHistoryController extends GetxController {
  static const _pageSize = 30;

  final UserProgressService _progress = Get.find<UserProgressService>();
  final AuthService _auth = Get.find<AuthService>();
  final scrollController = ScrollController();

  final entries = <XpEntry>[].obs;
  final isLoading = false.obs;
  final isLoadingMore = false.obs;
  final hasMore = true.obs;
  final loadError = false.obs;

  int _page = 0;

  bool get hasAccount => _auth.hasAccount;

  int get totalXp => _progress.profile.value?.totalXp ?? _progress.energyPoints;

  String get rankLabel => _progress.rankLabel;

  @override
  void onInit() {
    super.onInit();
    scrollController.addListener(_onScroll);
    refreshAll();
  }

  @override
  void onClose() {
    scrollController.dispose();
    super.onClose();
  }

  Future<void> refreshAll() async {
    if (!hasAccount) return;
    isLoading.value = true;
    loadError.value = false;
    try {
      final results = await Future.wait([
        _progress.loadXpHistory(page: 0, size: _pageSize),
        _progress.syncRemote().then((_) => const <XpEntry>[]),
      ]);
      final first = results.first;
      _page = 0;
      entries.assignAll(first);
      hasMore.value = first.length >= _pageSize;
    } on ApiException catch (e) {
      loadError.value = entries.isEmpty;
      if (entries.isNotEmpty) SnackbarHelper.showError(e.message);
    } catch (_) {
      loadError.value = entries.isEmpty;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMore() async {
    if (!hasAccount || isLoading.value || isLoadingMore.value) return;
    if (!hasMore.value) return;
    isLoadingMore.value = true;
    try {
      final next = await _progress.loadXpHistory(
        page: _page + 1,
        size: _pageSize,
      );
      _page++;
      entries.addAll(next);
      hasMore.value = next.length >= _pageSize;
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isLoadingMore.value = false;
    }
  }

  void _onScroll() {
    if (!scrollController.hasClients) return;
    final position = scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 240) loadMore();
  }

  String reasonLabel(String reason) {
    final key = 'xp_reason_$reason';
    final tr = key.tr;
    return tr == key ? 'xp_reason_other'.tr : tr;
  }

  String formatDate(DateTime date) {
    final local = date.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$d.$m.${local.year}, $h:$min';
  }
}
