import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/design_system/widgets/diamond_count.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/star_rating_row.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_icon_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_option_card.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/api/api_catalog_repository.dart';
import 'package:hazirol_mobile/data/api/api_energy_controller.dart';
import 'package:hazirol_mobile/data/api/api_extras_repository.dart';
import 'package:hazirol_mobile/data/api/api_progress_repository.dart';
import 'package:hazirol_mobile/data/api/api_quiz_repository.dart';
import 'package:hazirol_mobile/data/api/api_reward_repository.dart';
import 'package:hazirol_mobile/data/models/study_preferences.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/shop/diamond_sheet.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

void main() {
  test(
      'ApiRewardRepository and ApiEnergyController hydrate persisted offline cache per user',
      () async {
    final store = MemoryKeyValueStore();
    await store.write('api_rewards_cache_u1', {
      'balance': 145,
      'streak': 7,
      'longestStreak': 12,
      'freezeCount': 2,
      'hintCount': 4,
      'dailyClaimed': true,
      'goalClaimed': false,
      'repairCost': 25,
      'energyRefillCost': 55,
    });
    await store.write('api_energy_cache_u1', {
      'current': 18,
      'max': 25,
      'unlimited': false,
      'lastRechargeAt': DateTime.now().toIso8601String(),
      'freeClaimAvailable': false,
      'freeClaimedToday': true,
      'adBonusStep': 5,
      'adsRemainingToday': 2,
    });
    final user = UserProfile(
      id: 'u1',
      name: 'Aysel',
      surname: 'Aliyeva',
      username: 'aysel',
      email: 'aysel@hazirol.az',
      provider: AuthProviderType.email,
      activeTrackId: 't1',
      xpPoints: 100,
      streakDays: 3,
      longestStreak: 3,
    );
    await store.write('api_user_profile', user.toJson());
    await store.write('api_access_token', 'token-u1');
    await store.write('api_refresh_token', 'refresh-u1');

    final offlineClient = MockClient((_) async {
      throw http.ClientException('offline');
    });
    final auth = ApiAuthRepository(
      store: store,
      httpClient: offlineClient,
      syncPostLoginWithServer: false,
    );
    await auth.waitUntilBootstrapped();
    final progress = ApiProgressRepository(
      client: auth.client,
      auth: auth,
      store: store,
    );
    final catalog = ApiCatalogRepository(
      client: auth.client,
      auth: auth,
      progressRepository: progress,
      store: store,
    );
    final rewards = ApiRewardRepository(
      client: auth.client,
      store: store,
      auth: auth,
      catalog: catalog,
    );
    final energy = ApiEnergyController(
      client: auth.client,
      store: store,
      auth: auth,
    );

    expect(rewards.hasLoadedRemote, isTrue);
    expect(rewards.state.balance, 145);
    expect(rewards.state.streak, 7);
    expect(rewards.state.freezeCount, 2);
    expect(rewards.state.hintCount, 4);
    expect(rewards.repairCost, 25);
    expect(rewards.energyRefillCost, 55);

    expect(energy.hasLoadedRemote, isTrue);
    expect(energy.state.current, 18);
    expect(energy.state.max, 25);

    rewards.dispose();
    energy.dispose();
    catalog.dispose();
    progress.dispose();
    auth.dispose();
  });

  test('StudyPreferences preserves offline dirty toggles and flushes on sync',
      () async {
    final store = MemoryKeyValueStore();
    final user = UserProfile(
      id: 'u1',
      name: 'Murad',
      surname: 'Mammadov',
      username: 'murad',
      email: 'murad@hazirol.az',
      provider: AuthProviderType.email,
      activeTrackId: 'track-1',
      xpPoints: 50,
      streakDays: 1,
      longestStreak: 1,
    );
    await store.write('api_user_profile', user.toJson());
    await store.write('api_active_track_id', 'track-1');
    await store.write('api_access_token', 'tok');
    await store.write('api_refresh_token', 'ref');
    final auth = ApiAuthRepository(
      store: store,
      httpClient: MockClient((req) async {
        if (req.url.path.endsWith('/auth/refresh')) {
          return http.Response(
            jsonEncode({'accessToken': 'tok2', 'refreshToken': 'ref2'}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{}', 200,
            headers: {'content-type': 'application/json'});
      }),
      syncPostLoginWithServer: false,
    );
    await auth.waitUntilBootstrapped();

    var online = false;
    final flushed = <Map<String, dynamic>>[];
    final prefs = StudyPreferences(
      store,
      auth,
      fetchRemote: () async => {
        'combos': true,
        'hiddenSubjectIdsByTrack': {'track-1': <String>[]},
      },
      saveRemote: (patch) async {
        if (!online) throw http.ClientException('offline');
        flushed.add(patch);
      },
    );

    await prefs.setEnabled(StudyOption.combos, false);
    await prefs.setHidden(auth.currentUser!, 'sub-1', true);
    await Future<void>.delayed(Duration.zero);

    // Still offline: remote returning true must NOT overwrite local dirty values
    await prefs.syncFromRemote();
    expect(prefs.enabled(StudyOption.combos), isFalse);
    expect(prefs.hiddenSubjects(auth.currentUser!), contains('sub-1'));

    // Reconnect: sync flushes dirty patch cleanly
    online = true;
    await prefs.syncFromRemote();
    expect(flushed, isNotEmpty);
    expect(flushed.first['combos'], isFalse);
    if (auth.currentUser!.activeTrackId.isNotEmpty) {
      expect(
        (flushed.first['hiddenSubjectIdsByTrack']
            as Map)[auth.currentUser!.activeTrackId],
        contains('sub-1'),
      );
    }

    prefs.dispose();
    auth.dispose();
  });

  testWidgets('DiamondSheet opens live wallet sheet in ApiRewardRepository mode',
      (tester) async {
    final store = MemoryKeyValueStore();
    final user = UserProfile(
      id: 'u1',
      name: 'Nigar',
      surname: 'Hasan',
      username: 'nigar',
      email: 'nigar@hazirol.az',
      provider: AuthProviderType.email,
      activeTrackId: 'track-1',
      xpPoints: 20,
      streakDays: 2,
      longestStreak: 2,
    );
    await store.write('api_user_profile', user.toJson());
    await store.write('api_active_track_id', 'track-1');
    await store.write('api_access_token', 'tok');
    await store.write('api_refresh_token', 'ref');
    await store.write('api_rewards_cache_u1', {
      'balance': 90,
      'streak': 2,
      'longestStreak': 2,
      'dailyClaimed': false,
      'goalClaimed': false,
    });

    final mockClient = MockClient((req) async {
      if (req.url.path.endsWith('/auth/refresh')) {
        return http.Response(
          jsonEncode({'accessToken': 'tok2', 'refreshToken': 'ref2'}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (req.url.path.endsWith('/billing/store')) {
        return http.Response(
          jsonEncode({
            'currency': 'AZN',
            'diamonds': [
              {'code': 'DIAMONDS_50', 'title': '50 almaz', 'diamonds': 50, 'price': 2.99},
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{}', 200,
          headers: {'content-type': 'application/json'});
    });

    final auth = ApiAuthRepository(
      store: store,
      httpClient: mockClient,
      syncPostLoginWithServer: false,
    );
    await auth.waitUntilBootstrapped();
    final progress = ApiProgressRepository(client: auth.client, auth: auth);
    final catalog = ApiCatalogRepository(
      client: auth.client,
      auth: auth,
      progressRepository: progress,
    );
    final rewards = ApiRewardRepository(
      client: auth.client,
      store: store,
      auth: auth,
      catalog: catalog,
    );
    final extras = ApiExtrasRepository(client: auth.client);

    await tester.pumpWidget(
      AppScope(
        dependencies: AppDependencies(
          rewards: rewards,
          authRepository: auth,
          catalogRepository: catalog,
          quizRepository: ApiQuizRepository(client: auth.client),
          progressRepository: progress,
          themeController: ThemeController(store: store),
          extrasRepository: extras,
        ),
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showDiamondSheet(context),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final balance = find.byType(DiamondCount);
    expect(find.text('Balansım'), findsOneWidget);
    expect(tester.widget<DiamondCount>(balance).wallet, same(rewards));
    expect(find.descendant(of: balance, matching: find.text('90')),
        findsOneWidget);
    expect(find.text('Alışdan sonra 140'), findsOneWidget);
    expect(find.text('Promo kod'), findsNothing);
    expect(find.text('2.99 AZN').hitTestable(), findsOneWidget);
    expect(find.text('50 almaz'), findsWidgets);
    expect(find.text('2.99 AZN'), findsOneWidget);
  });

  testWidgets('HazirolMascot swaps moods sharing same asset & DiamondCount ignores offstage tab',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(
          body: Column(
            children: [
              HazirolMascot(mood: MascotMood.idle, size: 64),
              TickerMode(
                enabled: false,
                child: DiamondCount(42),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(
          body: Column(
            children: [
              HazirolMascot(mood: MascotMood.happy, size: 64),
              TickerMode(
                enabled: false,
                child: DiamondCount(42),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(HazirolMascot), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
  });

  testWidgets('Core tactile controls meet keyboard activation & >=48dp tap target',
      (tester) async {
    var btnPressed = 0;
    var iconPressed = 0;
    var cardPressed = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: Column(
            children: [
              TactileButton(
                label: 'Başla',
                onPressed: () => btnPressed++,
              ),
              TactileIconButton(
                icon: PhosphorIconsBold.gear,
                tooltip: 'Ayarlar',
                onPressed: () => iconPressed++,
              ),
              TactileOptionCard(
                labelId: 'A',
                text: 'Variant A',
                state: OptionCardState.idle,
                onTap: () => cardPressed++,
              ),
              const StarRatingRow(earned: 2),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    expect(find.bySemanticsLabel('2/3 ulduz'), findsOneWidget);

    // Verify hardware keyboard Tab + Enter activation works
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(btnPressed, 1);
    expect(iconPressed, 1);
    expect(cardPressed, 1);
  });
}
