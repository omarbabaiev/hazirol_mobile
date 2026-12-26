import 'dart:ui' show AppLifecycleState;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/sounds.dart';

void main() {
  testWidgets('Answer feedback replaces the button tap and respects mute',
      (tester) async {
    const channel = MethodChannel('hazirol/sounds');
    final messenger = tester.binding.defaultBinaryMessenger;
    final events = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      events.add(call.arguments as String);
      return null;
    });
    addTearDown(() {
      Sfx.enabled.value = false;
      messenger.setMockMethodCallHandler(channel, null);
    });
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    Sfx.enabled.value = true;
    Sfx.tap();
    Sfx.answer(true, 1);
    await tester.pump();
    Sfx.answer(true, 3);
    Sfx.answer(true, 5);
    Sfx.answer(true, 15);
    Sfx.answer(true, 20);
    Sfx.answer(false, 0);
    Sfx.enabled.value = false;
    Sfx.quizNext.play();
    await tester.pump();
    expect(events, [
      Sfx.quizCorrect.path,
      Sfx.combo3.path,
      Sfx.combo5.path,
      Sfx.streakFire.path,
      Sfx.streakFire.path,
      Sfx.quizWrong.path
    ]);
  });

  testWidgets('Sfx.preload sends preload calls only when sounds are enabled',
      (tester) async {
    const channel = MethodChannel('hazirol/sounds');
    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <(String, String?)>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add((call.method, call.arguments as String?));
      return null;
    });
    addTearDown(() {
      Sfx.enabled.value = false;
      messenger.setMockMethodCallHandler(channel, null);
    });
    Sfx.enabled.value = false;
    Sfx.preload(const [Sfx.quizCorrect, Sfx.quizHint]);
    await tester.pump();
    expect(calls, isEmpty);

    Sfx.enabled.value = true;
    Sfx.preload(const [Sfx.quizCorrect, Sfx.quizHint]);
    await tester.pump();
    expect(calls, [
      ('preload', Sfx.quizCorrect.path),
      ('preload', Sfx.quizHint.path),
    ]);
  });
}
