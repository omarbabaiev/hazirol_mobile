import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'package:hazirol_mobile/features/rewards/highlight_player.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/core/network/push_notifications.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:flutter/services.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/app/hazirol_app.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_seed_data.dart';
import 'package:hazirol_mobile/data/models/exam_track.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/topics/topics_screen.dart';
import 'package:hazirol_mobile/features/topics/widgets/duo_path_decor.dart';
import 'package:hazirol_mobile/features/world/atmosphere.dart';

class _TwoCourses extends MockCatalogRepository {
  _TwoCourses({required super.progressRepository});

  @override
  List<ExamTrack> get cachedTracks =>
      [MockSeedData.magistratura, MockSeedData.inactiveTracks.first];

  @override
  Future<List<ExamTrack>> getTracks() async => cachedTracks;

  @override
  ExamTrack trackById(String trackId) =>
      cachedTracks.firstWhere((t) => t.id == trackId);
}

Future<AppDependencies> _buildDeps({bool twoCourses = false}) async {
  final store = MemoryKeyValueStore();
  final auth = MockAuthRepository(store: store);
  await auth.signInWithGoogle();
  final progress = LocalProgressRepository(store: store, auth: auth);
  final catalog = twoCourses
      ? _TwoCourses(progressRepository: progress)
      : MockCatalogRepository(progressRepository: progress);
  final rewards =
      LocalRewardRepository(store: store, auth: auth, catalog: catalog);
  return AppDependencies(
    rewards: rewards,
    authRepository: auth,
    catalogRepository: catalog,
    quizRepository: MockQuizRepository(),
    progressRepository: progress,
    themeController: ThemeController(store: store),
  );
}

