import 'dart:ui' show Tristate;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/app/hazirol_app.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';

Future<AppDependencies> _dependencies(ThemeMode mode) async {
  final store = MemoryKeyValueStore();
  final auth = MockAuthRepository(store: store);
  await auth.signInWithGoogle();
  final progress = LocalProgressRepository(store: store, auth: auth);
  final catalog = MockCatalogRepository(progressRepository: progress);
  final theme = ThemeController(store: store);
  await theme.setMode(mode);
  final dependencies = AppDependencies(
    rewards: LocalRewardRepository(store: store, auth: auth, catalog: catalog),
    authRepository: auth,
    catalogRepository: catalog,
    quizRepository: MockQuizRepository(),
    progressRepository: progress,
    themeController: theme,
  );
  // Keep the low-energy dialog out of the question accessibility flow.
  await dependencies.energy.refillFull();
  return dependencies;
}

void _checkContrast(WidgetTester tester, String label, Color background) {
  final paragraph = tester.renderObject<RenderParagraph>(
    find.descendant(of: find.text(label), matching: find.byType(RichText)),
  );
  final text = Color.alphaBlend(paragraph.text.style!.color!, background);
  final levels = [text.computeLuminance(), background.computeLuminance()]
    ..sort();
  expect((levels.last + .05) / (levels.first + .05), greaterThanOrEqualTo(4.5),
      reason: label);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader('IziRounded');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/IziRounded-$weight.ttf'));
    }
    await font.load();
  });

  for (final (scale, mode) in [
    (1.0, ThemeMode.light),
    (1.5, ThemeMode.dark),
    (2.0, ThemeMode.light)
  ]) {
    testWidgets(
        'Quiz actions and question transitions at 320×640, $scale×, $mode',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 16);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      Future<void> tap(String label) async {
        final target = find.text(label).hitTestable();
        expect(target, findsOneWidget, reason: label);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tester
          .pumpWidget(HazirolApp(dependencies: await _dependencies(mode)));
      await tester.pumpAndSettle();
      await tap('Say sistemləri');
      await tap('BAŞLA: +50 XP');
      const palette = AppPalette.dark;
      _checkContrast(tester, 'İpucu (0)', palette.primaryTint);
      _checkContrast(tester, 'SAY SİSTEMLƏRİ', palette.canvas);
      final topic = find.text('SAY SİSTEMLƏRİ');
      final firstPrompt = find.textContaining('13 onluq');
      final hint = find.text('İpucu (0)');
      expect(tester.getBottomLeft(topic).dy,
          lessThan(tester.getTopLeft(firstPrompt).dy));
      expect(tester.getBottomLeft(firstPrompt).dy,
          lessThan(tester.getTopLeft(hint).dy));
      expect(tester.getBottomLeft(hint).dy,
          lessThan(tester.getTopLeft(find.text('A')).dy));

      await tester.dragFrom(const Offset(155, 385), const Offset(0, -600));
      await tester.pumpAndSettle();
      final y = tester.getTopLeft(find.text('E')).dy;
      await tap('E');
      expect(
          tester.getSemantics(find.text('E')).flagsCollection.isSelected ==
              Tristate.isTrue,
          isTrue);
      await tap('D');
      expect(tester.getTopLeft(find.text('E')).dy, closeTo(y, 1));
      expect(
          tester.getSemantics(find.text('E')).flagsCollection.isSelected ==
              Tristate.isTrue,
          isFalse);
      final choice = tester.getSemantics(find.text('D'));
      expect(choice.flagsCollection.isSelected == Tristate.isTrue, isTrue);
      expect(choice.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
      expect(find.bySemanticsLabel('NÖVBƏTİ'), findsOneWidget);
      await tap('NÖVBƏTİ');
      final graded = tester.getSemantics(find.text('D'));
      expect(graded.flagsCollection.isSelected == Tristate.isTrue, isTrue);
      expect(graded.value, 'Səhv cavab');
      expect(find.bySemanticsLabel('DAVAM ET'), findsOneWidget);
      await tap('DAVAM ET');
      final prompt = find.textContaining('10110');
      expect(prompt.hitTestable(), findsOneWidget);
      final bar = find.byWidgetPredicate(
          (widget) => widget is ChunkyProgressBar && widget.label == '2/5');
      expect(tester.getCenter(find.text('2/5')),
          offsetMoreOrLessEquals(tester.getCenter(bar)));
      expect(tester.getTopLeft(prompt).dy,
          greaterThan(tester.getBottomLeft(bar).dy));

      await tester.tap(find.byTooltip('Testdən çıx'));
      await tester.pumpAndSettle();
      final sheet = find.byKey(const ValueKey('quiz_exit_sheet'));
      expect(sheet, findsOneWidget);
      if (scale == 1) {
        await tester.drag(sheet, const Offset(0, 380));
      } else if (scale == 1.5) {
        await tester.tapAt(const Offset(24, 40));
      } else {
        await tester.ensureVisible(find.text('DAVAM ET'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('DAVAM ET').hitTestable());
      }
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(prompt.hitTestable(), findsOneWidget);

      if (scale == 2) {
        // Only the first question needs a retry. A second miss repeats its ID.
        for (final answer in ['C', 'A', 'C', 'B', 'E']) {
          await tester.ensureVisible(find.text(answer));
          await tester.pumpAndSettle();
          await tap(answer);
          await tap('NÖVBƏTİ');
          await tap('DAVAM ET');
        }
        expect(find.text('Səhv təkrarı').hitTestable(), findsOneWidget);
        expect(find.textContaining('13 onluq').hitTestable(), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox());
    });
  }
}
