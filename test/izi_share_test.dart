import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/data/models/question.dart';
import 'package:hazirol_mobile/features/quiz/widgets/question_feedback_actions.dart';

void main() {
  const question = Question(
      id: 'secret-id',
      prompt: '2x + 6 = 16 olarsa, x neçədir?',
      options: [
        AnswerOption(id: 'A', text: '4'),
        AnswerOption(id: 'B', text: '5'),
        AnswerOption(id: 'C', text: '6'),
        AnswerOption(id: 'D', text: '7'),
      ],
      correctOptionId: 'B',
      explanation: 'secret-answer');

  testWidgets(
      'Question share previews options and saves a square PNG without solution',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    MethodCall? sent;
    const channel = MethodChannel('izi/share');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      sent = call;
      return 'saved';
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () => shareQuestion(context, question),
                    child: const Text('Aç'))))));
    await tester.tap(find.text('Aç'));
    await tester.pumpAndSettle();
    for (final label in [
      question.prompt,
      'A',
      'B',
      'C',
      'D',
      'Mesajlar',
      'WhatsApp',
      'Instagram',
      'Facebook',
      'Saxla',
      'Daha çox'
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text(question.explanation), findsNothing);
    expect(sent, isNull);
    await tester.tap(find.text('Saxla'));
    await tester.pump();
    await tester.pump();
    for (var i = 0; i < 30 && sent == null; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    expect(sent?.method, 'save');
    expect(sent?.arguments['text'], isNot(contains('secret')));
    expect(sent?.arguments['text'], contains('B) 5'));
    final png = sent!.arguments['png'] as Uint8List;
    final data = ByteData.sublistView(png);
    expect(data.getUint32(16), 1080);
    expect(data.getUint32(20), 1080);
    await tester.pumpAndSettle();
    expect(find.text('Şəkil saxlanıldı'), findsOneWidget);
    sent = null;
    await tester.tap(find.text('Instagram'));
    await tester.pump();
    await tester.pump();
    for (var i = 0; i < 60 && sent == null; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    expect(sent?.method, 'instagram');
    expect(sent?.arguments['metaAppId'],
        const String.fromEnvironment('META_APP_ID').trim());
    final story = ByteData.sublistView(sent!.arguments['png'] as Uint8List);
    expect(story.getUint32(16), 1080);
    expect(story.getUint32(20), 1920);
    await tester.binding.setSurfaceSize(const Size(640, 320));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text(question.prompt)).dx,
        lessThan(tester.getCenter(find.text('WhatsApp')).dx));
    await tester.tap(find.byTooltip('Bağla'));
    await tester.pumpAndSettle();
    expect(find.text('WhatsApp'), findsNothing);
  });
}
