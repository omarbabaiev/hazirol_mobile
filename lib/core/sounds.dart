import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_storage/get_storage.dart';

enum Sfx {
  chestHold('assets/sounds/chest/chest_hold.wav'),
  chestOpen('assets/sounds/chest/chest_open.wav'),
  coinCollect('assets/sounds/chest/coin_collect.wav'),
  combo3('assets/sounds/combo/combo_3.wav'),
  combo5('assets/sounds/combo/combo_5.wav'),
  iziHello('assets/sounds/izi/izi_hello.wav'),
  iziSpeech('assets/sounds/izi/izi_speech.wav'),
  iziWhistle('assets/sounds/izi/izi_whistle.wav'),
  iziWink('assets/sounds/izi/izi_wink.wav'),
  lessonComplete('assets/sounds/lesson/lesson_complete.wav'),
  lessonPerfect('assets/sounds/lesson/lesson_perfect.wav'),
  quizCorrect('assets/sounds/quiz/quiz_correct.wav'),
  quizHint('assets/sounds/quiz/quiz_hint.wav'),
  quizNext('assets/sounds/quiz/quiz_next.wav'),
  quizWrong('assets/sounds/quiz/quiz_wrong.wav'),
  dailyGoalComplete('assets/sounds/streak/daily_goal_complete.wav'),
  streakFire('assets/sounds/streak/streak_fire.wav'),
  uiButtonTap('assets/sounds/ui/ui_button_tap.wav'),
  uiOptionSelect('assets/sounds/ui/ui_option_select.wav'),
  uiPopupOpen('assets/sounds/ui/ui_popup_open.wav'),
  star1('assets/sounds/xp/star_1.wav'),
  star2('assets/sounds/xp/star_2.wav'),
  star3('assets/sounds/xp/star_3.wav'),
  xpCount('assets/sounds/xp/xp_count.wav'),
  xpGain('assets/sounds/xp/xp_gain.wav');

  const Sfx(this.path);
  final String path;
  static const _channel = MethodChannel('hazirol/sounds');
  static final enabled = ValueNotifier(false);
  static void init() {
    enabled.value = GetStorage().read<bool>('soundsEnabled') ?? true;
  }

  static void toggle(bool value) {
    enabled.value = value;
    unawaited(GetStorage().write('soundsEnabled', value));
    if (!value) {
      _send('stopAll');
    } else {
      uiButtonTap.play();
    }
  }

  static Future<void> _send(String method, [String? path]) async {
    try {
      await _channel.invokeMethod<void>(method, path);
    } on MissingPluginException {
      // No native audio backend on desktop.
    } on PlatformException catch (e) {
      debugPrint('Sound playback: $e');
    }
  }

  static int _generation = 0;
  void play() {
    if (!enabled.value ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    _generation++;
    _send('play', path);
  }

  void stop() {
    if (enabled.value) _send('stop', path);
  }

  static void tap() {
    if (!enabled.value) return;
    final before = _generation;
    scheduleMicrotask(() {
      if (before == _generation) uiButtonTap.play();
    });
  }

  static void answer(bool correct, int run) {
    (correct
            ? switch (run) {
                3 => combo3,
                5 => combo5,
                10 => streakFire,
                _ => quizCorrect
              }
            : quizWrong)
        .play();
  }

  static void results(BuildContext context, int stars,
      {required bool perfect, bool goal = false, bool xp = false}) {
    if (!enabled.value) return;
    (goal
            ? dailyGoalComplete
            : perfect
                ? lessonPerfect
                : lessonComplete)
        .play();
    void later(int ms, Sfx effect) {
      Future<void>.delayed(Duration(milliseconds: ms), () {
        if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
          effect.play();
        }
      });
    }

    if (xp) {
      for (final ms in [160, 300, 440]) {
        later(ms, xpCount);
      }
      later(640, xpGain);
    }
    for (var i = 0; i < stars && i < 3; i++) {
      later(980 + 175 * i, [star1, star2, star3][i]);
    }
  }
}
