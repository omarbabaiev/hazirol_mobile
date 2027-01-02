import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/app/hazirol_app.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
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
import 'package:hazirol_mobile/features/quiz/result_reveal.dart';
import 'package:hazirol_mobile/features/quiz/widgets/feedback_banner_sheet.dart';
import 'mock_url_launcher.dart';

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
  test('Guest registration keeps progress and does not reuse the guest',
      () async {
    final store = MemoryKeyValueStore();
    final auth = MockAuthRepository(store: store);
    Future<void> guest() => auth.continueAsGuest(
        trackId: 'track_mag',
        dailyGoalQuestions: 20,
        diagnosticScorePercent: 67,
        initialXp: 50,
        experienceLevel: ExperienceLevel.intermediate,
        remindersEnabled: true);
    await guest();
    final key = auth.currentUser!.accountKey;
    await auth.awardLocalXp(40);
    await auth.logout();
    await guest();
    expect(auth.currentUser!.xpPoints, 90);
    await auth.registerWithEmail(
        name: 'A',
        surname: 'B',
        email: 'ab@example.com',
        password: 'password',
        trackId: 'track_mag');
    expect(
        await auth.verifyOtp(
            email: 'ab@example.com', code: MockAuthRepository.demoOtpCode),
        isTrue);
    expect(auth.currentUser!.accountKey, key);
    expect(auth.currentUser!.dailyGoalQuestions, 20);
    expect(auth.currentUser!.provider, AuthProviderType.email);
    await auth.logout();
    await guest();
    expect(auth.currentUser!.accountKey, isNot(key));
    await auth.logout();
    await auth.loginWithEmail(email: 'ab@example.com', password: 'password');
    expect(auth.currentUser!.accountKey, key);
    expect(auth.currentUser!.xpPoints, 90);
  });

  test('Onboarding draft restores checked answers and back preserves results',
      () {
    final store = MemoryKeyValueStore();
    final flow = OnboardingController()..attachDraft(store);
    flow.selectTrack(flow.tracks.first);
    flow.continueFromTrack();
    flow.selectLevel(ExperienceLevel.advanced);
    flow.continueFromLevel();
    flow.startDiagnostic();
    flow.selectOption(flow.currentQuestion!.correctOptionId);
    flow.checkAnswer();
    flow.dispose();
    final resumed = OnboardingController()..attachDraft(store);
    expect(resumed.isChecked, true);
    expect(resumed.correctCount, 1);
    expect(resumed.selectedDailyGoal, 30);
    while (resumed.stage == OnboardingStage.diagnosticQuiz) {
      resumed.selectOption(resumed.currentQuestion!.correctOptionId);
      resumed.checkAnswer();
      resumed.nextFromQuestion();
    }
    resumed.goBack();
    expect(resumed.answers, hasLength(3));
    resumed.nextFromQuestion();
    expect(resumed.earnedXp, 60);
    resumed.dispose();
  });

  testWidgets('İzi finishes the question before choices slide in',
      (tester) async {
    await tester.pumpWidget(HazirolApp(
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
      HazirolApp(dependencies: deps),
    );
    await tester.pumpAndSettle();

    expect(find.text('HazırOl'), findsOneWidget);
    expect(find.textContaining('Salam, mən İzi\n'), findsOneWidget);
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

      await tester.tap(find.text('NÖVBƏTİ'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('3 ARDICIL DÜZ!'), i == 2 ? findsWidgets : findsNothing);
      await tester.pumpAndSettle();

      expect(find.text('3 ARDICIL DÜZ!'), findsNothing);
      final feedback = tester.widget<FeedbackBannerSheet>(
        find.byType(FeedbackBannerSheet),
      );
      expect(feedback.isCorrect, isTrue);
      expect(find.byTooltip('Paylaş'), findsOneWidget);
      expect(find.byTooltip('Sualı bildir'), findsOneWidget);
      if (i == 1) {
        expect(find.text('2 ardıcıl!'), findsOneWidget);
        expect(
            find.byWidgetPredicate((widget) =>
                widget is AppSvgIcon &&
                widget.asset == AppIconAssets.streakFlame),
            findsOneWidget);
        final color =
            tester.widget<Text>(find.text('2 ardıcıl!')).style!.color!;
        final background = AppPalette.dark.warningTint;
        expect(
            (color.computeLuminance() + .05) /
                (background.computeLuminance() + .05),
            greaterThanOrEqualTo(4.5));
      } else if (i == 2) {
        expect(find.text('3 ardıcıl!'), findsOneWidget);
      }

      final nextLabel = i == 2 ? 'NƏTİCƏMƏ BAX' : 'NÖVBƏTİ';
      await tester.tap(find.text(nextLabel));
      if (i < 2) {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        final nextPrompt = find.text(MockSeedData
            .diagnosticQuestionsByTrack['track_mag']![i + 1].prompt);
        final top = tester.getTopLeft(nextPrompt);
        final button = tester.getCenter(find.text('NÖVBƏTİ'));
        await tester.pumpAndSettle();
        final counter = find.text('${i + 2}/3');
        expect(counter, findsOneWidget);
        expect(find.textContaining('Yoxlama sualı'), findsNothing);
        expect(
          tester.getTopLeft(counter).dx,
          greaterThanOrEqualTo(
              tester.getTopRight(find.byType(ChunkyProgressBar)).dx),
        );
        final settled = tester.getTopLeft(nextPrompt);
        expect(settled.dy, top.dy);
        expect(settled.dx, lessThan(top.dx));
        expect(tester.getCenter(find.text('NÖVBƏTİ')), button);
      } else {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1700));
        await tester.pump(const Duration(milliseconds: 2000));
      }
    }

    expect(find.byType(ResultReveal), findsOneWidget);
    expect(find.text('Qüsursuz nəticə!'), findsOneWidget);
    expect(find.text('+60'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    await tester.tap(find.text('NÖVBƏTİ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1000));

    expect(find.text('Hamısını düz tapdın!'), findsOneWidget);
    expect(find.text('İzi ilə təkrar'), findsNothing);
    expect(find.textContaining('İlk məşq üçün tövsiyəm'), findsNothing);
    expect(find.text('Bu mövzuda bir sual həll et'), findsNothing);
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('+60'), findsOneWidget);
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
        'Necə davam etmək istəyirsən?',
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

    expect(find.byKey(const Key('home_module_banner')), findsOneWidget);
    expect(find.text('BÖLMƏ 1 · MAGİSTRATURA'), findsOneWidget);
    expect(find.text('İnformatika'), findsOneWidget);
    expect(find.text('0/20'), findsOneWidget);
    expect(find.bySemanticsLabel('Gündəlik hədəf: 0/20'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.byKey(const Key('home_avatar_profile_button')));
    await tester.pumpAndSettle();
    // A suggested friend may share the account owner's full name.
    expect(
        find.descendant(
            of: find.byType(AppBar), matching: find.text('Aysel Məmmədova')),
        findsOneWidget);
    final user = deps.authRepository.currentUser!;
    expect(user.dailyGoalQuestions, 20);
    expect(user.diagnosticScorePercent, 100);
    expect(find.text('${user.xpPoints} XP'), findsOneWidget);

    expect(find.text('Hesabdan çıx'), findsNothing);
    expect(find.text('Tünd tema'), findsNothing);
    await tester.tap(find.byTooltip('Ayarlar'));
    await tester.pumpAndSettle();
    expect(find.text('Ayarlar'), findsOneWidget);
    await tester.ensureVisible(find.text('Hesabdan çıx'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hesabdan çıx'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Çıx'));
    await tester.pumpAndSettle();

    expect(find.text('HazırOl'), findsOneWidget);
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
    await tester.pumpWidget(HazirolApp(dependencies: deps));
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
    final checkCenter = tester.getCenter(find.text('NÖVBƏTİ'));
    await tester.tap(find.text('NÖVBƏTİ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // Tactile press holds the button down ~4px before springing back.
    expect(tester.getCenter(find.text('NÖVBƏTİ')).dy,
        closeTo(checkCenter.dy, 5.0));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('NÖVBƏTİ')).dy, checkCenter.dy);
    expect(find.text('Düzgün cavab C'), findsOneWidget);
    expect(find.textContaining('variantıdır'), findsNothing);
    expect(find.byTooltip('Paylaş'), findsOneWidget);
    expect(find.byTooltip('Sualı bildir'), findsOneWidget);
    await tester.tap(find.byTooltip('İlk məşqdən çıx'));
    await tester.pumpAndSettle();
    expect(find.text('İlk məşqdən çıxmaq istəyirsən?'), findsOneWidget);
    await tap('Qal');
    expect(find.text('Düzgün cavab C'), findsOneWidget);
    await tap('NÖVBƏTİ');
    expect(find.text('2/3'), findsOneWidget);
    expect(find.textContaining('Yoxlama sualı'), findsNothing);
    expect(hint, findsNothing);
    for (final label in [
      'B',
      'NÖVBƏTİ',
      'NÖVBƏTİ',
      'E',
      'NÖVBƏTİ',
      'NƏTİCƏMƏ BAX'
    ]) {
      await tap(label);
    }
    expect(find.byType(ResultReveal), findsOneWidget);
    await tap('NÖVBƏTİ');
    expect(find.text('+50'), findsOneWidget);
    expect(find.textContaining('İlk məşq üçün tövsiyəm'), findsNothing);
    expect(find.text('Bu mövzuda bir sual həll et'), findsNothing);
    expect(find.text('Magistratura • 2/3 düzgün cavab'), findsOneWidget);
    await tap('İzi ilə təkrar');
    expect(find.text('Sual 1'), findsOneWidget);
    expect(find.text('Sual 2'), findsNothing);
    expect(
        find.text('Sənin cavabın: A) 36', findRichText: true), findsOneWidget);
    expect(
        find.text('Düzgün cavab: C) 48', findRichText: true), findsOneWidget);
    expect(find.textContaining('35 + 13 = 48'), findsOneWidget);
    await tap('DAVAM ET');
    await tap('İNDİ YOX');
    expect(find.text('10 sual/gün'), findsOneWidget);
  });

  testWidgets('existing user login, forgot password, and social sign-in',
      (tester) async {
    final store = MemoryKeyValueStore();
    final deps = _buildTestDeps(store);

    await tester.pumpWidget(
      HazirolApp(dependencies: deps),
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

    expect(find.byKey(const Key('home_module_banner')), findsOneWidget);
    expect(find.text('İnformatika'), findsOneWidget);
  });

  testWidgets(
      'login screen validates, toggles password visibility, opens legal URLs, and logs in',
      (tester) async {
    final store = MemoryKeyValueStore();
    final deps = _buildTestDeps(store);
    await deps.themeController.setMode(ThemeMode.dark);

    await tester.pumpWidget(
      HazirolApp(dependencies: deps),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('ARTIQ HESABIM VAR'));
    await tester.pumpAndSettle();

    // Tapping disabled DAXİL OL does not sign in.
    await tester.tap(find.text('DAXİL OL'));
    await tester.pumpAndSettle();
    expect(deps.authRepository.isAuthenticated, isFalse);

    final urls = recordLaunchedUrls(tester);
    await tester.ensureVisible(find.textContaining('İstifadə qaydaları'));
    await tester.tapOnText(find.textRange.ofSubstring('İstifadə qaydaları'));
    await tester.pumpAndSettle();
    expect(urls.single, 'https://hazirol.az/terms-and-conditions');
    urls.clear();

    await tester.tapOnText(find.textRange.ofSubstring('Məxfilik siyasəti'));
    await tester.pumpAndSettle();
    expect(urls.single, 'https://hazirol.az/privacy-policy');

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

    expect(find.byKey(const Key('home_module_banner')), findsOneWidget);
    expect(find.text('İnformatika'), findsOneWidget);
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
          theme: AppTheme.dark(),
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
          theme: AppTheme.dark(),
          home: const OnboardingFlowScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(MockSeedData.tracks.single.id, 'track_mag');
    expect(find.text('Magistratura'), findsOneWidget);
    for (final title in [
      'Tezliklə',
      'Sürücülük vəsiqəsi',
      'Dövlət qulluğu',
      'Şahmat'
    ]) {
      expect(find.text(title), findsNothing);
    }
    await tester.tap(find.text('DAVAM ET'));
    await tester.pumpAndSettle();
    expect(find.text('Hazırlığın hansı mərhələsindəsən?'), findsOneWidget);
    final flow = OnboardingController();
    addTearDown(flow.dispose);
    expect(flow.selectedTrack?.id, 'track_mag');
    expect(flow.goBack(), isFalse);
  });
}
