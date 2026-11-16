import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/app/routes/auth_navigation.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/models/content_models.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';
import 'package:hazirol_mobile/modules/saved/saved_models.dart';
import 'package:hazirol_mobile/modules/store/paywall_sheet.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/catalog_service.dart';
import 'package:hazirol_mobile/services/saved_service.dart';

class SavedController extends GetxController {
  final AuthService _auth = Get.find<AuthService>();
  final SavedService _saved = Get.find<SavedService>();

  final selectedCategoryIndex = 0.obs;
  final searchQuery = ''.obs;
  final isSearchOpen = false.obs;
  final isLoading = false.obs;
  final items = <String, List<ContentSavedItem>>{}.obs;

  static const pageSwitchDuration = Duration(milliseconds: 300);

  late final PageController pageController;

  bool get _canUseRemote => _auth.hasAccount;

  bool get requiresLogin => !_canUseRemote;

  void openLogin() => AuthNavigation.toLogin();

  @override
  void onInit() {
    super.onInit();
    pageController = PageController(initialPage: selectedCategoryIndex.value);
    loadSaved();
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }

  Future<void> loadSaved() async {
    if (!_canUseRemote) {
      items.clear();
      return;
    }

    isLoading.value = true;
    try {
      if (Get.isRegistered<CatalogService>()) {
        await Get.find<CatalogService>()
            .loadSubjects()
            .catchError((_) => const <Never>[]);
      }
      await Future.wait(SavedCategory.values.map(_loadCategory));
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _loadCategory(SavedCategory category) async {
    try {
      items[category.apiType] = await _saved.load(category.apiType);
    } on ApiException catch (e) {
      items[category.apiType] = const [];
      SnackbarHelper.showError(e.message);
    } catch (_) {
      items[category.apiType] = const [];
    }
  }

  SavedCategory get selectedCategory =>
      SavedCategory.values[selectedCategoryIndex.value];

  List<String> get tabLabels =>
      SavedCategory.values.map((c) => c.labelKey.tr).toList();

  int countFor(SavedCategory category) =>
      (items[category.apiType] ?? const []).length;

  int get totalCount =>
      SavedCategory.values.fold(0, (sum, c) => sum + countFor(c));

  bool get hasSearchQuery => searchQuery.value.trim().isNotEmpty;

  List<ContentSavedItem> itemsFor(SavedCategory category) {
    final query = searchQuery.value.trim().toLowerCase();
    final list = items[category.apiType] ?? const [];
    if (query.isEmpty) return list;
    return list.where((item) {
      return item.title.toLowerCase().contains(query) ||
          subtitleFor(item).toLowerCase().contains(query);
    }).toList();
  }

  CatalogService? get _catalog =>
      Get.isRegistered<CatalogService>() ? Get.find<CatalogService>() : null;

  String? subjectNameFor(ContentSavedItem item) =>
      _catalog?.subjectById(item.subjectId)?.name;

  String? topicNameFor(ContentSavedItem item) =>
      _catalog?.topicById(item.topicId)?.name;

  String? dateLabelFor(ContentSavedItem item) =>
      item.savedAt != null ? _formatDate(item.savedAt!) : null;

  String subtitleFor(ContentSavedItem item) {
    final parts = <String>[
      if (subjectNameFor(item) case final s?) s,
      if (topicNameFor(item) case final t?) t,
      if (dateLabelFor(item) case final d?) d,
    ];
    return parts.join(' · ');
  }

  void onPageChanged(int index) {
    selectedCategoryIndex.value = index;
  }

  void setCategoryIndex(int index) {
    if (selectedCategoryIndex.value == index &&
        pageController.hasClients &&
        pageController.page?.round() == index) {
      return;
    }

    selectedCategoryIndex.value = index;
    if (!pageController.hasClients) return;

    pageController.animateToPage(
      index,
      duration: pageSwitchDuration,
      curve: Curves.easeOutCubic,
    );
  }

  void setCategory(SavedCategory category) {
    setCategoryIndex(SavedCategory.values.indexOf(category));
  }

  void toggleSearch() {
    isSearchOpen.value = !isSearchOpen.value;
    if (!isSearchOpen.value) {
      searchQuery.value = '';
    }
  }

  void onSearchChanged(String value) {
    searchQuery.value = value;
  }

  /// Starts saved quizzes / mocks. Questions are shown by the view.
  Future<void> startQuiz(ContentSavedItem item) async {
    final paywall = item.paywall;
    if (paywall != null && !paywall.allowed) {
      await showPaywallSheet(
        reason: PaywallReasonApi.fromApi(paywall.reason),
        topicId: item.topicId,
        decision: paywall,
      );
      return;
    }

    final isMock = item.type == SavedTypes.mock;
    await Get.toNamed(
      AppRoutes.testSession,
      arguments: TestSessionArgs(
        topicId: item.topicId ?? item.targetId,
        topicTitle: item.title,
        mode: isMock ? SessionMode.mockExam : SessionMode.practice,
        quizId: item.targetId,
        subjectId: item.subjectId,
      ),
    );
    // Bookmarks may change during the session.
    await loadSaved();
  }

  Future<void> unsave(ContentSavedItem item) async {
    if (!_canUseRemote) {
      SnackbarHelper.showError('error_generic'.tr);
      return;
    }

    try {
      await _saved.unsave(item.type, item.targetId);
      final list = items[item.type];
      if (list != null) {
        items[item.type] =
            list.where((e) => e.targetId != item.targetId).toList();
      }
      SnackbarHelper.showSuccess(
        'saved_removed'.tr,
        title: 'saved_title'.tr,
      );
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    }
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    return '$d.$m.${local.year}';
  }
}
