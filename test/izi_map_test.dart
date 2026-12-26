import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/data/models/topic.dart';
import 'package:hazirol_mobile/features/topics/widgets/duo_path_decor.dart';
import 'package:hazirol_mobile/features/topics/widgets/quiz_picker_sheet.dart';
import 'package:hazirol_mobile/features/topics/widgets/topic_path_node.dart';

void main() {
  testWidgets('Map poses face the lesson from outside its tap area',
      (tester) async {
    for (final (step, mood, pose) in [
      (1, MascotMood.happy, 'wave'),
      (4, MascotMood.reading, 'read'),
      (7, MascotMood.sleeping, 'sleep'),
      (10, MascotMood.celebrating, 'star'),
    ]) {
      final x = duoCurveAlignment(step);
      const label = Key('lesson');
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark(),
        home: Center(
            child: SizedBox(
          width: 272,
          child: Stack(children: [
            DuoSideMascot(
              mood: mood,
              earnedStars: step % 4,
              accent: AppPalette.dark.accentFor('logic'),
              pathAlignment: x,
              muted: pose == 'sleep',
            ),
            Align(
                alignment: Alignment(x, 0),
                child: const SizedBox(
                  key: label,
                  width: DuoSideMascot.topicLabelWidth,
                  height: 100,
                )),
          ]),
        )),
      ));
      await tester.pumpAndSettle();
      expect(find.image(AssetImage('assets/images/izi_map_$pose.png')),
          findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsNWidgets(3));
      final earned = tester
          .widgetList<Icon>(find.byIcon(Icons.star_rounded))
          .where((icon) => icon.color == const Color(0xFFFFC52E));
      expect(earned, hasLength(pose == 'sleep' ? 0 : step % 4));
      final fox = tester.getRect(find.byType(Image));
      final lesson = tester.getRect(find.byKey(label));
      expect(fox.overlaps(lesson), isFalse);
      expect(fox.center.dx > lesson.center.dx, x <= 0);
      await tester.tap(find.byType(HazirolMascot));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
      'TopicPathNode mutes side mascot when sequentially locked and lights it up when unlocked',
      (tester) async {
    Widget node({required bool isLocked, int earnedStars = 0}) => MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: SizedBox(
              width: 390,
              child: TopicPathNode(
                topic: Topic(
                  id: 't2',
                  subjectId: 'sub_inf',
                  title: 'Alqoritmlər',
                  subtitle: 'Əsas anlayışlar',
                  ordinal: 2,
                  quizzes: const [],
                  status: isLocked ? TopicStatus.open : TopicStatus.completed,
                  earnedStars: earnedStars,
                ),
                index: 1,
                accent: AppPalette.dark.accentFor('informatics'),
                isActive: !isLocked,
                isLocked: isLocked,
                showLockedTooltip: false,
                showSideMascot: true,
                onTap: (_) {},
              ),
            ),
          ),
        );

    await tester.pumpWidget(node(isLocked: true));
    await tester.pumpAndSettle();
    expect(tester.widget<DuoSideMascot>(find.byType(DuoSideMascot)).muted,
        isTrue);
    expect(
      find.descendant(
        of: find.byType(DuoSideMascot),
        matching: find.byType(ColorFiltered),
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(node(isLocked: false, earnedStars: 2));
    await tester.pumpAndSettle();
    expect(tester.widget<DuoSideMascot>(find.byType(DuoSideMascot)).muted,
        isFalse);
    expect(
      find.descendant(
        of: find.byType(DuoSideMascot),
        matching: find.byType(ColorFiltered),
      ),
      findsNothing,
    );
  });

  testWidgets(
      'TopicPathNode ring matches exact quiz count and lights up passed segments including completion',
      (tester) async {
    Topic buildTopic(int total, int passed, {TopicStatus? status}) => Topic(
          id: 'log_t1',
          subjectId: 'sub_log',
          title: 'Ədədi ardıcıllıqlar',
          subtitle: 'Test',
          ordinal: 1,
          status: status ??
              (total > 0 && passed >= total
                  ? TopicStatus.completed
                  : passed > 0
                      ? TopicStatus.inProgress
                      : TopicStatus.open),
          quizzes: [
            for (var i = 0; i < total; i++)
              QuizSummary(
                id: 'q_$i',
                topicId: 'log_t1',
                title: 'Test ${i + 1}',
                questionCount: 5,
                earnedStars: i < passed ? 2 : 0,
              ),
          ],
        );

    TopicProgressRingPainter? ringPainter() {
      for (final widget in tester.widgetList<CustomPaint>(find.byType(CustomPaint))) {
        if (widget.painter is TopicProgressRingPainter) {
          return widget.painter! as TopicProgressRingPainter;
        }
      }
      return null;
    }

    Future<void> pumpNode(Topic topic,
        {bool isActive = true, bool isLocked = false}) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: Center(
            child: TopicPathNode(
              topic: topic,
              index: 0,
              accent: AppPalette.dark.accentFor('logic'),
              isActive: isActive,
              isLocked: isLocked,
              showLockedTooltip: false,
              onTap: (_) {},
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
    }

    // 0 quizzes -> no ring
    await pumpNode(buildTopic(0, 0));
    expect(ringPainter(), isNull);

    // 1, 2, 3, 4, 6 quizzes -> exact segment count & lit count
    for (final (total, passed) in [(1, 0), (1, 1), (2, 1), (3, 2), (4, 1), (6, 4), (6, 6)]) {
      await pumpNode(buildTopic(total, passed), isActive: passed < total);
      final painter = ringPainter();
      expect(painter, isNotNull, reason: 'total=$total passed=$passed');
      expect(painter!.segmentCount, total);
      expect(painter.litCount, passed);
      expect(painter.color, isNot(AppPalette.dark.accentFor('logic').shadow));
    }

    // Locked topic -> no ring
    await pumpNode(buildTopic(3, 0), isActive: false, isLocked: true);
    expect(ringPainter(), isNull);
  });

  testWidgets(
      'Lesson popover loops ambient sound while open, plays press/launch sounds, and expands on start',
      (tester) async {
    final calls = <(String, String?)>[];
    const channel = MethodChannel('hazirol/sounds');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async {
        calls.add((call.method, call.arguments as String?));
        return null;
      },
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    Sfx.enabled.value = true;
    addTearDown(() {
      Sfx.enabled.value = false;
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    const topic = Topic(
      id: 'log_t1',
      subjectId: 'sub_log',
      title: 'Ədədi ardıcıllıqlar',
      subtitle: 'Test',
      ordinal: 1,
      quizzes: [
        QuizSummary(
          id: 'log_t1_q1',
          topicId: 'log_t1',
          title: 'Sıraları tamamla',
          questionCount: 5,
        ),
      ],
    );

    var launched = false;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () {
                showQuizPickerSheet(
                  context: context,
                  topic: topic,
                  accent: AppPalette.dark.accentFor('logic'),
                  anchor: const Rect.fromLTWH(150, 120, 80, 70),
                  onLaunch: (dialogCtx, quiz) async {
                    launched = true;
                    await Navigator.of(dialogCtx).pushReplacement(
                      lessonFadeRoute((_) => const Scaffold(body: Text('QUIZ'))),
                    );
                  },
                );
              },
              child: const Text('OPEN'),
            ),
          ),
        ),
      ),
    ));

    // Open and dismiss outside
    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lesson_preview')), findsOneWidget);
    expect(calls, contains(('play', Sfx.lessonPopoverOpen.path)));
    expect(calls, contains(('loop', Sfx.lessonPopoverLoop.path)));

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lesson_preview')), findsNothing);
    expect(calls, contains(('stop', Sfx.lessonPopoverLoop.path)));
    expect(calls, contains(('play', Sfx.lessonPopoverClose.path)));

    // Open, press start button, verify full-screen expansion & launch route
    calls.clear();
    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();
    final initialWidth = tester.getSize(find.byKey(const Key('lesson_preview'))).width;

    final startButton = find.text('BAŞLA: +50 XP');
    expect(startButton, findsOneWidget);
    expect(find.textContaining(' sual'), findsNothing);
    expect(find.textContaining(' dəq'), findsNothing);
    expect(find.textContaining('Maks. '), findsNothing);
    final gesture = await tester.startGesture(tester.getCenter(startButton));
    await tester.pump(const Duration(milliseconds: 80));
    expect(calls, contains(('play', Sfx.lessonButtonDown.path)));

    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    expect(calls, contains(('stop', Sfx.lessonPopoverLoop.path)));
    expect(calls, contains(('play', Sfx.lessonLaunch.path)));
    final expandedWidth =
        tester.getRect(find.byKey(const Key('lesson_preview'))).width;
    expect(expandedWidth, greaterThan(initialWidth * 1.4));

    await tester.pumpAndSettle();
    expect(launched, isTrue);
    expect(find.text('QUIZ'), findsOneWidget);
  });
}
