import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/data/api/api_energy_controller.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/energy/widget_guide.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.hazirol.mobile/widgets');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final start = DateTime.utc(2027);
  late DateTime now;
  late ApiEnergyController energy;
  late List<bool> reports;
  late List<String> methods;
  bool? installed;
  bool active = false;
  int bonus = 8;
  setUp(() async {
    now = start;
    reports = [];
    methods = [];
    active = false;
    installed = false;
    bonus = 8;
    messenger.setMockMethodCallHandler(channel, (call) async {
      methods.add(call.method);
      return call.method == 'installed' ? installed : false;
    });
    final store = MemoryKeyValueStore();
    final auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle();
    final client = ApiClient(
        tokenProvider: () => 'token',
        httpClient: MockClient((req) async {
          if (req.method == 'POST') {
            expect(req.url.path, '/api/v1/energy/widget');
            active = jsonDecode(req.body)['installed'] as bool;
            reports.add(active);
          }
          String after(int minutes) =>
              start.add(Duration(minutes: minutes)).toIso8601String();
          return http.Response(
              jsonEncode({
                'current': 6,
                'max': 25,
                'rechargeSeconds': 7200,
                'nextRegularRechargeAt': after(120),
                'widgetHourlyBonus': bonus,
                if (active) ...{
                  'widgetUntil': after(1440),
                  'nextWidgetAt': after(60)
                },
                'secondsUntilFull': active ? 10800 : 136800,
              }),
              200);
        }));
    energy = ApiEnergyController(
        client: client, auth: auth, store: store, now: () => now);
    await energy.refreshRemote();
  });
  tearDown(() {
    energy.dispose();
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });
  test(
      'OS determines installation, server confirms, regular and widget clocks stay independent',
      () async {
    expect(energy.state.widgetActive, isFalse);
    expect(energy.timeUntilNext(energy.state), const Duration(hours: 2));
    installed = true;
    await energy.refreshRemote();
    await energy.refreshRemote();
    expect(reports, [true]);
    expect(energy.state.current, 6);
    expect(energy.state.widgetActive, isTrue);
    expect(energy.timeUntilNext(energy.state), const Duration(hours: 1));
    now = start.add(const Duration(hours: 1));
    expect(energy.state.current, 14);
    expect(energy.state.timeUntilFull(now, energy.state.interval),
        const Duration(hours: 2));
    now = start.add(const Duration(hours: 2));
    expect(energy.state.current, 23);
    now = start.add(const Duration(hours: 3));
    expect(energy.state.current, 25);
    now = start.add(const Duration(hours: 25));
    expect(energy.state.widgetActive, isFalse);
  });
  test('unknown status preserves activation and removal clears it', () async {
    installed = true;
    await energy.refreshRemote();
    installed = null;
    await energy.refreshRemote();
    expect(energy.state.widgetActive, isTrue);
    installed = false;
    await energy.refreshRemote();
    expect(reports, [true, false]);
    expect(energy.state.widgetActive, isFalse);
    bonus = 0;
    installed = true;
    await energy.refreshRemote();
    expect(reports, [true, false]);
    expect(energy.state.widgetOffer, isFalse);
  });
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('Guide on $platform requires confirmation before success',
        (tester) async {
      debugDefaultTargetPlatformOverride = platform;
      addTearDown(tester.view.reset);
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(MaterialApp(
          theme: AppTheme.dark(), home: WidgetGuide(energy: energy)));
      Future<void> tap(String label) async {
        await tester.tap(find.text(label));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }

      expect(
          find.textContaining('+8 enerji', findRichText: true), findsOneWidget);
      await tap('DAVAM ET');
      expect(find.textContaining('basıb saxla'), findsOneWidget);
      await tap('NÖVBƏTİ');
      await tap(platform == TargetPlatform.iOS
          ? 'ANA EKRANA KEÇ'
          : 'VİDCET ƏLAVƏ ET');
      expect(methods, contains('showGuide'));
      await tap('YOXLA');
      expect(reports, isEmpty);
      expect(find.textContaining('hələ təsdiqlənməyib'), findsOneWidget);
      installed = true;
      await tap('YOXLA');
      expect(reports, [true]);
      expect(find.text('Vidcet aktivdir!'), findsOneWidget);
      expect(energy.state.current, 6);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
