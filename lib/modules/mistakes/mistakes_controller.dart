import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/models/catalog_models.dart';
import 'package:hazirol_mobile/data/models/exam_models.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';
import 'package:hazirol_mobile/modules/store/paywall_sheet.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/catalog_service.dart';
import 'package:hazirol_mobile/services/mistakes_service.dart';

class MistakesController extends GetxController {
  final MistakesService _mistakes = Get.find<MistakesService>();
  final AuthService _auth = Get.find<AuthService>();

  static const allKey = 'all';
  static const weakTopicsReviewId = 'weak_topics';
  static const pageSwitchDuration = Duration(milliseconds: 300);

  final selectedSubjectIndex = 0.obs;
  final status = MistakesService.statusNotFixed.obs;
  final subjects = <CatalogSubject>[].obs;
  final items = <ExamMistake>[].obs;
  final isLoading = false.obs;

  late final PageController pageController;

  bool get hasAccount => _auth.hasAccount;

  bool get showingFixed => status.value == MistakesService.statusFixed;

  MistakeSummary get summary => _mistakes.summary.value;

  /// Tab keys: `all` followed by API subject ids.
  List<String> get subjectKeys => [allKey, ...subjects.map((s) => s.id)];

  String get selectedSubject {
    final keys = subjectKeys;
    final index = selectedSubjectIndex.value.clamp(0, keys.length - 1);
    return keys[index];
  }

  String? get selectedSubjectId =>
      selectedSubject == allKey ? null : selectedSubject;

  List<String> get tabLabels => [
        'mistakes_subject_all'.tr,
        ...subjects.map((s) => s.name),
      ];

  @override
  void onInit() {
    super.onInit();
    pageController = PageController(initialPage: selectedSubjectIndex.value);
    load();
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }

