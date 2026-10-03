import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/auth_navigation.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/models/catalog_models.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/data/models/test_models.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';
import 'package:hazirol_mobile/modules/store/paywall_sheet.dart';
import 'package:hazirol_mobile/services/catalog_service.dart';

class StartFreshController extends GetxController {
  final CatalogService _catalog = Get.find<CatalogService>();

  final isLoading = true.obs;
  final topics = <TestTopicModel>[].obs;
  final selectedTopicId = RxnString();

  final Map<String, CatalogTopic> _catalogTopics = {};
  final Map<String, List<CatalogQuiz>> _catalogQuizzes = {};
  final Map<String, SubjectId?> _topicSubject = {};

  bool get requiresLogin => !_catalog.canUseRemote;

  TestCourseModel get course => TestCourseModel(
        title: 'Magistratura hazırlığı',
        level: 'İnformatika · Məntiq',
        accentColor: AppColors.sky,
        topics: topics.toList(),
      );

  @override
  void onInit() {
    super.onInit();
    loadTopics();
  }

  Future<void> loadTopics() async {
    isLoading.value = true;
    try {
      if (requiresLogin) {
        topics.clear();
        return;
      }
      final subjects = [...await _catalog.loadSubjects()]
        ..sort((a, b) => a.ordinal.compareTo(b.ordinal));

      final mapped = <TestTopicModel>[];
      for (final subject in subjects) {
        final subjectId = SubjectIdX.fromCode(subject.code);
        final subjectTopics = [
          ...await _catalog.loadTopics(subject.id, force: true),
        ]..sort((a, b) => a.ordinal.compareTo(b.ordinal));

        final quizLists = await Future.wait(
          subjectTopics.map((topic) async {
            try {
              return await _catalog.loadQuizzes(topic.id, force: true);
            } catch (_) {
              return const <CatalogQuiz>[];
            }
          }),
        );

        for (var i = 0; i < subjectTopics.length; i++) {
          final topic = subjectTopics[i];
          final quizzes = [...quizLists[i]]..sort(
              (a, b) => a.variantOrdinal != b.variantOrdinal
                  ? a.variantOrdinal.compareTo(b.variantOrdinal)
                  : a.ordinal.compareTo(b.ordinal),
            );
          _catalogTopics[topic.id] = topic;
          _catalogQuizzes[topic.id] = quizzes;
          _topicSubject[topic.id] = subjectId;
          mapped.add(
            TestTopicModel(
              id: topic.id,
              title: topic.name,
              category: subjectId == SubjectId.informatics
                  ? TestCategory.informatics
                  : TestCategory.logic,
              quizzes: [
                for (final q in quizzes)
                  TestQuizModel(
                    id: q.id,
                    title: q.title,
                    questionCount: q.questionCount,
                  ),
              ],
            ),
          );
        }
      }
      topics.assignAll(mapped);
    } on ApiException catch (e) {
      topics.clear();
      SnackbarHelper.showError(e.message);
    } catch (_) {
      topics.clear();
    } finally {
      isLoading.value = false;
    }
  }

  TestTopicModel? get selectedTopic {
    final id = selectedTopicId.value;
    if (id == null) return null;
    return topics.firstWhereOrNull((t) => t.id == id);
  }

  void selectTopic(TestTopicModel topic) {
    if (selectedTopicId.value != topic.id) {
      HapticHelper.selection();
    }
    selectedTopicId.value = topic.id;
  }

  void openLogin() => AuthNavigation.toLogin();

  Future<void> startPractice() async {
    final topic = selectedTopic;
    if (topic == null) {
      HapticHelper.warning();
      SnackbarHelper.showInfo(
        'start_fresh_select_topic'.tr,
        'start_fresh_select_topic_desc'.tr,
      );
      return;
    }

    final catalogTopic = _catalogTopics[topic.id];
    final quizzes = _catalogQuizzes[topic.id] ?? const <CatalogQuiz>[];
    if (quizzes.isEmpty) {
      SnackbarHelper.showInfo(topic.title, 'subjects_empty'.tr);
      return;
    }

    final quiz = catalogTopic?.accessible == false
        ? null
        : quizzes.firstWhereOrNull((q) => q.accessible);
    if (quiz == null) {
      final decision = catalogTopic?.accessible == false
          ? catalogTopic?.paywall
          : quizzes.first.paywall;
      await showPaywallSheet(
        reason: PaywallReasonApi.fromApi(decision?.reason),
        subject: _topicSubject[topic.id],
        topicId: topic.id,
        decision: decision,
      );
      return;
    }

    HapticHelper.medium();
    Get.toNamed(
      AppRoutes.testSession,
      arguments: TestSessionArgs(
        topicId: topic.id,
        topicTitle: topic.title,
        mode: SessionMode.startFresh,
        quizId: quiz.id,
        subjectId: catalogTopic?.subjectId,
      ),
    );
  }
}
