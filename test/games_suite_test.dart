import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/api/api_games_repository.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_game_seed_data.dart';
import 'package:hazirol_mobile/data/mock/mock_games_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/models/game_models.dart';
import 'package:hazirol_mobile/data/repositories/games_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'package:hazirol_mobile/features/games/blitz_game_screen.dart';
import 'package:hazirol_mobile/features/games/true_false_game_screen.dart';
import 'package:hazirol_mobile/features/games/widgets/featured_game_fab.dart';
import 'package:hazirol_mobile/features/games/widgets/game_exit_sheet.dart';
import 'package:hazirol_mobile/features/games/widgets/game_intro_screen.dart';
import 'package:hazirol_mobile/features/games/widgets/game_timer_badge.dart';

class _StubGamesRepo extends ChangeNotifier implements GamesRepository {
  _StubGamesRepo(this.catalog, {this.fail = false});
  final GameCatalog? catalog;
  final bool fail;

  @override
  Listenable get changes => this;

  @override
  Future<GameCatalog> getCatalog() async {
    if (fail || catalog == null) throw Exception('offline');
    return catalog!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<AppDependencies> _buildDeps({DateTime? now}) async {
  final kv = MemoryKeyValueStore();
  final auth = MockAuthRepository(store: kv);
  await auth.signInWithGoogle();
  final progress = LocalProgressRepository(store: kv, auth: auth);
  final catalog = MockCatalogRepository(progressRepository: progress);
  final rewards = LocalRewardRepository(
    store: kv,
    auth: auth,
    catalog: catalog,
  );
  final games = MockGamesRepository(
    store: kv,
    auth: auth,
    progress: progress,
    catalog: catalog,
    rewards: rewards,
    now: now == null ? null : () => now,
  );
  return AppDependencies(
    rewards: rewards,
    authRepository: auth,
    catalogRepository: catalog,
    quizRepository: MockQuizRepository(),
    progressRepository: progress,
    themeController: ThemeController(store: kv),
    highlightStore: kv,
    gamesRepository: games,
  );
}

void main() {
  test('UTC+4 default rotation picks BLITZ / TRUE_FALSE / PAIR_MATCH', () {
    expect(
      MockGamesRepository.defaultRotationGame(DateTime.utc(2027, 1, 4)),
      GameCode.blitz,
    );
    expect(
      MockGamesRepository.defaultRotationGame(DateTime.utc(2027, 1, 6)),
      GameCode.trueFalse,
    );
    expect(
      MockGamesRepository.defaultRotationGame(DateTime.utc(2027, 1, 8)),
      GameCode.pairMatch,
    );
  });

  test('Mini-games are strictly Leaderboard-only in catalog and daily-plan',
      () async {
    final deps = await _buildDeps(now: DateTime.utc(2027, 1, 8));
    final catalog = await deps.gamesRepository.getCatalog();
    expect(catalog.leaderboardFab, isNotNull);
    expect(catalog.pathNodes, isEmpty);
    expect(catalog.practiceHub, isEmpty);
    expect(await deps.gamesRepository.getDailyPlan(), isEmpty);
  });

  test('Seed banks satisfy all canonical PUBLISHED readiness thresholds', () {
    expect(MockGameSeedData.pairs.length, greaterThanOrEqualTo(20));
    expect(MockGameSeedData.statements.length, greaterThanOrEqualTo(15));
    expect(MockGameSeedData.blitzQuestions.length, greaterThanOrEqualTo(15));
    expect(MockGameSeedData.pairLevelXp.fold<int>(0, (a, b) => a + b), 320);
    expect(MockGameSeedData.blitzCheckpointXp.fold<int>(0, (a, b) => a + b), 70);
    expect(
      MockGameSeedData.trueFalseCheckpointXp.fold<int>(0, (a, b) => a + b),
      55,
    );
  });

  testWidgets('FeaturedGameFab in live mode never falls back to mock games',
      (tester) async {
    final kv = MemoryKeyValueStore();
    final apiAuth = ApiAuthRepository(
      store: kv,
      httpClient: MockClient((_) async => http.Response('{}', 404)),
      syncPostLoginWithServer: false,
    );
    final progress = LocalProgressRepository(store: kv, auth: apiAuth);
    final catalog = MockCatalogRepository(progressRepository: progress);
    final rewards =
        LocalRewardRepository(store: kv, auth: apiAuth, catalog: catalog);

    final emptyDeps = AppDependencies(
      rewards: rewards,
      authRepository: apiAuth,
      catalogRepository: catalog,
      quizRepository: MockQuizRepository(),
      progressRepository: progress,
      themeController: ThemeController(store: kv),
      highlightStore: kv,
      gamesRepository: _StubGamesRepo(null, fail: true),
    );

    const disabledLiveBoard = LeaderboardBoardData(
      period: LeaderboardPeriod.weekly,
      entries: [],
      isMock: false,
      pairChallengeEnabled: false,
    );

    await tester.pumpWidget(AppScope(
      dependencies: emptyDeps,
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: AppShellScope(
          selectedIndex: 2,
          selectTab: (_) {},
          child: const Scaffold(
            body: Center(child: FeaturedGameFab(board: disabledLiveBoard)),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('+320 XP'), findsNothing);
    expect(find.byKey(const Key('featured_fab_BLITZ')), findsNothing);

    final blitzCatalog = GameCatalog(
      trackId: 't-1',
      timezone: 'Asia/Baku',
      serverTime: DateTime.utc(2027, 1, 4),
      globalKillSwitch: false,
      fabXpAttemptsUsed: 0,
      fabXpAttemptsCap: 5,
      fabXpAttemptsRemaining: 5,
      practiceXpSessionsUsed: 0,
      practiceXpSessionsCap: 3,
      postCapPracticeAllowed: true,
      xpBoostActive: false,
      leaderboardFab: const GameConfig(
        gameCode: GameCode.blitz,
        title: 'Sürətli Blitz',
        placement: GamePlacement.leaderboardFab,
        eligibilityState: EligibilityState.available,
        energyCost: 10,
        timeLimitSec: 105,
        graceSec: 3,
        levelCount: 3,
        levelTargets: [4, 8, 12],
        levelXp: [10, 20, 40],
        maxXp: 70,
        xpBoostEligible: true,
        entranceAnimationEnabled: false,
        timeBoostEnabled: true,
        timeBoostAddSec: 30,
        timeBoostPriceDiamonds: 10,
        contentReady: true,
        publishedCount: 15,
        minRequired: 15,
      ),
    );

    final liveBlitzDeps = AppDependencies(
      rewards: rewards,
      authRepository: apiAuth,
      catalogRepository: catalog,
      quizRepository: MockQuizRepository(),
      progressRepository: progress,
      themeController: ThemeController(store: kv),
      highlightStore: kv,
      gamesRepository: _StubGamesRepo(blitzCatalog),
    );

    await tester.pumpWidget(AppScope(
      key: const ValueKey('live_blitz'),
      dependencies: liveBlitzDeps,
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: AppShellScope(
          selectedIndex: 2,
          selectTab: (_) {},
          child: const Scaffold(
            body: Center(child: FeaturedGameFab(board: disabledLiveBoard)),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('featured_fab_BLITZ')), findsOneWidget);
    expect(find.text('+70 XP'), findsOneWidget);
  });

  testWidgets('GameTimerBadge formats and GameIntroScreen holds timer paused',
      (tester) async {
    expect(GameTimerBadge.format(const Duration(seconds: 105)), '1:45');
    expect(GameTimerBadge.format(const Duration(seconds: 90)), '1:30');

    var continued = false;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      home: GameIntroScreen(
        timeLimit: const Duration(seconds: 105),
        accentColor: const Color(0xFF7B3FE4),
        speechText: 'Başladıq! Bu tapşırıq üçün 1:45 vaxtın var.',
        onContinue: () => continued = true,
        onClose: () {},
      ),
    ));
    expect(find.text('1:45'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('1:45'), findsOneWidget);
    await tester.tap(find.text('DAVAM ET'));
    expect(continued, isTrue);
  });

  testWidgets('ExitSheet, Blitz, TrueFalse render cleanly at 360x690',
      (tester) async {
    final deps = await _buildDeps(now: DateTime.utc(2027, 1, 8));
    tester.view.physicalSize = const Size(360, 690);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(AppScope(
      dependencies: deps,
      child: MaterialApp(theme: AppTheme.dark(), home: const BlitzGameScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Sürətli Blitz'), findsOneWidget);
    expect(find.text('BAŞLA'), findsOneWidget);

    await tester.pumpWidget(AppScope(
      dependencies: deps,
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: const TrueFalseGameScreen(placement: GamePlacement.leaderboardFab),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Doğru / Yanlış'), findsOneWidget);

    await tester.pumpWidget(AppScope(
      dependencies: deps,
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: Builder(
            builder: (ctx) => TextButton(
              onPressed: () => showGameExitSheet(
                ctx,
                levelNumber: 2,
                tierRewards: const [30, 35, 40],
                completedInTier: 1,
              ),
              child: const Text('OPEN_EXIT'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('OPEN_EXIT'));
    await tester.pumpAndSettle();
    expect(find.text('GERİ QAYIT'), findsOneWidget);
    expect(find.text('ÇIX'), findsOneWidget);
  });

  test(
      'ApiGamesRepository handles bare-list in-progress, questionId, statementId/text, and begin-timer',
      () async {
    final kv = MemoryKeyValueStore();
    final auth = MockAuthRepository(store: kv);
    await auth.signInWithGoogle();
    final seenPaths = <String>[];
    final client = ApiClient(
      tokenProvider: () => 'tok',
      httpClient: MockClient((req) async {
        seenPaths.add('${req.method} ${req.url.path}');
        if (req.url.path.endsWith('/attempts/in-progress')) {
          return http.Response(
            jsonEncode([
              {
                'attemptId': 'att-1',
                'gameCode': 'BLITZ',
                'placement': 'LEADERBOARD_FAB',
                'sessionMode': 'RANKED_FAB',
                'status': 'IN_PROGRESS',
                'timerBegun': false,
                'serverTime': '2027-01-02T10:00:00Z',
                'startedAt': '2027-01-02T10:00:00Z',
                'expiresAt': '2027-01-02T10:02:48Z',
                'timeLimitSec': 105,
                'graceSec': 3,
                'attemptXp': 10,
                'payload': {
                  'questions': [
                    {
                      'questionId': 'q-uuid-1',
                      'text': '1 bayt neçə bitdir?',
                      'options': [
                        {'label': 'A', 'text': '4'},
                        {'label': 'B', 'text': '8'},
                      ],
                    },
                  ],
                  'statements': [
                    {
                      'statementId': 'st-uuid-1',
                      'text': 'RAM uçucu yaddaşdır.',
                    },
                  ],
                },
              },
            ]),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (req.url.path.endsWith('/attempts/att-1/begin-timer')) {
          return http.Response(
            jsonEncode({
              'attemptId': 'att-1',
              'gameCode': 'BLITZ',
              'placement': 'LEADERBOARD_FAB',
              'sessionMode': 'RANKED_FAB',
              'status': 'IN_PROGRESS',
              'timerBegun': true,
              'serverTime': '2027-01-02T10:00:05Z',
              'startedAt': '2027-01-02T10:00:05Z',
              'expiresAt': '2027-01-02T10:01:53Z',
              'timeLimitSec': 105,
              'graceSec': 3,
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response('{}', 404);
      }),
    );

    final repo = ApiGamesRepository(client: client, store: kv, auth: auth);
    final list = await repo.getInProgressAttempts();
    expect(list, hasLength(1));
    expect(list.first.questions.first.id, 'q-uuid-1');
    expect(list.first.statements.first.id, 'st-uuid-1');
    expect(list.first.statements.first.statementText, 'RAM uçucu yaddaşdır.');
    expect(list.first.timerBegun, isFalse);
    expect(list.first.attemptXp, 10);

    final begun = await repo.beginTimer('att-1');
    expect(begun.timerBegun, isTrue);
    expect(begun.serverTime, DateTime.utc(2027, 1, 2, 10, 0, 5));
    expect(seenPaths, [
      'GET /api/v1/games/attempts/in-progress',
      'POST /api/v1/games/attempts/att-1/begin-timer',
    ]);
  });
}