  Future<void> load() async {
    if (!hasAccount) {
      items.clear();
      return;
    }
    isLoading.value = true;
    try {
      await Future.wait([
        _loadSubjects(),
        _mistakes.loadSummary().catchError((_) => _mistakes.summary.value),
        _loadItems(),
      ]);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _loadSubjects() async {
    if (!Get.isRegistered<CatalogService>()) return;
    try {
      subjects.assignAll(await Get.find<CatalogService>().loadSubjects());
    } catch (_) {}
  }

  Future<void> _loadItems() async {
    try {
      items.assignAll(
        await _mistakes.loadMistakes(status: status.value, size: 100),
      );
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {}
  }

  Future<void> setStatus(String value) async {
    if (status.value == value) return;
    status.value = value;
    items.clear();
    isLoading.value = true;
    try {
      await _loadItems();
    } finally {
      isLoading.value = false;
    }
  }

  int countFor(String subjectKey) {
    final s = summary;
    if (subjectKey == allKey) return showingFixed ? s.fixed : s.notFixed;
    for (final item in s.subjects) {
      if (item.subjectId == subjectKey) {
        return showingFixed ? item.fixed : item.notFixed;
      }
    }
    return 0;
  }

  List<ExamMistake> itemsFor(String subjectKey) {
    if (subjectKey == allKey) return items;
    return items.where((m) => m.subjectId == subjectKey).toList();
  }

  void onPageChanged(int index) {
    selectedSubjectIndex.value = index;
  }

  void setSubjectIndex(int index) {
    if (selectedSubjectIndex.value == index &&
        pageController.hasClients &&
        pageController.page?.round() == index) {
      return;
    }

    selectedSubjectIndex.value = index;
    if (!pageController.hasClients) return;

    pageController.animateToPage(
      index,
      duration: pageSwitchDuration,
      curve: Curves.easeOutCubic,
    );
  }

  void setSubject(String subjectKey) {
    final index = subjectKeys.indexOf(subjectKey);
    if (index >= 0) setSubjectIndex(index);
  }

  CatalogSubject? _subject(String? id) {
    for (final s in subjects) {
      if (s.id == id) return s;
    }
    return null;
  }

  String? subjectNameFor(ExamMistake item) {
    final name = _subject(item.subjectId)?.name;
    if (name != null && name.isNotEmpty) return name;
    return null;
  }

  String? topicNameFor(ExamMistake item) {
    if (!Get.isRegistered<CatalogService>()) return null;
    final topic = Get.find<CatalogService>().topicById(item.topicId)?.name;
    if (topic != null && topic.isNotEmpty) return topic;
    return null;
  }

  String titleFor(ExamMistake item) {
    final topic = topicNameFor(item);
    if (topic != null) return topic;
    final subject = subjectNameFor(item);
    if (subject != null) return subject;
    return item.text;
  }

  String subtitleFor(ExamMistake item) {
    final time = relativeTime(item);
    final count = 'mistakes_count_times'.trParams({
      'count': '${item.mistakeCount}',
    });
    return time.isEmpty ? count : '$count · $time';
  }

  String relativeTime(ExamMistake item) {
    final created = item.isFixed
        ? (item.fixedAt ?? item.lastMistakeAt)
        : item.lastMistakeAt;
    if (created == null) return '';

    final diff = DateTime.now().difference(created.toLocal());
    if (diff.inMinutes < 60) {
      return 'mistakes_time_minutes'.trParams({
        'count': '${diff.inMinutes.clamp(1, 59)}',
      });
    }
    if (diff.inHours < 24) {
      return 'mistakes_time_hours'.trParams({
        'count': '${diff.inHours}',
      });
    }
    if (diff.inDays < 7) {
      return 'mistakes_time_days'.trParams({'count': '${diff.inDays}'});
    }
    final weeks = (diff.inDays / 7).floor().clamp(1, 8);
    return 'mistakes_time_weeks'.trParams({'count': '$weeks'});
  }

  /// `nextReviewAt` is the server's spaced-repetition schedule.  Keep it
  /// visible so users know whether to act now or wait for the next review.
  String reviewScheduleLabel(ExamMistake item) {
    if (item.isFixed || item.nextReviewAt == null) return '';
    final reviewAt = item.nextReviewAt!.toLocal();
    final now = DateTime.now();
    if (!reviewAt.isAfter(now)) return 'mistakes_review_due_now'.tr;
    final day = reviewAt.day.toString().padLeft(2, '0');
    final month = reviewAt.month.toString().padLeft(2, '0');
    final hour = reviewAt.hour.toString().padLeft(2, '0');
    final minute = reviewAt.minute.toString().padLeft(2, '0');
    return 'mistakes_review_due_at'.trParams({
      'date': '$day.$month',
      'time': '$hour:$minute',
    });
  }

  (IconData, Color) visualFor(ExamMistake item) {
    return switch (SubjectIdX.fromCode(_subject(item.subjectId)?.code)) {
      SubjectId.english => (AppIcons.translate, AppColors.peach),
      SubjectId.informatics => (AppIcons.cpu, AppColors.sky),
      SubjectId.logic => (AppIcons.logic, AppColors.sage),
      null => (AppIcons.book, AppColors.lavender),
    };
  }

  void reviewAll() => _startReplay(selectedSubjectId);

  void reviewItem(ExamMistake item) => _startReplay(item.subjectId);

  void _startReplay(String? subjectId) {
    final s = summary;
    if (s.notFixed == 0 && (showingFixed || items.isEmpty)) {
      SnackbarHelper.showInfo(
        'mistakes_empty_title'.tr,
        'mistakes_empty_desc'.tr,
      );
      return;
    }
    if (!s.replayAvailable) {
      showPaywallSheet(
        reason: PaywallReasonApi.fromApi(s.replayPaywall?.reason),
        decision: s.replayPaywall,
      );
      return;
    }
    Get.toNamed(
      AppRoutes.testSession,
      arguments: TestSessionArgs(
        topicId: 'mistakes',
        topicTitle: 'mistakes_review_title'.tr,
        mode: SessionMode.mistakesReview,
        review: ReviewKind.mistakes,
        subjectId: subjectId,
      ),
    );
  }

  void reviewWeakTopics() {
    Get.toNamed(
      AppRoutes.testSession,
      arguments: TestSessionArgs(
        topicId: weakTopicsReviewId,
        topicTitle: 'mistakes_weak_title'.tr,
        mode: SessionMode.mistakesReview,
        review: ReviewKind.weakTopics,
        subjectId: selectedSubjectId,
      ),
    );
  }
}
