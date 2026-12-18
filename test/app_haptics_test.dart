import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';

void main() {
  testWidgets('Feedback is distinct, interruptible and respects mute',
      (tester) async {
    final events = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        events.add((call.arguments as String).split('.').last);
      }
      return null;
    });
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    AppHaptics.enabled.value = true;
    addTearDown(() {
      AppHaptics.cancel();
      AppHaptics.enabled.value = false;
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    AppHaptics.tap();
    AppHaptics.answer(true, 1);
    await tester.pump(const Duration(milliseconds: 160));
    expect(events, ['lightImpact', 'mediumImpact']);
    events.clear();
    AppHaptics.answer(false, 0);
    await tester.pump(const Duration(milliseconds: 160));
    expect(events, ['mediumImpact', 'selectionClick']);
    events.clear();
    AppHaptics.answer(true, 3);
    await tester.pump(const Duration(milliseconds: 200));
    expect(events, ['selectionClick', 'lightImpact', 'heavyImpact']);
    events.clear();
    AppHaptics.reward();
    AppHaptics.select();
    AppHaptics.enabled.value = false;
    AppHaptics.answer(true, 5);
    await tester.pump(const Duration(milliseconds: 300));
    expect(events, ['selectionClick', 'selectionClick']);
  });
}
