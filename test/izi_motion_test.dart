import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/load_state_illustration.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:lottie/lottie.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Greeting follows local time, with progress taking precedence', () {
    MascotMood greeting(int hour, {bool away = false, bool done = false}) =>
        MascotMood.studyGreeting(
            hour: hour, returningAfterBreak: away, goalReached: done);
    expect(greeting(4), MascotMood.goodNight);
    expect(greeting(5), MascotMood.wakeup);
    expect(greeting(8), MascotMood.goodMorning);
    expect(greeting(12), MascotMood.happy);
    expect(greeting(22), MascotMood.goodNight);
    expect(greeting(8, away: true), MascotMood.comeback);
    expect(greeting(8, away: true, done: true), MascotMood.takeBreak);
  });

  testWidgets('Empty data, offline and service unavailable look different',
      (tester) async {
    for (final (error, asset) in [
      (const ApiException.connection(message: 'Test'), 'izi_offline'),
      (const ApiException(message: 'Test', status: 503), 'izi_maintenance'),
      (const ApiException(message: 'Test', status: 403), 'empty_state_fox'),
      (null, 'empty_state_fox'),
    ]) {
      final expected = AssetLottie('assets/animations/$asset.json');
      await tester.runAsync(expected.load);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark(),
        home: Center(child: LoadStateIllustration(error: error)),
      ));
      await tester.pumpAndSettle();
      expect(tester.widget<LottieBuilder>(find.byType(LottieBuilder)).lottie,
          expected);
    }
  });

  test('The İzi actions are distinct square vector compositions', () async {
    final assets = [
      for (final mood in MascotMood.values)
        if (mood.poster > 0) 'assets/animations/${mood.asset}.json',
      for (final motion in [
        RewardMotion.lessonStart,
        RewardMotion.topicMastered,
        RewardMotion.mistakeFixed,
        RewardMotion.streakFreeze,
        RewardMotion.streakUnfreeze,
        RewardMotion.streakMilestone365,
        RewardMotion.diamondWallet,
        RewardMotion.diamondSpend,
        RewardMotion.mysteryGift,
        RewardMotion.legendaryChest,
        RewardMotion.badgeCollection,
        RewardMotion.comboFive,
        RewardMotion.comboTen,
      ])
        motion.path,
    ];
    expect(assets.toSet(), hasLength(41));
    expect(RewardMotion.streak(365), RewardMotion.streakMilestone365);
    for (final path in assets) {
      final composition = await AssetLottie(path).load();
      expect(composition.images, isEmpty, reason: path);
      expect(composition.warnings, isEmpty, reason: path);
      expect(composition.frameRate, 30, reason: path);
      expect(composition.bounds.width, 512, reason: path);
      expect(composition.bounds.height, 512, reason: path);
      expect(composition.durationFrames, inInclusiveRange(29.9, 90),
          reason: path);
      final drawable = LottieDrawable(composition);
      for (final t in [0.0, 0.4, 0.75, 1.0]) {
        drawable.setProgress(t);
        final recorder = ui.PictureRecorder();
        drawable.draw(Canvas(recorder), const Rect.fromLTWH(0, 0, 128, 128));
        recorder.endRecording().dispose();
      }
    }
  });

  testWidgets('İzi shows the chosen pose in reduced motion', (tester) async {
    for (final mood in [
      MascotMood.pleading,
      MascotMood.hint,
      MascotMood.highFive,
      MascotMood.review
    ]) {
      await tester.runAsync(
          () => AssetLottie('assets/animations/${mood.asset}.json').load());
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark(),
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: HazirolMascot(mood: mood),
        ),
      ));
      await tester.pumpAndSettle();
      final player = tester.widget<LottieBuilder>(find.byType(LottieBuilder));
      expect(player.controller!.value, mood.poster);
      await tester.tap(find.byType(HazirolMascot));
      await tester.pumpAndSettle();
      expect(player.controller!.value, mood.poster);
    }
  });
}
