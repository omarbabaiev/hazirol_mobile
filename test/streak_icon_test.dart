import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/app/hazirol_app.dart';
import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/streak_icon.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/profile/settings/learning_settings.dart';
import 'package:xml/xml.dart';

import 'settings_flow_test.dart' show settingsDeps;

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('izi/app_icon');
  final messenger = binding.defaultBinaryMessenger;
  late MemoryKeyValueStore store;
  late StreakIconController icons;
  late List<String> calls;
  late List<Map<String, int>> schedules;
  late int days;
  late String? id;
  late DateTime now;
  late Set<int> practiceDays;
  int today() =>
      BakuClock.calendar(now).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;

  StreakIconController controller() => StreakIconController(
        store,
        () => id,
        () =>
            RewardState(day: today(), streak: days, practiceDays: practiceDays),
        now: () => now,
      );

  setUp(() {
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    store = MemoryKeyValueStore();
    id = 'first';
    days = 1;
    practiceDays = {};
    now = DateTime.utc(2026, 12, 20, 19, 59);
    calls = [];
    schedules = [];
    icons = controller();
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'scheduleIcons') {
        schedules.add(Map<String, int>.from(call.arguments as Map));
      } else {
        expect(call.method, 'setIcon');
        calls.add(call.arguments as String);
      }
      return null;
    });
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  testWidgets('no icon controls, previews or retry row in learning settings',
      (tester) async {
    final deps = await settingsDeps();
    await tester.pumpWidget(AppScope(
      dependencies: deps,
      child:
          MaterialApp(theme: AppTheme.dark(), home: const LearningSettings()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Səs effektləri'), findsOneWidget);
    for (final label in [
      'TƏTBİQ İKONU',
      'Dinamik tətbiq ikonu',
      '7+ gün',
      '30+ gün',
      'İkon yenilənmədi'
    ]) {
      expect(find.text(label), findsNothing);
    }
  });

  testWidgets('app startup, backgrounding and return drive the launcher',
      (tester) async {
    final deps = await settingsDeps();
    await tester.pumpWidget(HazirolApp(dependencies: deps));
    await tester.pumpAndSettle();
    final current = StreakIcon.forDays(deps.rewards.state.streak).nativeName;
    expect(calls, [current]);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(schedules.single.keys,
        unorderedEquals(['IziSad', 'IziAngry', 'IziSpooky']));
    binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(schedules.last.keys,
        unorderedEquals(['IziSad', 'IziAngry', 'IziSpooky']));
    binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(calls, [current, current]);
    await tester.pumpWidget(const SizedBox());
  });

  test('0 and 1 stay classic, then only streak milestones switch', () {
    expect([-1, 0, 1, 2, 6, 7, 29, 30, 365].map(StreakIcon.forDays), [
      StreakIcon.classic,
      StreakIcon.classic,
      StreakIcon.classic,
      StreakIcon.wink,
      StreakIcon.wink,
      StreakIcon.star,
      StreakIcon.star,
      StreakIcon.cool,
      StreakIcon.cool,
    ]);
  });

  test('absence is measured in full days, independent of midnight', () {
    expect(
        [-1, 0, 47, 48, 95, 96, 167, 168, 300]
            .map((hours) => StreakIcon.forAbsence(Duration(hours: hours))),
        [
          null,
          null,
          null,
          StreakIcon.sad,
          StreakIcon.sad,
          StreakIcon.angry,
          StreakIcon.angry,
          StreakIcon.spooky,
          StreakIcon.spooky,
        ]);
  });

  testWidgets('automatic even after legacy opt-out, reset and logout',
      (tester) async {
    await store.write('settings.dynamic_streak_icon', false);
    icons = controller();
    for (final streak in [1, 2, 6, 7, 0, 30]) {
      days = streak;
      await icons.sync();
    }
    id = null;
    await icons.sync();
    await icons.pause();
    expect(calls, [
      'IziClassic',
      'IziWink',
      'IziStar',
      'IziClassic',
      'IziCool',
      'IziClassic'
    ]);
    expect(schedules.single, isEmpty);
  });

  testWidgets('schedule from last visit, restore same tier and rearm on exit',
      (tester) async {
    days = 7;
    await icons.sync();
    now = now.add(const Duration(hours: 2));
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await icons.pause();
    expect(schedules.single, {
      'IziSad': now.add(const Duration(days: 2)).millisecondsSinceEpoch,
      'IziAngry': now.add(const Duration(days: 4)).millisecondsSinceEpoch,
      'IziSpooky': now.add(const Duration(days: 7)).millisecondsSinceEpoch,
    });
    now = now.add(const Duration(days: 8));
    await icons.sync();
    expect(calls, ['IziStar']);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await icons.sync();
    await icons.pause();
    expect(calls, ['IziStar', 'IziStar']);
    expect(schedules.last['IziSad'],
        now.add(const Duration(days: 2)).millisecondsSinceEpoch);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('iOS retains one return mood through refresh until practice',
      (tester) async {
    await icons.sync();
    await icons.pause();
    now = now.add(const Duration(days: 4));
    icons = controller();
    await icons.sync();
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await icons.sync();
    expect(calls, ['IziClassic', 'IziAngry']);
    practiceDays.add(today());
    await icons.sync();
    expect(calls.last, 'IziClassic');
    await icons.pause();
    now = now.add(const Duration(days: 7));
    await icons.sync();
    expect(calls.last, 'IziSpooky');
    await icons.pause();
    await icons.sync();
    expect(calls.last, 'IziClassic');
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('iOS visits are per account and short returns reset the clock',
      (tester) async {
    await icons.sync();
    for (var i = 0; i < 3; i++) {
      await icons.pause();
      now = now.add(const Duration(hours: 25));
      await icons.sync();
    }
    expect(calls.toSet(), {'IziClassic'});
    await icons.pause();
    now = now.add(const Duration(days: 2));
    id = 'second';
    await icons.sync();
    expect(calls.last, 'IziClassic');
    id = 'first';
    await icons.sync();
    expect(calls.last, 'IziSad');
    id = null;
    await icons.sync();
    expect(calls.last, 'IziClassic');
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('use latest streak when the platform is still switching',
      (tester) async {
    final first = Completer<void>();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.arguments as String);
      if (calls.length == 1) await first.future;
      return null;
    });
    days = 2;
    final switching = icons.sync();
    await tester.pump();
    days = 0;
    await icons.sync();
    first.complete();
    await switching;
    expect(calls, ['IziWink', 'IziClassic']);
  });

  testWidgets('background calls wait for resume, errors retry automatically',
      (tester) async {
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await icons.sync();
    expect(calls, isEmpty);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.arguments as String);
      if (calls.length == 1) throw PlatformException(code: 'unavailable');
      return null;
    });
    await icons.sync();
    await icons.sync();
    expect(calls, ['IziClassic', 'IziClassic']);
  });

  testWidgets('a background logout cancels the pending expressions',
      (tester) async {
    await icons.sync();
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await icons.pause();
    id = null;
    await icons.sync();
    expect(schedules.first, isNotEmpty);
    expect(schedules.last, isEmpty);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  test('one default Android alias and complete native icon sets', () {
    const main = 'android/app/src/main';
    final manifest =
        XmlDocument.parse(File('$main/AndroidManifest.xml').readAsStringSync());
    final aliases = manifest.findAllElements('activity-alias');
    expect(
        aliases.map((alias) => alias.getAttribute('android:name')),
        unorderedEquals(
            StreakIcon.values.map((icon) => '.${icon.nativeName}')));
    expect(
        aliases
            .where((alias) => alias.getAttribute('android:enabled') != 'false')
            .single
            .getAttribute('android:name'),
        '.IziClassic');
    for (final alias in aliases) {
      final key = alias.getAttribute('android:icon')!.split('/').last;
      expect(File('$main/res/mipmap-anydpi-v26/$key.xml').existsSync(), isTrue);
      expect(File('$main/res/mipmap-mdpi/$key.png').existsSync(), isTrue);
    }
    for (final icon in StreakIcon.values) {
      final name = icon == StreakIcon.classic ? 'IziIcon' : icon.nativeName;
      for (final style in ['light', 'dark', 'tint']) {
        expect(
            File('ios/Runner/Assets.xcassets/$name.appiconset/$style.png')
                .existsSync(),
            isTrue);
      }
    }
  });
}
