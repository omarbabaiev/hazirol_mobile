import 'package:flutter/services.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/features/energy/energy_controller.dart';
import 'package:hazirol_mobile/features/feed/feed_screen.dart';
import 'package:hazirol_mobile/features/rewards/demo/reward_demo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/app/hazirol_app.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/rewards/rewards_screen.dart';

void main() {
  testWidgets(
      'authenticated MVP flow: Subjects -> Topics -> Quiz (A–E) -> Result -> Review & Theme toggle',
      (tester) async {
    final store = MemoryKeyValueStore();
    final authRepository = MockAuthRepository(store: store);
    await authRepository.signInWithGoogle();
    final progressRepository =
        LocalProgressRepository(store: store, auth: authRepository);
    final catalogRepository = MockCatalogRepository(
      progressRepository: progressRepository,
    );
    final quizRepository = MockQuizRepository();
    final themeController = ThemeController(store: store);
    final energy = EnergyController(store, auth: authRepository);
    await energy.refillFull();

    final rewards = LocalRewardRepository(
        store: store, auth: authRepository, catalog: catalogRepository);
    await tester.pumpWidget(
      HazirolApp(
        dependencies: AppDependencies(
          rewards: rewards,
          authRepository: authRepository,
          catalogRepository: catalogRepository,
          quizRepository: quizRepository,
          progressRepository: progressRepository,
          themeController: themeController,
          energyController: energy,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Theme toggle is removed from the top bar; Energy badge is shown instead.
    expect(find.byKey(const Key('theme_toggle_button')), findsNothing);
    expect(find.byKey(const Key('top_bar_energy_button')), findsOneWidget);
    expect(themeController.mode, ThemeMode.dark);

    final chest = find.byKey(const Key('streak_entry'));
    await tester.tap(chest);
    await tester.pumpAndSettle();
    expect(find.text('Balansım'), findsOneWidget);
    await tester.tap(find.text('Pulsuz qazan'));
    await tester.pumpAndSettle();
    expect(find.text('Gündəlik sandıq'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final xpBefore = authRepository.currentUser!.xpPoints;
    await tester.longPress(chest);
    await tester.pumpAndSettle();
    Future<void> claimChest() async {
      final press = await tester
          .startGesture(tester.getCenter(find.text('Almaq üçün basıb saxla')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await press.up();
      await tester.pumpAndSettle();
    }

    await claimChest();
    expect(authRepository.currentUser!.xpPoints, xpBefore);
    expect(
        find.descendant(of: chest, matching: find.text('10')), findsOneWidget);
    await tester.longPress(chest);
    await tester.pumpAndSettle();
    expect(find.text('Bugünkü mükafatı almısan'), findsOneWidget);
    expect(find.text('Balans: 10 almaz'), findsNothing);
    await tester.tap(find.text('Davam et'));
    await tester.pumpAndSettle();

    // 2. Home screen displays Duo-style sticky banner and all three Magistratura units.
    expect(find.byKey(const Key('home_module_banner')), findsOneWidget);
    expect(find.text('İnformatika'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('İngilis dili'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Azərbaycan dili'), findsNothing);
    expect(find.text('İngilis dili'), findsOneWidget);

    // 3. Open Məntiq topics learning path via unit section divider.
    final logicDivider = find.descendant(
      of: find.byType(CustomScrollView).first,
      matching: find.text('Məntiq'),
    );
    await tester.scrollUntilVisible(
      logicDivider,
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(logicDivider, findsOneWidget);
    await tester.ensureVisible(logicDivider);
    await tester.pumpAndSettle();
    await tester.tap(logicDivider);
    await tester.pumpAndSettle();

    expect(find.text('Ədədi ardıcıllıqlar'), findsOneWidget);
    expect(find.text('Məntiqi nəticə və Şifrələr'), findsOneWidget);

    // 4. Tap first topic node and start quiz from the anchored preview.
    await tester.tap(find.text('Ədədi ardıcıllıqlar'));
    await tester.pumpAndSettle();

    expect(find.text('BAŞLA: +50 XP'), findsOneWidget);
    expect(find.byKey(const Key('lesson_preview')), findsOneWidget);
    await tester.tap(find.text('BAŞLA: +50 XP'));
    await tester.pumpAndSettle();

    // 5. Answer all 5 questions (A–E visible, selecting 'C' gives 3/5 = 60% = 1 star).
    for (var i = 0; i < 5; i++) {
      expect(find.text('${i + 1}/5'), findsOneWidget);
      expect(find.text('E'), findsOneWidget);
      await tester.ensureVisible(find.text('C'));
      await tester.tap(find.text('C'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('NÖVBƏTİ'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('DAVAM ET'));
      await tester.pumpAndSettle();
    }

    // Correct the two recycled prompts before viewing the first-pass score.
    for (final option in ['B', 'E']) {
      expect(find.text('Səhv təkrarı'), findsOneWidget);
      await tester.ensureVisible(find.text(option));
      await tester.tap(find.text(option));
      await tester.pumpAndSettle();
      await tester.tap(find.text('NÖVBƏTİ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(option == 'E' ? 'NƏTİCƏYƏ BAX' : 'DAVAM ET'));
      await tester.pumpAndSettle();
    }
    // Complete each automatic achievement before inspecting the result.
    Future<void> finishHighlights() async {
      for (var i = 0;
          i < 20 && find.text('NÖVBƏTİ').evaluate().isNotEmpty;
          i++) {
        await tester.tap(find.text('NÖVBƏTİ'));
        await tester.pumpAndSettle();
      }
      for (var i = 0;
          i < 20 && find.text('Növbəti').evaluate().isNotEmpty;
          i++) {
        await tester.tap(find.text('Növbəti'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Keç'));
    }

    await finishHighlights();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // 6. Verify QuizResultScreen shows 60% score and 1-star warm feedback.
    expect(find.text('60%'), findsOneWidget);
    expect(find.text('Yaxşı başlanğıc!'), findsOneWidget);
    expect(find.byKey(const ValueKey(RewardMotion.level)), findsNothing);

    // The result has an active confetti ticker. Advance the XP tween
    // and route transitions without waiting for all particles to settle.
    await tester.pump(const Duration(milliseconds: 1100));
    expect(find.text('+30 XP'), findsOneWidget);
    await tester.ensureVisible(find.text('İlk test'));
    await tester.pump();
    await tester.tap(find.text('İlk test'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Nəticəni paylaş'), findsOneWidget);
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // 7. Open QuizReviewScreen and filter wrong answers (2 wrong in log_t1_q1).
    await tester.ensureVisible(find.text('İzi ilə təkrar'));
    await tester.tap(find.text('İzi ilə təkrar'));
    await tester.pumpAndSettle();

    expect(find.text('Sual təhlili'), findsOneWidget);
    expect(find.byKey(const ValueKey('izi_review')), findsOneWidget);
    expect(find.text('Hamısı (5)'), findsOneWidget);
    expect(find.text('Səhvlərim (2)'), findsOneWidget);

    // Incorrect answers should already be visible without another tap.
    expect(
      find.text('Sənin cavabın: C) 30', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.text('Düzgün cavab: B) 25', findRichText: true),
      findsOneWidget,
    );
    expect(find.textContaining('Azalma 5-5 artır'), findsOneWidget);

    // 8. Navigate back to TopicsScreen and verify persisted score badge.
    await tester.tap(find.byTooltip('Geri'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.ensureVisible(find.text('Mövzulara qayıt'));
    await tester.tap(find.text('Mövzulara qayıt'));
    await tester.pumpAndSettle();

    // A single lesson advances the ring but does not unlock the next node.
    expect(find.text('1/3 test keçildi'), findsOneWidget);

    // Beat the saved record, then match it on a retry.
    await tester.tap(find.text('Ədədi ardıcıllıqlar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Bütün testlər'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Sıraları tamamla'));
    await tester.tap(find.text('Sıraları tamamla'));
    await tester.pumpAndSettle();
    final questions = await quizRepository.getQuestions('log_t1_q1');
    expect(questions, hasLength(5));
    for (final improved in [true, false]) {
      final start = find.text(improved ? 'Yenidən başla' : 'Yenidən işlə');
      await tester.ensureVisible(start);
      await tester.tap(start);
      await tester.pumpAndSettle();
      for (var index = 0; index < questions.length; index++) {
        final q = questions.singleWhere((item) =>
            find.byKey(ValueKey<String>(item.id)).evaluate().isNotEmpty);
        final option = find.text(q.correctOptionId);
        await tester.ensureVisible(option);
        await tester.tap(option);
        await tester.pumpAndSettle();
        await tester.tap(find.text('NÖVBƏTİ'));
        await tester.pumpAndSettle();
        await tester.tap(find
            .text(index == questions.length - 1 ? 'NƏTİCƏYƏ BAX' : 'DAVAM ET'));
        await tester.pumpAndSettle();
      }
      await finishHighlights();
      await tester.pumpAndSettle();
      if (improved) {
        // The tenth original answer earns the goal chest and its XP boost.
        expect(rewards.state.goalClaimed, isFalse);
        await claimChest();
        expect(rewards.state.goalClaimed, isTrue);
        expect(rewards.state.balance, 20);
      }
      expect(find.text('100%'), findsOneWidget);
      expect(find.byKey(const ValueKey('perfect_quiz')), findsOneWidget);
      if (!improved) {
        expect(
            find.byKey(const ValueKey(RewardMotion.comboFive)), findsOneWidget);
      }
      expect(find.byKey(const ValueKey(RewardMotion.level)),
          improved ? findsOneWidget : findsNothing);
    }
  });

  testWidgets(
      'AppShell scales from 1 destination (MVP) to multi-tab navigation',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: AppShell(
          destinations: [
            AppDestination(
              id: 'subjects',
              label: 'Fənlər',
              icon: Icons.book_outlined,
              activeIcon: Icons.book,
              builder: (_) => const Scaffold(body: Text('Fənlər ekranı')),
            ),
          ],
        ),
      ),
    );
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Fənlər ekranı'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: AppShell(
          destinations: [
            AppDestination(
              id: 'subjects',
              label: 'Fənlər',
              icon: Icons.book_outlined,
              activeIcon: Icons.book,
              builder: (_) => const Scaffold(body: Text('Fənlər ekranı')),
            ),
            AppDestination(
              id: 'profile',
              label: 'Profil',
              icon: Icons.person_outline,
              activeIcon: Icons.person,
              builder: (_) => const Scaffold(body: Text('Profil ekranı')),
            ),
          ],
        ),
      ),
    );
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byKey(const Key('nav_tab_subjects')), findsOneWidget);
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Profil ekranı'), findsOneWidget);
  });

  testWidgets(
      'Duolingo home navigation shows pinned track/metrics bar, sticky module banner, and Sandıq badge tab',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 720);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = MemoryKeyValueStore();
    final authRepository = MockAuthRepository(store: store);
    await authRepository.signInWithGoogle();
    final progressRepository =
        LocalProgressRepository(store: store, auth: authRepository);
    final catalogRepository = MockCatalogRepository(
      progressRepository: progressRepository,
    );

    await tester.pumpWidget(
      HazirolApp(
        dependencies: AppDependencies(
          rewardDemoBuilder: (_) => const RewardDemo(),
          rewards: LocalRewardRepository(
              store: store, auth: authRepository, catalog: catalogRepository),
          authRepository: authRepository,
          catalogRepository: catalogRepository,
          quizRepository: MockQuizRepository(),
          progressRepository: progressRepository,
          themeController: ThemeController(store: store),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('course_menu_button')), findsOneWidget);
    expect(find.byKey(const Key('home_module_banner')), findsOneWidget);
    expect(find.byKey(const Key('nav_tab_subjects')), findsOneWidget);
    expect(find.byKey(const Key('nav_tab_rewards')), findsOneWidget);
    expect(find.byKey(const Key('nav_tab_leaderboard')), findsOneWidget);
    expect(find.byKey(const Key('nav_tab_feed')), findsOneWidget);
    expect(find.byKey(const Key('nav_tab_more')), findsOneWidget);

    final initialXp = authRepository.currentUser!.xpPoints;
    await tester.tap(find.byTooltip('Lent'));
    await tester.pumpAndSettle();
    expect(
        find.descendant(
            of: find.byType(FeedScreen), matching: find.text('Lent')),
        findsOneWidget);
    for (final text in ['5', 'Yoxla']) {
      await tester.ensureVisible(find.text(text));
      await tester.pumpAndSettle();
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }
    expect(find.text('+5 XP'), findsOneWidget);
    await tester.tap(find.byTooltip('Fənlər'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Lent'));
    await tester.pumpAndSettle();
    expect(find.text('+5 XP'), findsOneWidget);
    expect(authRepository.currentUser!.xpPoints, initialXp + 5);

    await tester.tap(find.byTooltip('Tapşırıqlar'));
    await tester.pumpAndSettle();
    expect(
        find.descendant(
            of: find.byType(RewardsScreen), matching: find.text('Tapşırıqlar')),
        findsOneWidget);

    await tester.tap(find.byTooltip('Fənlər'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Daha çox'));
    await tester.pumpAndSettle();
    expect(find.text('Mağaza'), findsOneWidget);
    expect(find.text('Bildirişlər'), findsNothing);
    expect(find.text('Ayarlar'), findsNothing);
    await tester.tapAt(const Offset(100, 140));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home_module_banner')), findsOneWidget);
    expect(find.text('Mağaza'), findsNothing);
    await tester.tap(find.byTooltip('Daha çox'));
    await tester.pumpAndSettle();
    await tester.drag(find.text('Mağaza'), const Offset(0, 160));
    await tester.pumpAndSettle();
    expect(find.text('Mağaza'), findsNothing);
    await tester.tap(find.byTooltip('Daha çox'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Lent'));
    await tester.pumpAndSettle();
    expect(find.text('Mağaza'), findsNothing);
    expect(
        find.descendant(
            of: find.byType(FeedScreen), matching: find.text('Lent')),
        findsOneWidget);
    await tester.tap(find.byTooltip('Daha çox'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mağaza'));
    await tester.pumpAndSettle();
    expect(find.text('İnventar'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Əlavə vaxt'), findsNothing);
    expect(find.text('İzi Plus'), findsNothing);
    expect(find.text('İpucu'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('+5 XP'), findsOneWidget);
    await tester.tap(find.byTooltip('Fənlər'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('nav_tab_profile')), findsNothing);
    await tester.tap(find.byKey(const Key('home_avatar_profile_button')));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Magistratura'), findsOneWidget);
    expect(find.text('Dəyiş'), findsNothing);
    expect(find.text('Hesabdan çıx'), findsNothing);
    expect(find.text('Tünd tema'), findsNothing);
    await tester.tap(find.byTooltip('Ayarlar'));
    await tester.pumpAndSettle();
    expect(find.text('Ayarlar'), findsOneWidget);
    await tester.ensureVisible(find.text('Mükafat demosu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mükafat demosu'));
    await tester.pumpAndSettle();
    expect(find.text('Tam ardıcıllığı izlə'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Mükafat demosu'), findsOneWidget);
    await tester.tap(find.byTooltip('Ayarları bağla'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Profili bağla'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home_module_banner')), findsOneWidget);
  });

  testWidgets(
      'QuizScreen prompts before exiting mid-attempt and supports multi-quiz picker',
      (tester) async {
    final store = MemoryKeyValueStore();
    final authRepository = MockAuthRepository(store: store);
    await authRepository.signInWithApple();
    final progressRepository =
        LocalProgressRepository(store: store, auth: authRepository);
    final catalogRepository = MockCatalogRepository(
      progressRepository: progressRepository,
    );
    final quizRepository = MockQuizRepository();
    final themeController = ThemeController(store: store);
    final energy = EnergyController(store, auth: authRepository);
    await energy.refillFull();

    await tester.pumpWidget(
      HazirolApp(
        dependencies: AppDependencies(
          rewards: LocalRewardRepository(
              store: store, auth: authRepository, catalog: catalogRepository),
          authRepository: authRepository,
          catalogRepository: catalogRepository,
          quizRepository: quizRepository,
          progressRepository: progressRepository,
          themeController: themeController,
          energyController: energy,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Say sistemləri'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Bütün testlər'));
    await tester.pumpAndSettle();
    expect(find.text('İkilik və onluq sistem'), findsOneWidget);
    expect(find.text('Səkkizlik və onaltılıq sistem'), findsOneWidget);

    await tester.tap(find.text('Səkkizlik və onaltılıq sistem'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Testə başla'));
    await tester.pumpAndSettle();

    // Answer one question before attempting to leave.
    await tester.ensureVisible(find.text('A'));
    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('NÖVBƏTİ'));
    await tester.pumpAndSettle();

    final effects = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    const channel = MethodChannel('hazirol/sounds');
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'play') effects.add(call.arguments as String);
      return null;
    });
    final enabled = Sfx.enabled.value;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    Sfx.enabled.value = true;
    addTearDown(() {
      Sfx.enabled.value = enabled;
      messenger.setMockMethodCallHandler(channel, null);
    });

    final bar = find.byType(ChunkyProgressBar);
    final progress = tester.widget<ChunkyProgressBar>(bar).value;
    final fill = find.byKey(const Key('quiz_exit_fill'));
    final close = find.byTooltip('Testdən çıx');
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('izi_pleading')), findsOneWidget);
    expect(find.textContaining('cavablar itəcək'), findsOneWidget);
    expect(
        tester.widget<Transform>(fill).transform.entry(1, 0), closeTo(1, .01));
    expect(effects, [Sfx.progressBreak.path]);

    await tester.tap(find.text('DAVAM ET').hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
        tester.widget<Transform>(fill).transform.entry(1, 0), closeTo(0, .01));
    await tester.pumpAndSettle();
    expect(effects, [Sfx.progressBreak.path, Sfx.progressRestore.path]);
    expect(tester.widget<ChunkyProgressBar>(bar).value, progress);
    expect(find.byKey(const ValueKey('feedback_banner')), findsOneWidget);
    expect(fill, findsNothing);

    // Dismiss mid-swing with sound off. A new sheet must still open normally.
    Sfx.enabled.value = false;
    await tester.tap(close);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 170));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(fill, findsNothing);
    expect(tester.widget<ChunkyProgressBar>(bar).value, progress);
    expect(effects, [Sfx.progressBreak.path, Sfx.progressRestore.path]);
    Sfx.enabled.value = true;

    await tester.tap(close);
    await tester.pumpAndSettle();
    await tester.tap(find.text('ÇIX'));
    await tester.pumpAndSettle();
    expect(effects.where((path) => path == Sfx.progressRestore.path),
        hasLength(1));
    expect(find.text('Say sistemləri'), findsOneWidget);
  });
}
