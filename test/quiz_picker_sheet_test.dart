import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/data/models/topic.dart';
import 'package:hazirol_mobile/features/topics/widgets/quiz_picker_sheet.dart';

void main() {
  Topic buildTopic({bool includeLocked = false}) {
    return Topic(
      id: 'inf_t1',
      subjectId: 'sub_inf',
      title: 'Say sistemləri',
      subtitle: 'İkilik, səkkizlik və onaltılıq çevirmələr',
      ordinal: 1,
      quizzes: [
        const QuizSummary(
          id: 'inf_t1_q1',
          topicId: 'inf_t1',
          title: 'İkilik və onluq sistem',
          questionCount: 5,
          bestScorePercent: 80,
          earnedStars: 2,
        ),
        const QuizSummary(
          id: 'inf_t1_q2',
          topicId: 'inf_t1',
          title: 'Səkkizlik və onaltılıq sistem',
          questionCount: 5,
          bestScorePercent: 40,
          earnedStars: 0,
        ),
        QuizSummary(
          id: 'inf_t1/lesson/0',
          topicId: 'inf_t1',
          title: 'Sistemlər arasında çevirmələr',
          questionCount: 5,
          isAccessible: !includeLocked,
          denyReason:
              includeLocked ? 'Bu dərs hazırkı plana daxil deyil.' : null,
        ),
      ],
    );
  }

  Future<void> openPicker(WidgetTester tester, Topic topic,
      {ValueChanged<QuizSummary?>? onPicked}) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                final picked = await showQuizPickerSheet(
                  context: context,
                  topic: topic,
                  accent: AppPalette.dark.accentFor('informatics'),
                );
                onPicked?.call(picked);
              },
              child: const Text('OPEN'),
            ),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();
  }

  testWidgets('Shows lesson states and switches CTA on selection',
      (tester) async {
    QuizSummary? picked;
    await openPicker(tester, buildTopic(), onPicked: (quiz) => picked = quiz);
    expect(find.text('MÖVZU 1'), findsOneWidget);
    expect(find.text('Say sistemləri'), findsOneWidget);
    expect(find.text('1/3 test keçildi'), findsOneWidget);
    expect(find.text('2/9'), findsOneWidget);
    expect(find.text('Bilik yoxlaması'), findsNothing);
    expect(find.textContaining('Enerji sərf olunmur'), findsNothing);
    expect(find.text('80%'), findsOneWidget);
    expect(find.text('40%'), findsOneWidget);
    expect(find.text('Yenidən başla'), findsOneWidget);

    await tester.tap(find.text('Sistemlər arasında çevirmələr'));
    await tester.pumpAndSettle();
    expect(find.text('Testə başla'), findsOneWidget);

    await tester.tap(find.text('Testə başla'));
    await tester.pumpAndSettle();
    expect(picked?.id, 'inf_t1/lesson/0');
  });

  testWidgets('Handles narrow viewport, 2x text scale, and locked lesson state',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await openPicker(tester, buildTopic(includeLocked: true));
    expect(find.text('Bilik yoxlaması'), findsNothing);

    await tester.ensureVisible(find.text('Sistemlər arasında çevirmələr'));
    await tester.tap(find.text('Sistemlər arasında çevirmələr'));
    await tester.pumpAndSettle();
    expect(find.text('Bu dərs hazırkı plana daxil deyil.'), findsOneWidget);
    expect(find.text('Hazırkı plana daxil deyil'), findsOneWidget);
    expect(tester.widget<TactileButton>(find.byType(TactileButton)).onPressed,
        isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Expanding reward rules keeps the selected lesson and progress',
      (tester) async {
    QuizSummary? picked;
    final topic = buildTopic();
    await openPicker(tester, topic, onPicked: (quiz) => picked = quiz);
    await tester.tap(find.text(topic.quizzes.first.title));
    await tester.pumpAndSettle();
    final toggle = find.text('XP və ulduzlar');
    expect(find.textContaining('10 XP'), findsNothing);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.textContaining('10 XP'), findsOneWidget);
    for (final threshold in ['50%', '70%', '90%']) {
      expect(find.text(threshold), findsOneWidget);
    }
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.textContaining('10 XP'), findsNothing);
    expect(
        tester.widget<ChunkyProgressBar>(find.byType(ChunkyProgressBar)).value,
        1 / 3);
    await tester.tap(find.text('Yenidən başla'));
    await tester.pumpAndSettle();
    expect(picked, topic.quizzes.first);
  });

  testWidgets('An empty topic can be closed without a lesson or progress',
      (tester) async {
    await openPicker(
        tester,
        const Topic(
          id: 'empty',
          subjectId: 'sub_inf',
          title: 'Say sistemləri',
          subtitle: '',
          ordinal: 1,
          quizzes: [],
        ));
    expect(
        find.text('Bu mövzu üçün hələ dərs əlavə edilməyib.'), findsOneWidget);
    expect(find.byType(ChunkyProgressBar), findsNothing);
    expect(find.text('XP və ulduzlar'), findsNothing);
    await tester.tap(find.text('Bağla'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
  });
}
