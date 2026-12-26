import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/features/profile/avatar/animated_avatar.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_style.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_view.dart';

void main() {
  testWidgets('Greeting, idle glance, game events and reduced motion',
      (tester) async {
    Widget scene(
            {bool reduce = false,
            AvatarMood mood = AvatarMood.idle,
            Offset? target}) =>
        MediaQuery(
            data: MediaQueryData(disableAnimations: reduce),
            child:
                AnimatedAvatar(const AvatarStyle(), mood: mood, gaze: target));
    AvatarPose pose() =>
        tester.widget<AvatarView>(find.byType(AvatarView)).pose;
    await tester.pumpWidget(scene());
    await tester.pump(const Duration(milliseconds: 240));
    expect(pose().blink, closeTo(1, .01));
    expect(pose().rise, greaterThan(3));
    await tester.pump(const Duration(milliseconds: 600));
    expect(pose().gaze.dx, greaterThan(.95));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1900));
    await tester.pump(const Duration(milliseconds: 840));
    expect(pose().gaze.dx, lessThan(-.95));
    for (final mood in AvatarMood.values) {
      await tester.pumpWidget(scene(mood: mood, target: const Offset(-1, 1)));
      expect(pose().mood, mood);
      expect(pose().gaze, const Offset(-1, 1));
    }
    await tester.pumpWidget(scene(reduce: true));
    await tester.pump(const Duration(milliseconds: 240));
    expect(pose().blink, 0);
    expect(pose().rise, 0);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
