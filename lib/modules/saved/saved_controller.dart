import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/modules/saved/saved_models.dart';

class SavedController extends GetxController {
  final selectedCategoryIndex = 0.obs;
  final searchQuery = ''.obs;
  final isSearchOpen = false.obs;
  final items = <SavedItem>[].obs;

  static const pageSwitchDuration = Duration(milliseconds: 300);

  late final PageController pageController;

  @override
  void onInit() {
    super.onInit();
    pageController = PageController(initialPage: selectedCategoryIndex.value);
    items.assignAll(SavedMockData.items);
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }

  SavedCategory get selectedCategory =>
      SavedCategory.values[selectedCategoryIndex.value];

  List<String> get tabLabels =>
      SavedCategory.values.map((c) => c.labelKey.tr).toList();

  List<SavedItem> itemsFor(SavedCategory category) {
    final query = searchQuery.value.trim().toLowerCase();
    return items.where((item) {
      if (item.category != category) return false;
      if (query.isEmpty) return true;
      return item.title.toLowerCase().contains(query) ||
          item.subtitle.toLowerCase().contains(query);
    }).toList();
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

  void onItemTap(SavedItem item) {
    SnackbarHelper.showInfo('coming_soon'.tr, 'feature_coming_soon'.tr);
  }

  void unsave(SavedItem item) {
    items.removeWhere((e) => e.id == item.id);
    SnackbarHelper.showSuccess(
      'saved_removed'.tr,
      title: 'saved_title'.tr,
    );
  }
}