void main() {
  testWidgets('Profile opens from the avatar and closes back to home',
      (tester) async {
    await tester.pumpWidget(HazirolApp(dependencies: await _buildDeps()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('nav_tab_profile')), findsNothing);
    await tester.tap(find.byKey(const Key('home_avatar_profile_button')));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.byTooltip('Profili bağla'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home_module_banner')), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('Study reminder returns from profile to the active path',
      (tester) async {
    await tester.pumpWidget(HazirolApp(dependencies: await _buildDeps()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home_avatar_profile_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home_module_banner')), findsNothing);
    PushNotificationCoordinator.studyRequested.value = true;
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home_module_banner')), findsOneWidget);
    expect(PushNotificationCoordinator.studyRequested.value, isFalse);
  });

  testWidgets(
      'New home path unlock is presented once after returning from a lesson',
      (tester) async {
    final deps = await _buildDeps();
    await tester.pumpWidget(HazirolApp(dependencies: deps));
    await tester.pumpAndSettle();
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Lesson'))));
    await tester.pumpAndSettle();
    final topic = (await deps.catalogRepository.getTopics('sub_inf')).first;
    for (final quiz in topic.quizzes) {
      final questions = await deps.quizRepository.getQuestions(quiz.id);
      await deps.progressRepository.saveQuizResult(QuizAttemptResult(
          quizId: quiz.id,
          topicId: topic.id,
          subjectId: topic.subjectId,
          quizTitle: quiz.title,
          attemptId: quiz.id,
          elapsed: Duration.zero,
          answers: [
            for (final q in questions)
              AnsweredQuestion(
                  question: q, selectedOptionId: q.correctOptionId),
          ]));
      await tester.pumpAndSettle();
    }
    expect(find.byType(HighlightPlayer), findsNothing);
    nav.pop();
    await tester.pumpAndSettle();
    expect(find.byType(HighlightPlayer), findsOneWidget);
    await tester.tap(find.text('Keç'));
    await tester.pumpAndSettle();
    expect(find.byType(HighlightPlayer), findsNothing);
  });

  final menu = find.byKey(const Key('course_menu_button'));
  final panel = find.byKey(const Key('course_panel'));
  testWidgets(
      'Course menu drops below the bar, dismisses and jumps to a subject',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(HazirolApp(dependencies: await _buildDeps()));
    await tester.pumpAndSettle();
    expect(
        find.descendant(
            of: find.byKey(const Key('home_avatar_profile_button')),
            matching: find.byType(MemberAvatar)),
        findsOneWidget);
    expect(find.descendant(of: menu, matching: find.byType(AppSvgIcon)),
        findsOneWidget);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(panel).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(menu).dy));
    expect(find.descendant(of: panel, matching: find.text('Fənlər')),
        findsOneWidget);
    await tester.tapAt(const Offset(160, 610));
    await tester.pumpAndSettle();
    expect(panel, findsNothing);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    final logic = find.descendant(of: panel, matching: find.text('Məntiq'));
    await tester.ensureVisible(logic);
    await tester.tap(logic);
    await tester.pumpAndSettle();
    expect(find.text('BÖLMƏ 2 · MAGİSTRATURA'), findsOneWidget);
  });

  testWidgets('New courses move to quick selection after switching',
      (tester) async {
    final deps = await _buildDeps(twoCourses: true);
    await tester.pumpWidget(HazirolApp(dependencies: deps));
    await tester.pumpAndSettle();
    await tester.tap(menu);
    await tester.pumpAndSettle();
    expect(find.text('Yeni kurslar'), findsOneWidget);
    expect(find.descendant(of: panel, matching: find.text('Fənlər')),
        findsOneWidget);
    await tester.tap(find.text('Dövlət qulluğu'));
    await tester.pumpAndSettle();
    expect(deps.authRepository.currentUser!.activeTrackId, 'track_dq');
    await tester.tap(menu);
    await tester.pumpAndSettle();
    expect(find.text('Yeni kurslar'), findsNothing);
    await tester.tap(find.text('Magistratura'));
    await tester.pumpAndSettle();
    expect(deps.authRepository.currentUser!.activeTrackId, 'track_mag');
  });

  testWidgets('Home clicks once per manual unit change in both directions',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final events = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        events.add((call.arguments as String).split('.').last);
      }
      return null;
    });
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    AppHaptics.enabled.value = true;
    addTearDown(() {
      AppHaptics.cancel();
      AppHaptics.enabled.value = false;
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    await tester.pumpWidget(HazirolApp(dependencies: await _buildDeps()));
    await tester.pumpAndSettle();
    Future<void> drag(double distance) async {
      await tester.drag(
          find.byType(CustomScrollView).first, Offset(0, distance));
      await tester.pumpAndSettle();
    }

    await drag(-120);
    expect(events, isEmpty);
    await drag(-420);
    await drag(-420);
    expect(find.text('BÖLMƏ 2 · MAGİSTRATURA'), findsOneWidget);
    expect(events, ['selectionClick']);
    await drag(560);
    expect(find.text('BÖLMƏ 1 · MAGİSTRATURA'), findsOneWidget);
    expect(events, ['selectionClick', 'selectionClick']);
    AppHaptics.enabled.value = false;
    await drag(-560);
    expect(find.text('BÖLMƏ 2 · MAGİSTRATURA'), findsOneWidget);
    expect(events, hasLength(2));
  });

  testWidgets(
      'Duo-Izi home path shows sticky unit banner, floating badges, S-curve topics, and dynamic scroll jump',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    final deps = await _buildDeps();
    await tester.pumpWidget(HazirolApp(dependencies: deps));
    await tester.pumpAndSettle();

    // Top sticky banner starts on Unit 1 (İnformatika).
    final sky = find.byType(PathAtmosphere);
    expect(sky, findsOneWidget);
    final skyBounds = tester.getRect(sky);
    expect(
        skyBounds,
        Rect.fromLTRB(
            0, 0, 390, tester.getTopLeft(find.byType(NavigationBar)).dy));
    expect(find.byKey(const Key('home_module_banner')), findsOneWidget);
    expect(find.text('BÖLMƏ 1 · MAGİSTRATURA'), findsOneWidget);
    expect(find.text('İnformatika'), findsOneWidget);

    // Floating side quest badges show real streak and daily goal.
    expect(find.byKey(const Key('home_floating_streak')), findsOneWidget);
    expect(find.byKey(const Key('home_floating_goal')), findsOneWidget);
    expect(find.text('0/10'), findsOneWidget);

    // Primary active node displays BAŞLA callout and topics are directly on home.
    expect(find.text('BAŞLA'), findsOneWidget);
    expect(find.text('Say sistemləri'), findsOneWidget);
    expect(find.text('Alqoritmlər və Proqramlaşdırma'), findsOneWidget);
    final mascots =
        tester.widgetList<DuoSideMascot>(find.byType(DuoSideMascot));
    expect(mascots.first.guide, isTrue);
    expect(mascots.first.muted, isFalse);
    expect(mascots.firstWhere((m) => !m.guide).muted, isTrue);

    // Tapping locked topic 2 reveals inline locked tooltip; tapping again closes.
    await tester.ensureVisible(find.text('Alqoritmlər və Proqramlaşdırma'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alqoritmlər və Proqramlaşdırma'));
    await tester.pumpAndSettle();
    expect(find.text('ƏLÇATAN DEYİL'), findsOneWidget);
    await tester.tap(find.text('Alqoritmlər və Proqramlaşdırma').first);
    await tester.pumpAndSettle();
    expect(find.text('ƏLÇATAN DEYİL'), findsNothing);

    // Scroll down into Unit 2 (Məntiq) and verify sticky banner updates dynamically.
    await tester.drag(
        find.byType(CustomScrollView).first, const Offset(0, -520));
    await tester.pumpAndSettle();
    await tester.drag(
        find.byType(CustomScrollView).first, const Offset(0, -280));
    await tester.pumpAndSettle();

    expect(find.text('BÖLMƏ 2 · MAGİSTRATURA'), findsOneWidget);
    expect(tester.getRect(sky), skyBounds);
    expect(
      find.descendant(
        of: find.byKey(const Key('home_module_banner')),
        matching: find.text('Məntiq'),
      ),
      findsOneWidget,
    );

    // Jump-to-active button appears and scrolls smoothly back to Unit 1 active node.
    final jumpButton = find.byKey(const Key('home_jump_to_active'));
    expect(jumpButton, findsOneWidget);
    await tester.tap(jumpButton);
    await tester.pumpAndSettle();

    expect(find.text('BÖLMƏ 1 · MAGİSTRATURA'), findsOneWidget);
    expect(find.text('Say sistemləri'), findsOneWidget);

    // The preview points to the active node and closes on an outside tap.
    final node = tester.getRect(find.text('Say sistemləri'));
    await tester.tap(find.text('Say sistemləri'));
    await tester.pumpAndSettle();
    final preview = find.byKey(const Key('lesson_preview'));
    expect(tester.getRect(preview).top, closeTo(node.top, 16));
    expect(find.textContaining('Test 1/'), findsOneWidget);
    expect(find.text('BAŞLA: +50 XP'), findsOneWidget);
    expect(
        find.descendant(of: preview, matching: find.textContaining('Maks. ')),
        findsNothing);
    expect(find.descendant(of: preview, matching: find.textContaining(' dəq')),
        findsNothing);
    expect(find.descendant(of: preview, matching: find.textContaining(' sual')),
        findsNothing);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(preview, findsNothing);

    // Tapping sticky banner left body opens unit switcher sheet.
    await tester.tap(find.text('BÖLMƏ 1 · MAGİSTRATURA'));
    await tester.pumpAndSettle();
    expect(find.text('Magistratura bölmələri'), findsOneWidget);
    expect(find.text('BÖLMƏ 3'), findsOneWidget);
    await tester.tap(find.text('BÖLMƏ 3'));
    await tester.pumpAndSettle();
    expect(find.text('Tenses & Grammar'), findsOneWidget);
    expect(find.text('BÖLMƏ 3 · MAGİSTRATURA'), findsOneWidget);

    // Jump back up to Unit 1, then open Unit Overview via notes icon.
    await tester.tap(find.byKey(const Key('home_jump_to_active')));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Bölmə icmalı'));
    await tester.pumpAndSettle();
    expect(find.text('İnformatika · İcmal'), findsOneWidget);
    expect(find.text('Mövzu xəritəsini aç'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('İcmalı bağla'));
    await tester.pumpAndSettle();
    expect(find.text('İnformatika · İcmal'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Bölmə icmalı'));
    await tester.pumpAndSettle();
    final map = find.text('Mövzu xəritəsini aç');
    await tester.ensureVisible(map);
    await tester.pumpAndSettle();
    await tester.tap(map);
    await tester.pumpAndSettle();
    expect(find.byType(TopicsScreen), findsOneWidget);
  });

  testWidgets(
      'Duo-Izi home path renders without overflow on 320px dark viewport at 1.5x text scale',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final deps = await _buildDeps();
    await deps.themeController.setMode(ThemeMode.dark);
    await tester.pumpWidget(HazirolApp(dependencies: deps));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('home_module_banner')), findsOneWidget);
    expect(find.text('Say sistemləri'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Bölmə icmalı'));
    await tester.pumpAndSettle();
    expect(
        find.text('İkilik, səkkizlik və onaltılıq çevirmələr'), findsOneWidget);
    await tester.tap(find.byTooltip('İcmalı bağla'));
    await tester.pumpAndSettle();
    expect(find.text('İnformatika · İcmal'), findsNothing);
  });
}
