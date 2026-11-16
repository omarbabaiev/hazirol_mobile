import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/utils/relative_time.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/models/gamification_models.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

enum XpReasonCategory {
  all,
  quiz,
  mock,
  streak,
  mistake,
  other;

  static XpReasonCategory fromReason(String reason) {
    return switch (reason) {
      'TOPIC_QUIZ_COMPLETED' || 'TOPIC_QUIZ_PERFECT' => quiz,
      'SUBJECT_MOCK_COMPLETED' ||
      'SUBJECT_MOCK_HIGH_SCORE' ||
      'GENERAL_MOCK_COMPLETED' =>
        mock,
      'DAILY_STREAK' || 'STREAK_MILESTONE' => streak,
      'MISTAKE_CORRECTED' => mistake,
      _ => other,
    };
  }
}

class XpHistoryController extends GetxController {
  static const _pageSize = 30;

  final UserProgressService _progress = Get.find<UserProgressService>();
  final AuthService _auth = Get.find<AuthService>();
  final scrollController = ScrollController();

  final entries = <XpEntry>[].obs;
  final selectedCategory = XpReasonCategory.all.obs;
  final isLoading = true.obs;
  final isLoadingMore = false.obs;
  final hasMore = true.obs;
  final loadError = false.obs;

  int _page = 0;

  bool get hasAccount => _auth.hasAccount;

  int get totalXp => _progress.profile.value?.totalXp ?? _progress.energyPoints;

  String get rankLabel => _progress.rankLabel;

  static const filterCategories = [
    XpReasonCategory.all,
    XpReasonCategory.quiz,
    XpReasonCategory.mock,
    XpReasonCategory.streak,
    XpReasonCategory.mistake,
    XpReasonCategory.other,
  ];

  List<XpEntry> get visibleEntries {
    final category = selectedCategory.value;
    if (category == XpReasonCategory.all) return entries.toList();
    return entries
        .where((e) => XpReasonCategory.fromReason(e.reason) == category)
        .toList();
  }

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

  void setCategory(XpReasonCategory category) {
    if (selectedCategory.value == category) return;
    selectedCategory.value = category;
  }

  Future<void> refreshAll() async {
    if (!hasAccount) {
      isLoading.value = false;
      return;
    }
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

  String categoryLabel(XpReasonCategory category) {
    return switch (category) {
      XpReasonCategory.all => 'xp_filter_all'.tr,
      XpReasonCategory.quiz => 'xp_filter_quiz'.tr,
      XpReasonCategory.mock => 'xp_filter_mock'.tr,
      XpReasonCategory.streak => 'xp_filter_streak'.tr,
      XpReasonCategory.mistake => 'xp_filter_mistake'.tr,
      XpReasonCategory.other => 'xp_filter_other'.tr,
    };
  }

  IconData categoryIcon(XpReasonCategory category) {
    return switch (category) {
      XpReasonCategory.all => AppIcons.flash,
      XpReasonCategory.quiz => AppIcons.quiz,
      XpReasonCategory.mock => AppIcons.clipboard,
      XpReasonCategory.streak => AppIcons.streak,
      XpReasonCategory.mistake => AppIcons.danger,
      XpReasonCategory.other => AppIcons.flash,
    };
  }

  Color categoryColor(XpReasonCategory category) {
    return switch (category) {
      XpReasonCategory.all => AppColors.primary,
      XpReasonCategory.quiz => AppColors.primary,
      XpReasonCategory.mock => AppColors.secondaryDark,
      XpReasonCategory.streak => AppColors.secondary,
      XpReasonCategory.mistake => AppColors.error,
      XpReasonCategory.other => AppColors.primaryDark,
    };
  }

  String formatDate(DateTime date) => RelativeTime.format(date);
}
