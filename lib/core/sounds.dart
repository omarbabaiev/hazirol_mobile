import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_storage/get_storage.dart';

enum Sfx {
  checkpoint5('assets/sounds/quiz/izi_5.wav'),
  checkpoint10('assets/sounds/quiz/izi_10.wav'),
  checkpoint20('assets/sounds/quiz/izi_20.wav'),

  energyCharge('assets/sounds/izi/energy_charge.wav'),
  chestHold('assets/sounds/chest/chest_hold.wav'),
  chestOpen('assets/sounds/chest/chest_open.wav'),
  diamondCollect('assets/sounds/chest/diamond_collect.wav'),
  gem1('assets/sounds/chest/gem_1.wav'),
  gem2('assets/sounds/chest/gem_2.wav'),
  gem3('assets/sounds/chest/gem_3.wav'),
  gem4('assets/sounds/chest/gem_4.wav'),
  gem5('assets/sounds/chest/gem_5.wav'),
  gem6('assets/sounds/chest/gem_6.wav'),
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
  progressBreak('assets/sounds/quiz/progress_break.wav'),
  progressRestore('assets/sounds/quiz/progress_restore.wav'),
  quizWrong('assets/sounds/quiz/quiz_wrong.wav'),
  dailyGoalComplete('assets/sounds/streak/daily_goal_complete.wav'),
  streakFire('assets/sounds/streak/streak_fire.wav'),
  uiButtonTap('assets/sounds/ui/ui_button_tap.wav'),
  uiOptionSelect('assets/sounds/ui/ui_option_select.wav'),
  uiPopupOpen('assets/sounds/ui/ui_popup_open.wav'),
  lessonPopoverOpen('assets/sounds/ui/lesson_popover_open.wav'),
  lessonPopoverClose('assets/sounds/ui/lesson_popover_close.wav'),
  lessonPopoverLoop('assets/sounds/ui/lesson_popover_loop.wav'),
  lessonButtonDown('assets/sounds/ui/lesson_btn_down.wav'),
  lessonLaunch('assets/sounds/ui/lesson_launch.wav'),
  star1('assets/sounds/xp/star_1.wav'),
  star2('assets/sounds/xp/star_2.wav'),
  star3('assets/sounds/xp/star_3.wav'),
  podium('assets/sounds/xp/podium.wav'),
  xpCount('assets/sounds/xp/xp_count.wav'),
  xpGain('assets/sounds/xp/xp_gain.wav');

  const Sfx(this.path);
  final String path;
  static const _channel = MethodChannel('hazirol/sounds');
  static final enabled = ValueNotifier(false);
  static void init() {
    enabled.value = GetStorage().read<bool>('soundsEnabled') ?? true;
  }

  static final Map<Sfx, Timer> _loopTimers = {};
  static final Map<Sfx, int> _loopTokens = {};

  static void toggle(bool value) {
    enabled.value = value;
    unawaited(GetStorage().write('soundsEnabled', value));
    if (!value) {
      for (final timer in _loopTimers.values) {
        timer.cancel();
      }
      _loopTimers.clear();
      _loopTokens.clear();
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

  static void preload(Iterable<Sfx> effects) {
    if (!enabled.value) return;
    for (final effect in effects) {
      unawaited(_send('preload', effect.path));
    }
  }

  static const gemNotes = [gem1, gem2, gem3, gem4, gem5, gem6];

  static const quizPreload = <Sfx>[
    uiOptionSelect,
    uiButtonTap,
    quizCorrect,
    quizWrong,
    progressBreak,
    progressRestore,
    quizNext,
    quizHint,
    combo3,
    combo5,
    streakFire,
  ];

  static int _generation = 0;

  /// Completes when the native player has handled the start request.
  Future<void> play() async {
    if (!enabled.value ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    _generation++;
    await _send('play', path);
  }

  void playLoop(
      {Duration fallbackPeriod = const Duration(milliseconds: 3960)}) {
    if (!enabled.value ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    _loopTimers.remove(this)?.cancel();
    final token = (_loopTokens[this] ?? 0) + 1;
    _loopTokens[this] = token;
    _generation++;
    unawaited(_startLoop(token, fallbackPeriod));
  }

  Future<void> _startLoop(int token, Duration fallbackPeriod) async {
    try {
      await _channel.invokeMethod<void>('loop', path);
    } on MissingPluginException {
      // Fallback for older native binaries without 'loop'; skipped if no audio backend.
      try {
        if (_loopTokens[this] != token || !enabled.value) return;
        await _channel.invokeMethod<void>('play', path);
        if (_loopTokens[this] != token || !enabled.value) return;
        _loopTimers[this] = Timer.periodic(fallbackPeriod, (_) {
          if (_loopTokens[this] != token ||
              !enabled.value ||
              WidgetsBinding.instance.lifecycleState !=
                  AppLifecycleState.resumed) {
            _loopTimers.remove(this)?.cancel();
            return;
          }
          unawaited(_send('play', path));
        });
      } on MissingPluginException {
        // No native audio backend on desktop/tests.
      } on PlatformException catch (e) {
        debugPrint('Sound playback: $e');
      }
    } on PlatformException catch (e) {
      debugPrint('Sound playback: $e');
    }
  }

  void stop() {
    _loopTokens[this] = (_loopTokens[this] ?? 0) + 1;
    _loopTimers.remove(this)?.cancel();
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
                >= 10 when run % 5 == 0 => streakFire,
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
