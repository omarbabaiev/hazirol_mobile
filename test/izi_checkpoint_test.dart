import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/features/quiz/widgets/izi_checkpoint.dart';

void main() {
  test('Checkpoints only between questions, each with a distinct cue', () {
    expect([
      for (int i = 1; i <= 30; i++)
        if (QuizCheckpoint.at(i, 1) != null) i
    ], [
      5,
      10,
      20
    ]);
    expect(QuizCheckpoint.at(5, 0), isNull);
    expect(
        QuizCheckpoint.values.map((s) => s.sound.path).toSet(), hasLength(3));
  });
  for (final server in [true, false]) {
    testWidgets('Quiz checkpoint on narrow screen, server=$server',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
          theme: server ? AppTheme.dark() : AppTheme.dark(),
          home: MediaQuery(
              data: MediaQueryData(
                  size: const Size(320, 568),
                  disableAnimations: server,
                  textScaler: const TextScaler.linear(1.3)),
              child: IziCheckpoint(
                  step: QuizCheckpoint.ten,
                  energy: server ? 0 : 2,
                  serverGraded: server))));
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('Növbəti'), server ? findsOneWidget : findsNothing);
      await tester.pump(const Duration(milliseconds: 900));
      expect(
          find.text(server ? '10 sual' : '10 düzgün cavab!'), findsOneWidget);
      expect(find.text('+2 enerji'), server ? findsNothing : findsOneWidget);
      expect(find.text('Növbəti'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
