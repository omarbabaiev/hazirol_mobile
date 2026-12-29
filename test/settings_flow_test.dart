import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/models/study_preferences.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/profile/more_screens.dart';
import 'package:hazirol_mobile/features/subjects/subjects_controller.dart';

Future<AppDependencies> settingsDeps() async {
  final store = MemoryKeyValueStore();
  final auth = MockAuthRepository(store: store);
  await auth.signInWithGoogle();
  await auth.updateProfile(
      name: 'Aysel', surname: 'Məmmədova', username: 'aysel_m');
  final progress = LocalProgressRepository(store: store, auth: auth);
  final catalog = MockCatalogRepository(progressRepository: progress);
  return AppDependencies(
      authRepository: auth,
      catalogRepository: catalog,
      progressRepository: progress,
      rewards:
          LocalRewardRepository(store: store, auth: auth, catalog: catalog),
      quizRepository: MockQuizRepository(),
      themeController: ThemeController(store: store),
      highlightStore: store);
}

Future<void> tapItem(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  Future<AppDependencies> mount(WidgetTester tester,
      {bool large = false}) async {
    final deps = await settingsDeps();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
            theme: large ? AppTheme.dark() : AppTheme.dark(),
            home: const PreferencesScreen(),
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(large ? 2 : 1)),
                child: child!))));
    await tester.pumpAndSettle();
    return deps;
  }

  testWidgets('Remove, cancel and restore a subject on the active path',
      (tester) async {
    final deps = await mount(tester);
    final controller = SubjectsController(
        catalogRepository: deps.catalogRepository,
        progressRepository: deps.progressRepository,
        authRepository: deps.authRepository,
        preferences: deps.studyPreferences);
    addTearDown(controller.dispose);
    await controller.load();
    final all = controller.subjects.map((s) => s.name).toList();
    await tapItem(tester, find.text('Kurslar'));
    final remove = find.byTooltip('Məntiq siyahıdan çıxar');
    await tapItem(tester, remove);
    await tapItem(tester, find.byTooltip('Ləğv et'));
    expect(controller.subjects.map((s) => s.name), all);
    await tapItem(tester, remove);
    await tapItem(tester, find.text('Siyahıdan çıxar'));
    expect(controller.subjects.map((s) => s.name), isNot(contains('Məntiq')));
    expect(await deps.catalogRepository.getSubjects(), hasLength(all.length));
    await tapItem(tester, find.byTooltip('İnformatika siyahıdan çıxar'));
    await tapItem(tester, find.text('Siyahıdan çıxar'));
    expect(find.byTooltip('İngilis dili siyahıdan çıxar'), findsNothing);
    await tapItem(tester, find.byTooltip('Məntiq əlavə et'));
    await tapItem(tester, find.byTooltip('İnformatika əlavə et'));
    expect(controller.subjects.map((s) => s.name), all);
  });

  testWidgets('Profile fields persist, account deletion can be cancelled',
      (tester) async {
    final deps = await mount(tester);
    await tapItem(tester, find.text('Profil'));
    await tester.enterText(find.byType(TextFormField).first, 'Leyla');
    await tester.enterText(find.byType(TextFormField).last, 'leyla_m');
    await tester.pumpAndSettle();
    await tapItem(tester, find.text('Yadda saxla'));
    final restored = MockAuthRepository(store: deps.profileStore);
    expect(restored.currentUser!.name, 'Leyla');
    expect(restored.currentUser!.username, 'leyla_m');
    await tapItem(tester, find.text('Yerli hesabı sil'));
    expect(find.byTooltip('Ləğv et').hitTestable(), findsOneWidget);
    await tapItem(tester, find.byTooltip('Ləğv et'));
    expect(find.text('Hesabı sil'), findsNothing);
    expect(deps.authRepository.currentUser!.name, 'Leyla');
  });

  testWidgets('Learning and notification options follow the account',
      (tester) async {
    final deps = await mount(tester);
    await tapItem(tester, find.text('Parametrlər'));
    await tapItem(tester, find.text('İzi ilə motivasiya fasilələri'));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapItem(tester, find.text('Bildirişlər'));
    await tapItem(tester, find.text('Bütün bildirişlər'));
    await tapItem(tester, find.text('Reytinq'));
    expect(deps.studyPreferences.enabled(StudyOption.rankings), isFalse);
    await tapItem(tester, find.text('Bütün bildirişlər'));
    expect(deps.authRepository.currentUser!.remindersEnabled, isTrue);
    for (final option in StudyPreferences.notificationOptions) {
      expect(deps.studyPreferences.enabled(option), isTrue);
    }
    await tapItem(tester, find.text('Reytinq'));
    await tapItem(tester, find.text('Gündəlik xatırlatmalar'));
    expect(deps.authRepository.currentUser!.remindersEnabled, isFalse);
    await tapItem(tester, find.text('Həftəlik hesabat'));
    expect(find.text('Bütün bildirişlər'), findsOneWidget);
    final prefs = StudyPreferences(deps.profileStore, deps.authRepository);
    expect(prefs.enabled(StudyOption.checkpoints), isFalse);
    expect(prefs.enabled(StudyOption.rankings), isFalse);
    await deps.authRepository.signInWithApple();
    await tester.pumpAndSettle();
    expect(prefs.enabled(StudyOption.checkpoints), isTrue);
    expect(prefs.enabled(StudyOption.rankings), isTrue);
    prefs.dispose();
  });

  testWidgets('Light settings and confirmation fit at twice the text size',
      (tester) async {
    await mount(tester, large: true);
    for (final page in ['Parametrlər', 'Bildirişlər', 'Profil', 'Kurslar']) {
      await tapItem(tester, find.text(page));
      if (page == 'Kurslar') {
        await tapItem(tester, find.byTooltip('Məntiq siyahıdan çıxar'));
        await tapItem(tester, find.byTooltip('Ləğv et'));
      }
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
