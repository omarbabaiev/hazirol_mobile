import 'dart:async';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/sounds.dart';

/// Unified audio + haptic adapter for mini-games.
/// Respects user `Sfx.enabled` / `AppHaptics.enabled` and lifecycle guards.
abstract final class GameFx {
  static const preloadList = <Sfx>[
    Sfx.uiOptionSelect,
    Sfx.uiButtonTap,
    Sfx.lessonLaunch,
    Sfx.quizCorrect,
    Sfx.quizWrong,
    Sfx.quizNext,
    Sfx.combo3,
    Sfx.combo5,
    Sfx.streakFire,
    Sfx.energyCharge,
    Sfx.progressBreak,
    Sfx.lessonComplete,
    Sfx.lessonPerfect,
    Sfx.xpCount,
    Sfx.xpGain,
    Sfx.star1,
    Sfx.star2,
    Sfx.star3,
  ];

  static void preload() => Sfx.preload(preloadList);

  static void select() {
    AppHaptics.select();
    unawaited(Sfx.uiOptionSelect.play());
  }

  static void tap() {
    AppHaptics.tap();
    Sfx.tap();
  }

  static void launch() {
    AppHaptics.light();
    unawaited(Sfx.lessonLaunch.play());
  }

  static void answer(bool correct, int combo) {
    AppHaptics.answer(correct, combo);
    Sfx.answer(correct, combo);
  }

  /// Fallback for missing `countdown_tick.wav`.
  static void timerTick() {
    AppHaptics.light();
    unawaited(Sfx.uiButtonTap.play());
  }

  /// Fallback for missing `time_up_buzzer.wav`.
  static void timeUp() {
    AppHaptics.error();
    unawaited(Sfx.progressBreak.play());
  }

  static void timeBoost() {
    AppHaptics.reward();
    unawaited(Sfx.energyCharge.play());
  }

  static void levelUp() {
    AppHaptics.success();
    unawaited(Sfx.quizNext.play());
  }

  static void complete({required bool perfect}) {
    AppHaptics.reward();
    unawaited((perfect ? Sfx.lessonPerfect : Sfx.lessonComplete).play());
  }
}
