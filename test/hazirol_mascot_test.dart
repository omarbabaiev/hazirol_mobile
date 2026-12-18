import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:lottie/lottie.dart';

void main() {
  const poses = {
    MascotMood.happy: 'mascot_fox',
    MascotMood.excited: 'mascot_fox_study',
    MascotMood.celebrating: 'mascot_fox_celebrate',
  };

  Widget mascot(MascotMood mood, {bool reduceMotion = false}) {
    return MaterialApp(
      theme: AppTheme.light(useGoogleFonts: false),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Center(child: HazirolMascot(mood: mood)),
      ),
    );
  }

  testWidgets('Each pose loads, plays once and replays on tap', (tester) async {
    for (final pose in poses.entries) {
      final asset = AssetLottie('assets/animations/${pose.value}.json');
      final composition = await tester.runAsync(() => asset.load());
      expect(composition!.images, isEmpty);
      expect(composition.warnings, isEmpty);

      await tester.pumpWidget(mascot(pose.key));
      await tester.pumpAndSettle();
      final player = tester.widget<LottieBuilder>(find.byType(LottieBuilder));
      expect(player.lottie, asset);
      expect(player.controller!.isCompleted, isTrue);

      await tester.tap(find.byType(HazirolMascot));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(player.controller!.value, inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(player.controller!.isCompleted, isTrue);
    }
  });

  testWidgets('Reduced motion holds the first frame even on tap',
      (tester) async {
    await tester.runAsync(
        () => AssetLottie('assets/animations/mascot_fox.json').load());
    await tester.pumpWidget(mascot(MascotMood.happy, reduceMotion: true));
    await tester.pumpAndSettle();
    final player = tester.widget<LottieBuilder>(find.byType(LottieBuilder));
    expect(player.controller!.value, 0);
    await tester.tap(find.byType(HazirolMascot));
    await tester.pumpAndSettle();
    expect(player.controller!.value, 0);
  });
}
