import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/support_models.dart';
import 'package:hazirol_mobile/services/notifications_service.dart';

class NotificationsController extends GetxController {
  static const _pageSize = 20;

  final NotificationsService _service = Get.find<NotificationsService>();
  final scrollController = ScrollController();

  final items = <InboxNotification>[].obs;
  final isLoading = true.obs;
  final isLoadingMore = false.obs;
  final error = RxnString();

  int _page = 0;
  bool _hasMore = true;

  @override
  void onInit() {
    super.onInit();
    scrollController.addListener(_onScroll);
    refreshList();
  }

  @override
  void onClose() {
    scrollController.dispose();
    super.onClose();
  }

  void _onScroll() {
    if (!scrollController.hasClients) return;
    final position = scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 240) loadMore();
  }

  Future<void> refreshList() async {
    if (items.isEmpty) isLoading.value = true;
    error.value = null;
    try {
      final page = await _service.load(page: 0, size: _pageSize);
      _page = 0;
      _hasMore = page.length >= _pageSize;
      items.assignAll(page);
      await _service.markSeen(page.isEmpty ? null : page.first.sentAt);
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = 'error_generic'.tr;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMore() async {
    if (!_hasMore || isLoading.value || isLoadingMore.value) return;
    isLoadingMore.value = true;
    try {
      final next = await _service.load(page: _page + 1, size: _pageSize);
      _page++;
      _hasMore = next.length >= _pageSize;
      final known = items.map((e) => e.id).toSet();
      items.addAll(next.where((e) => !known.contains(e.id)));
    } catch (_) {
      // Retried on the next scroll.
    } finally {
      isLoadingMore.value = false;
    }
  }
}
