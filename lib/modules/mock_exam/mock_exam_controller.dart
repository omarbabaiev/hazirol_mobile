import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/auth_navigation.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/models/catalog_models.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';
import 'package:hazirol_mobile/modules/store/paywall_sheet.dart';
import 'package:hazirol_mobile/services/catalog_service.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

class SubjectMocks {
  const SubjectMocks({required this.subject, required this.mocks});

  final CatalogSubject subject;
  final List<CatalogQuiz> mocks;

  SubjectId? get subjectId => SubjectIdX.fromCode(subject.code);
}

class MockExamController extends GetxController {
  final SubscriptionService _subscription = Get.find<SubscriptionService>();
  final CatalogService _catalog = Get.find<CatalogService>();
  final UserProgressService _progress = Get.find<UserProgressService>();

  final isLoading = false.obs;
  final generalMocks = <CatalogQuiz>[].obs;
  final subjectMocks = <SubjectMocks>[].obs;

  bool get requiresLogin => !_catalog.canUseRemote;

  SubscriptionService get subscription => _subscription;

  int bestScoreFor(String quizId) => _progress.bestScoreFor(quizId);

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> refreshMocks() => load(force: true);

  Future<void> load({bool force = false, bool silent = false}) async {
    if (requiresLogin) {
      generalMocks.clear();
      subjectMocks.clear();
      return;
    }
    if (!silent) isLoading.value = true;
    try {
      final subjects = [...await _catalog.loadSubjects(force: force)]
        ..sort((a, b) => a.ordinal.compareTo(b.ordinal));

      final results = await Future.wait([
        _catalog.loadGeneralMocks(force: force),
        ...subjects.map((s) => _catalog.loadSubjectMocks(s.id, force: force)),
      ]);

      generalMocks.assignAll(_sorted(results.first));
      subjectMocks.assignAll([
        for (var i = 0; i < subjects.length; i++)
          if (results[i + 1].isNotEmpty)
            SubjectMocks(subject: subjects[i], mocks: _sorted(results[i + 1])),
      ]);
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      // Keep last known lists.
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> openMock(
    CatalogQuiz quiz, {
    CatalogSubject? subject,
    bool payWithCoins = false,
  }) async {
    HapticHelper.light();
    if (!quiz.accessible && !payWithCoins) {
      await showPaywallSheet(
        reason: PaywallReasonApi.fromApi(quiz.paywall?.reason),
        subject: SubjectIdX.fromCode(subject?.code),
        decision: quiz.paywall,
        onPayWithCoins: () => openMock(
          quiz,
          subject: subject,
          payWithCoins: true,
        ),
      );
      return;
    }

    await Get.toNamed(
      AppRoutes.testSession,
      arguments: TestSessionArgs(
        topicId: quiz.id,
        topicTitle: quiz.title.isNotEmpty
            ? quiz.title
            : (subject?.name ?? 'mock_full_title'.tr),
        mode: SessionMode.mockExam,
        quizId: quiz.id,
        subjectId: subject?.id,
        payWithCoins: payWithCoins,
      ),
    );
    // Credits / usage and `accessible` flags change after an attempt.
    await _subscription.syncRemote();
    await load(force: true, silent: true);
  }

  void startWeak() {
    HapticHelper.light();
    Get.toNamed(
      AppRoutes.testSession,
      arguments: TestSessionArgs(
        topicId: 'weak_topics',
        topicTitle: 'mock_weak_title'.tr,
        mode: SessionMode.mockExam,
        review: ReviewKind.weakTopics,
      ),
    );
  }

  void openLogin() => AuthNavigation.toLogin();

  static List<CatalogQuiz> _sorted(List<CatalogQuiz> list) {
    return [...list]..sort((a, b) {
        final byVariant = a.variantOrdinal.compareTo(b.variantOrdinal);
        return byVariant != 0 ? byVariant : a.ordinal.compareTo(b.ordinal);
      });
  }
}
