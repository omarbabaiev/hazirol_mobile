import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/features/rewards/demo/demo_session.dart';
import 'package:hazirol_mobile/features/rewards/demo/reward_demo.dart';

void main() {
  test('XP is per answer, including repeats and exact expiry', () {
    final run = DemoSession()..open(1, Chest.gold, Duration.zero);
    for (var i = 0; i < 10; i++) {
      run.answer(i, Duration(minutes: i + 9));
    }
    expect(run.earnedXp, 160);
    run.answer(1, const Duration(minutes: 19));
    expect(run.earnedXp, 162);
    run.open(2, Chest.epic, const Duration(minutes: 20));
    run.answer(2, const Duration(minutes: 21));
    expect(run.earnedXp, 166);
    expect(run.remaining(const Duration(minutes: 21)),
        const Duration(minutes: 14));
  });
  test('Stacked chests grant once per opening and reset between runs', () {
    final run = DemoSession()
      ..open(0, Chest.gold, Duration.zero)
      ..open(0, Chest.gold, const Duration(minutes: 1))
      ..open(1, Chest.epic, const Duration(minutes: 5));
    expect(run.diamonds, 150);
    expect(
        run.remaining(const Duration(minutes: 5)), const Duration(minutes: 25));
    expect(DemoSession().diamonds, 0);
    expect(DemoSession().bonusEnd, Duration.zero);
  });
  test('Level cutoffs, ordinary level, and only earned stages', () {
    for (final (xp, l) in [
      (499, 5),
      (500, 6),
      (699, 6),
      (700, 7),
      (1500, 11),
      (6500, 21),
      (26500, 41),
      (28500, 42)
    ]) {
      expect(DemoSession.level(xp), l);
    }
    final run = DemoSession(startXp: 400);
    expect(run.perfectTest().map((s) => s.chest), isNot(contains(Chest.gold)));
    expect(run.diamonds, 5);
    expect(DemoSession(startXp: 500).perfectTest().map((s) => s.scene),
        isNot(contains(Scene.level)));
  });

  Future<void> start(WidgetTester tester, {bool reduced = false}) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark(),
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: child!),
        home: const RewardDemo()));
    await tester.pumpAndSettle();
  }

  Future<void> play(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 2));
  }

  const hold = Key('hold-chest');
  Future<void> open(WidgetTester tester) async {
    final gesture = await tester
        .startGesture(tester.getCenter(find.text('Almaq üçün basıb saxla')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 950));
    await gesture.up();
    await tester.pump(const Duration(seconds: 2));
  }

  testWidgets('Full run on a small phone, cancelled hold and stacked rewards',
      (tester) async {
    await start(tester);
    await play(tester, 'Tam ardıcıllığı izlə');
    for (final _ in Scene.values.take(7)) {
      expect(find.byType(LinearProgressIndicator), findsNothing);
      await play(tester, 'Növbəti');
    }
    for (final kind in Chest.values.skip(1)) {
      expect(find.text('${kind.label} sandıq'), findsOneWidget);
      await tester.tap(find.byKey(hold));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Növbəti'), findsNothing);
      await open(tester);
      await play(tester, 'Növbəti');
    }
    expect(find.text('+375 almaz'), findsOneWidget);
    await play(tester, 'Növbəti');
    expect(find.text('×2 XP'), findsOneWidget);
    await play(tester, 'Keç');
    expect(find.text('Mükafat demosu'), findsOneWidget);
  });
  testWidgets('Wooden chest with reduced motion still requires a hold',
      (tester) async {
    await start(tester, reduced: true);
    await tester.scrollUntilVisible(find.text('Taxta sandıq'), 180);
    await tester.ensureVisible(find.text('Taxta sandıq'));
    await tester.pumpAndSettle();
    await play(tester, 'Taxta sandıq');
    expect(find.byKey(hold), findsOneWidget);
    await open(tester);
    expect(find.text('+10 almaz'), findsOneWidget);
    await play(tester, 'Növbəti');
    await play(tester, 'Keç');
    expect(find.text('Mükafat demosu'), findsOneWidget);
  });
  testWidgets('Combo animation leaves the next question actionable',
      (tester) async {
    await start(tester);
    for (final n in [5, 10]) {
      await tester.scrollUntilVisible(find.text('$n düzgün cavab'), 250);
      await tester.ensureVisible(find.text('$n düzgün cavab'));
      await tester.pumpAndSettle();
      await play(tester, '$n düzgün cavab');
      await tester.tap(find.text('${n + 2}'));
      await tester.pump();
      expect(find.text('Ardıcıl $n düzgün cavab!'), findsOneWidget);
      await tester.tap(find.text('${n + 3}'));
      await tester.pump();
      expect(find.text('${n + 2} + 2 = ?'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });
}
