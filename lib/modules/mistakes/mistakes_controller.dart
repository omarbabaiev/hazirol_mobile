import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/models/mistake_models.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';
import 'package:hazirol_mobile/services/mistakes_service.dart';

class MistakesController extends GetxController {
  final MistakesService _mistakes = Get.find<MistakesService>();

  final selectedSubjectIndex = 0.obs;

  static const subjects = ['all', 'logic', 'english', 'informatics'];
  static const pageSwitchDuration = Duration(milliseconds: 300);

  late final PageController pageController;

  @override
  void onInit() {
    super.onInit();
    pageController = PageController(initialPage: selectedSubjectIndex.value);
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }

  List<MistakeItem> get items => _mistakes.mistakes;

  Map<String, int> get subjectCounts => _mistakes.countBySubject();

  String get selectedSubject => subjects[selectedSubjectIndex.value];

  List<String> get tabLabels => subjects.map(subjectLabelKey).map((k) => k.tr).toList();

  String subjectLabelKey(String subject) => switch (subject) {
        'logic' => 'mistakes_subject_logic',
        'english' => 'mistakes_subject_english',
        'informatics' => 'mistakes_subject_informatics',
        _ => 'mistakes_subject_all',
      };

  int countFor(String subject) => subjectCounts[subject] ?? 0;

  List<MistakeItem> itemsFor(String subject) {
    if (subject == 'all') return items;
    return items.where((m) => m.subject == subject).toList();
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

  void setSubject(String subject) {
    final index = subjects.indexOf(subject);
    if (index >= 0) setSubjectIndex(index);
  }

  String relativeTime(MistakeItem item) {
    final created = DateTime.tryParse(item.createdAtIso);
    if (created == null) return '';

    final diff = DateTime.now().difference(created);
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

  (IconData, Color) visualFor(MistakeItem item) {
    final title = item.topicTitle.toLowerCase();
    if (title.contains('analo')) {
      return (AppIcons.category, AppColors.lavender);
    }
    if (title.contains('ardıc') || title.contains('sillog')) {
      return (AppIcons.book, AppColors.sage);
    }
    if (title.contains('cədvəl') || title.contains('şəbəkə')) {
      return (AppIcons.grid, AppColors.sky);
    }
    if (title.contains('məsələ') || title.contains('alqorit')) {
      return (AppIcons.lamp, AppColors.sand);
    }
    if (item.subject == 'english') {
      return (AppIcons.translate, AppColors.peach);
    }
    if (item.subject == 'informatics') {
      return (AppIcons.cpu, AppColors.sky);
    }
    return (AppIcons.logic, AppColors.sage);
  }

  void reviewAll() {
    final subject = selectedSubject == 'all' ? null : selectedSubject;
    final questions = _mistakes.questionsForReview(
      limit: 20,
      subject: subject,
    );
    if (questions.isEmpty) {
      SnackbarHelper.showInfo(
        'mistakes_empty_title'.tr,
        'mistakes_empty_desc'.tr,
      );
      return;
    }

    Get.toNamed(
      AppRoutes.testSession,
      arguments: TestSessionArgs(
        topicId: 'mistakes_review',
        topicTitle: 'mistakes_review_title'.tr,
        mode: SessionMode.mistakesReview,
        presetQuestions: questions,
      ),
    );
  }

  void reviewItem(MistakeItem item) {
    final questions = _mistakes.questionsForReview(limit: 50);
    final match = questions.where((q) => q.id == item.questionId).toList();
    final preset = match.isNotEmpty
        ? match
        : [
            QuestionModel(
              id: item.questionId,
              text: item.questionText,
              options: const [
                AnswerOption(id: 'a', text: 'A'),
                AnswerOption(id: 'b', text: 'B'),
                AnswerOption(id: 'c', text: 'C'),
                AnswerOption(id: 'd', text: 'D'),
              ],
              correctOptionId: item.correctOptionId,
            ),
          ];

    Get.toNamed(
      AppRoutes.testSession,
      arguments: TestSessionArgs(
        topicId: item.topicId,
        topicTitle: item.topicTitle,
        mode: SessionMode.mistakesReview,
        presetQuestions: preset,
      ),
    );
  }

  Future<void> clearAll() async {
    await _mistakes.clear();
  }
}
