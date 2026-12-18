import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/app/hazirol_app.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_seed_data.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/data/models/exam_track.dart';
import 'package:hazirol_mobile/features/auth/login_screen.dart';
import 'package:hazirol_mobile/features/onboarding/onboarding_controller.dart';
import 'package:hazirol_mobile/features/onboarding/onboarding_flow_screen.dart';

AppDependencies _buildTestDeps(MemoryKeyValueStore store) {
  final authRepository = MockAuthRepository(store: store);
  final progressRepository =
      LocalProgressRepository(store: store, auth: authRepository);
  final catalogRepository =
      MockCatalogRepository(progressRepository: progressRepository);
  return AppDependencies(
    rewards: LocalRewardRepository(
        store: store, auth: authRepository, catalog: catalogRepository),
    authRepository: authRepository,
    catalogRepository: catalogRepository,
    quizRepository: MockQuizRepository(),
    progressRepository: progressRepository,
    themeController: ThemeController(store: store),
  );
}

void main() {
  testWidgets('İzi finishes the question before choices slide in',
      (tester) async {
    await tester.pumpWidget(HazirolApp(
      useGoogleFonts: false,
      dependencies: _buildTestDeps(MemoryKeyValueStore()),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('BAŞLA'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    final question = find.byWidgetPredicate((widget) =>
        widget is Text && widget.semanticsLabel == 'Nə öyrənmək istəyirsən?');
    final rect = tester.getRect(question);
    final span = tester.widget<Text>(question).textSpan! as TextSpan;
    expect(span.text, isNotEmpty);
    expect(span.text, isNot('Nə öyrənmək istəyirsən?'));
    expect(find.text('Magistratura').hitTestable(), findsNothing);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Nə öyrənmək istəyirsən?')), rect);
    expect(find.text('Magistratura').hitTestable(), findsOneWidget);
  });

  testWidgets(
      'İzi welcomes the learner, shows three questions and saves the goal on signup',
      (tester) async {
    final store = MemoryKeyValueStore();
    final deps = _buildTestDeps(store);

    await tester.pumpWidget(
      HazirolApp(useGoogleFonts: false, dependencies: deps),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hazır Ol!'), findsOneWidget);
    expect(find.textContaining('Salam, mən İziyəm!'), findsOneWidget);
    expect(find.text('BAŞLA'), findsOneWidget);
    expect(find.text('ARTIQ HESABIM VAR'), findsOneWidget);
    await tester.tap(find.text('BAŞLA'));
    await tester.pumpAndSettle();

    expect(find.text('Nə öyrənmək istəyirsən?'), findsOneWidget);
    expect(find.byKey(const ValueKey('izi_exam_ready')), findsOneWidget);

    await tester.tap(find.text('DAVAM ET'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Əsasları bilirəm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DAVAM ET'));
    await tester.pumpAndSettle();

    expect(find.text('Gündə neçə sual sənə uyğundur?'), findsOneWidget);
    expect(find.text('TÖVSİYƏ'), findsOneWidget);
    await tester.tap(find.text('İLK 3 SUALA BAŞLA'));
    await tester.pumpAndSettle();

    final chosenAnswers = ['C', 'B', 'E'];
    for (var i = 0; i < 3; i++) {
      expect(find.text('E'), findsOneWidget);
      await tester.ensureVisible(find.text(chosenAnswers[i]));
      await tester.tap(find.text(chosenAnswers[i]));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Yoxla'));
      await tester.pumpAndSettle();

      expect(find.text('Düz tapdın!'), findsOneWidget);
      if (i == 1) {
        expect(find.text('2 ardıcıl!'), findsOneWidget);
        expect(find.byKey(const ValueKey(RewardMotion.flame)), findsOneWidget);
      } else if (i == 2) {
        expect(find.text('3 ardıcıl!'), findsOneWidget);
      }

      final nextLabel = i == 2 ? 'Nəticəmə bax' : 'Növbəti sual';
      await tester.tap(find.text(nextLabel));
      if (i < 2) {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        final counter = find.text('Yoxlama sualı ${i + 2}/3');
        final top = tester.getTopLeft(counter);
        final button = tester.getCenter(find.text('Yoxla'));
        await tester.pumpAndSettle();
        final settled = tester.getTopLeft(counter);
        expect(settled.dy, top.dy);
        expect(settled.dx, lessThan(top.dx));
        expect(tester.getCenter(find.text('Yoxla')), button);
      } else {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 700));
      }
    }

    expect(find.text('Hamısını düz tapdın!'), findsOneWidget);
    expect(find.text('İzi ilə təkrar'), findsNothing);
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('+60 XP'), findsOneWidget);
    expect(find.text('Magistratura • 3/3 düzgün cavab'), findsOneWidget);

    await tester.ensureVisible(find.text('DAVAM ET'));
    await tester.tap(find.text('DAVAM ET'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey(RewardMotion.repair)), findsOneWidget);
    expect(
      find.text('Axşam məşqini xatırladım?'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('BƏLİ, İSTƏYİRƏM'));
    await tester.tap(find.text('BƏLİ, İSTƏYİRƏM'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Məşqlərə davam etmək üçün hesab yarat.',
      ),
      findsOneWidget,
    );
    expect(find.text('Apple ilə davam et'), findsOneWidget);
    expect(find.text('Google ilə davam et'), findsOneWidget);
    expect(find.text('E-poçt ilə qeydiyyat'), findsOneWidget);

    await tester.ensureVisible(find.text('E-poçt ilə qeydiyyat'));
    await tester.tap(find.text('E-poçt ilə qeydiyyat'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Aysel');
    await tester.enterText(fields.at(1), 'Məmmədova');
    await tester.enterText(fields.at(2), 'aysel@hazirol.az');
    await tester.enterText(fields.at(3), 'Secret123');
    await tester.ensureVisible(find.text('Davam et'));
    await tester.tap(find.text('Davam et'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '123456');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Təsdiqlə'));
    await tester.pumpAndSettle();

    expect(find.text('Salam, Aysel!'), findsOneWidget);
    expect(find.text('Bu gün 0/20 sual • Magistratura'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.byTooltip('Daha çox'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Aysel Məmmədova'), findsOneWidget);
    expect(find.text('0 / 20 sual'), findsOneWidget);
    expect(find.text('İlk yoxlama: 100%'), findsOneWidget);

    await tester.ensureVisible(find.text('Hesabdan çıx'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hesabdan çıx'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Çıx'));
    await tester.pumpAndSettle();

    expect(find.text('Hazır Ol!'), findsOneWidget);
  });

  test('An empty question set offers a way back and no XP', () {
    final flow = OnboardingController();
    addTearDown(flow.dispose);
    flow.selectTrack(const ExamTrack(
        id: 'empty',
        code: 'empty',
        name: 'Test',
        subtitle: '',
        accentKey: 'logic',
        iconKey: 'book',
        ordinal: 5));
    flow.continueFromTrack();
    flow.selectLevel(ExperienceLevel.beginner);
    flow.continueFromLevel();
    flow.startDiagnostic();
    expect(flow.answers, isEmpty);
    expect(flow.earnedXp, 0);
    flow.returnToTracks();
    expect(flow.stage, OnboardingStage.chooseTrack);
  });

  test('Every track has hints and learners can override their suggested goal',
      () {
    final flow = OnboardingController();
    addTearDown(flow.dispose);
    for (final track in flow.tracks) {
      flow.selectTrack(track);
      flow.continueFromTrack();
      for (final (level, goal) in [
        (ExperienceLevel.beginner, 10),
        (ExperienceLevel.intermediate, 20),
        (ExperienceLevel.advanced, 30)
      ]) {
        flow.selectLevel(level);
        expect(flow.suggestedDailyGoal, goal);
        expect(flow.selectedDailyGoal, goal);
      }
      flow.continueFromLevel();
      flow.selectDailyGoal(10);
      flow.goBack();
      flow.continueFromLevel();
      expect(flow.selectedDailyGoal, 10);
      flow.startDiagnostic();
      expect(flow.questions, hasLength(3));
      expect(flow.questions.every((q) => q.hint?.isNotEmpty == true), isTrue);
      flow.selectOption('A');
      flow.checkAnswer();
      flow.goBack();
      expect(flow.answers, isEmpty);
      expect(flow.stage, OnboardingStage.chooseDailyGoal);
      flow.goBack();
      flow.goBack();
      expect(flow.goBack(), isFalse);
    }
  });

  testWidgets('Hint is optional and only missed answers appear in review',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 720);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final deps = _buildTestDeps(MemoryKeyValueStore());
    await tester
        .pumpWidget(HazirolApp(useGoogleFonts: false, dependencies: deps));
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      final target = find.text(label);
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    for (final label in [
      'BAŞLA',
      'DAVAM ET',
      'Təzə başlayıram',
      'DAVAM ET',
      'İLK 3 SUALA BAŞLA'
    ]) {
      await tap(label);
    }
    final hint = find.textContaining('Fərqlər necə dəyişir?');
    expect(hint, findsNothing);
    await tap('İzidən ipucu');
    expect(hint, findsOneWidget);
    await tap('A');
    await tap('Yoxla');
    expect(find.text('Düzgün cavab C variantıdır.'), findsOneWidget);
    await tester.tap(find.byTooltip('İlk məşqdən çıx'));
    await tester.pumpAndSettle();
    expect(find.text('İlk məşqdən çıxmaq istəyirsən?'), findsOneWidget);
    await tap('Qal');
    expect(find.text('Düzgün cavab C variantıdır.'), findsOneWidget);
    await tap('Növbəti sual');
    expect(find.text('Yoxlama sualı 2/3'), findsOneWidget);
    expect(hint, findsNothing);
    for (final label in [
      'B',
      'Yoxla',
      'Növbəti sual',
      'E',
      'Yoxla',
      'Nəticəmə bax'
    ]) {
      await tap(label);
    }
    expect(find.text('+50 XP'), findsOneWidget);
    expect(find.text('Magistratura • 2/3 düzgün cavab'), findsOneWidget);
    await tap('İzi ilə təkrar');
    expect(find.text('Sual 1'), findsOneWidget);
    expect(find.text('Sual 2'), findsNothing);
    expect(
        find.text('Sənin cavabın: A) 36', findRichText: true), findsOneWidget);
    expect(
        find.text('Düzgün cavab: C) 42', findRichText: true), findsOneWidget);
    expect(find.textContaining('30 + 12 = 42'), findsOneWidget);
    await tap('DAVAM ET');
    await tap('İNDİ YOX');
    expect(find.text('10 sual/gün'), findsOneWidget);
  });

  testWidgets('existing user login, forgot password, and social sign-in',
      (tester) async {
    final store = MemoryKeyValueStore();
    final deps = _buildTestDeps(store);

    await tester.pumpWidget(
      HazirolApp(useGoogleFonts: false, dependencies: deps),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('ARTIQ HESABIM VAR'));
    await tester.pumpAndSettle();
    expect(find.text('Məlumatları daxil et'), findsOneWidget);
    expect(find.text('E-poçt və ya istifadəçi adı'), findsOneWidget);
    expect(find.text('Şifrə'), findsOneWidget);
    expect(find.text('DAXİL OL'), findsOneWidget);
    expect(find.text('GOOGLE İLƏ DAXİL OL'), findsOneWidget);
    expect(find.text('APPLE İLƏ DAXİL OL'), findsOneWidget);

    await tester.tap(find.text('ŞİFRƏNİ UNUTMUSAN?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'user@hazirol.az');
    await tester.tap(find.text('Bərpa linki göndər'));
    await tester.pumpAndSettle();
    expect(find.text('Link göndərildi!'), findsOneWidget);
    await tester.tap(find.text('Girişə qayıt'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('GOOGLE İLƏ DAXİL OL'));
    await tester.tap(find.text('GOOGLE İLƏ DAXİL OL'));
    await tester.pumpAndSettle();

    expect(find.text('Salam, Ömər!'), findsOneWidget);
  });

  testWidgets(
      'login screen validates, toggles password visibility, shows legal sheets, and logs in',
      (tester) async {
    final store = MemoryKeyValueStore();
    final deps = _buildTestDeps(store);
    await deps.themeController.setMode(ThemeMode.dark);

    await tester.pumpWidget(
      HazirolApp(useGoogleFonts: false, dependencies: deps),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('ARTIQ HESABIM VAR'));
    await tester.pumpAndSettle();

    // Tapping disabled DAXİL OL does not sign in.
    await tester.tap(find.text('DAXİL OL'));
    await tester.pumpAndSettle();
    expect(deps.authRepository.isAuthenticated, isFalse);

    // Legal sheets open for İstifadə qaydaları and Məxfilik siyasəti.
    await tester.ensureVisible(find.textContaining('İstifadə qaydaları'));
    await tester.tapOnText(find.textRange.ofSubstring('İstifadə qaydaları'));
    await tester.pumpAndSettle();
    expect(find.text('İstifadə qaydaları'), findsAtLeastNWidgets(1));
    await tester.tap(find.byTooltip('Bağla'));
    await tester.pumpAndSettle();

    await tester.tapOnText(find.textRange.ofSubstring('Məxfilik siyasəti'));
    await tester.pumpAndSettle();
    expect(find.text('Məxfilik siyasəti'), findsAtLeastNWidgets(1));
    await tester.tap(find.byTooltip('Bağla'));
    await tester.pumpAndSettle();

    // Password visibility toggle switches tooltip & obscureText.
    final passwordFieldFinder = find.byKey(const Key('login_password_field'));
    expect(tester.widget<TextField>(passwordFieldFinder).obscureText, isTrue);
    await tester.tap(find.byTooltip('Şifrəni göstər'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(passwordFieldFinder).obscureText, isFalse);
    await tester.tap(find.byTooltip('Şifrəni gizlət'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(passwordFieldFinder).obscureText, isTrue);

    // Short identifier triggers inline validation.
    await tester.enterText(
      find.byKey(const Key('login_identifier_field')),
      'ab',
    );
    await tester.enterText(passwordFieldFinder, 'Secret123');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('DAXİL OL'));
    await tester.tap(find.text('DAXİL OL'));
    await tester.pumpAndSettle();
    expect(find.text('E-poçt və ya istifadəçi adını yoxla'), findsOneWidget);

    // Entering valid email clears error and signs in.
    await tester.enterText(
      find.byKey(const Key('login_identifier_field')),
      'aysel@hazirol.az',
    );
    await tester.pumpAndSettle();
    expect(find.text('E-poçt və ya istifadəçi adını yoxla'), findsNothing);
    await tester.tap(find.text('DAXİL OL'));
    await tester.pumpAndSettle();

    expect(find.text('Salam, Aysel!'), findsOneWidget);
  });

  testWidgets('login screen has no overflow on small dark & keyboard viewports',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 420);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final deps = _buildTestDeps(MemoryKeyValueStore());
    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: AppTheme.dark(useGoogleFonts: false),
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Məlumatları daxil et'), findsOneWidget);
    expect(find.text('DAXİL OL'), findsOneWidget);
    await tester.ensureVisible(find.text('GOOGLE İLƏ DAXİL OL'));
    expect(find.text('GOOGLE İLƏ DAXİL OL'), findsOneWidget);
  });

  testWidgets('Only Magistratura can be selected', (tester) async {
    final deps = _buildTestDeps(MemoryKeyValueStore());
    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: AppTheme.dark(useGoogleFonts: false),
          home: const OnboardingFlowScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(MockSeedData.tracks.single.id, 'track_mag');
    expect(find.text('Tezliklə'), findsNWidgets(3));
    for (final title in ['Sürücülük vəsiqəsi', 'Dövlət qulluğu', 'Şahmat']) {
      await tester.ensureVisible(find.text(title));
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(find.text('Magistratura'), findsOneWidget);
    }
    await tester.tap(find.text('DAVAM ET'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Magistratura üçün'), findsOneWidget);
    final flow = OnboardingController();
    addTearDown(flow.dispose);
    expect(flow.selectedTrack?.id, 'track_mag');
    expect(flow.goBack(), isFalse);
  });
}
