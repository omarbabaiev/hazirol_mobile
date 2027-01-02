import 'dart:async';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_style.dart';

import 'package:flutter/services.dart';
import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/features/leaderboard/podium.dart';
import 'package:hazirol_mobile/features/world/recap.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'package:hazirol_mobile/features/leaderboard/leaderboard_screen.dart';

class _StubLeaderboardRepository implements LeaderboardRepository {
  _StubLeaderboardRepository(this.data, {this.onAcknowledge});
  final LeaderboardBoardData data;
  final void Function(String resultId)? onAcknowledge;

  @override
  Future<LeaderboardBoardData> getBoard(LeaderboardPeriod period) async => data;

  @override
  Future<void> acknowledgeResult(String resultId) async {
    onAcknowledge?.call(resultId);
  }
}

void main() {
  Future<QuizAttemptResult> attempt(String id, String quiz) async {
    final questions = await MockQuizRepository().getQuestions(quiz);
    return QuizAttemptResult(
      quizId: quiz,
      topicId: 'inf_t1',
      subjectId: 'sub_inf',
      quizTitle: 'Say sistemləri',
      attemptId: id,
      elapsed: const Duration(seconds: 60),
      answers: [
        for (final q in questions)
          AnsweredQuestion(question: q, selectedOptionId: q.correctOptionId)
      ],
    );
  }

  Future<AppDependencies> buildDeps({
    required LeaderboardBoardData board,
    int extraXp = 0,
  }) async {
    final store = MemoryKeyValueStore();
    final auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle();
    final progress = LocalProgressRepository(
      store: store,
      auth: auth,
      now: () => DateTime(2026, 12, 19, 12),
    );
    final rewards = LocalRewardRepository(
      store: store,
      auth: auth,
      catalog: MockCatalogRepository(progressRepository: progress),
      now: () => DateTime(2026, 12, 19, 12),
    );
    await rewards.checkIn();
    await progress.saveQuizResult(await attempt('a1', 'inf_t1_q1'));
    await progress.saveQuizResult(await attempt('a2', 'inf_t1_q2'));
    if (extraXp > 0) await auth.awardLocalXp(extraXp);

    return AppDependencies(
      authRepository: auth,
      progressRepository: progress,
      catalogRepository: MockCatalogRepository(progressRepository: progress),
      quizRepository: MockQuizRepository(),
      rewards: rewards,
      themeController: ThemeController(store: store),
      leaderboardRepository: _StubLeaderboardRepository(board),
    );
  }

  List<LeaderboardEntry> makeEntries(int count,
          {String? meId, bool avatars = false}) =>
      [
        for (var i = 1; i <= count; i++)
          LeaderboardEntry(
            id: 'u$i',
            name: 'İstifadəçi $i',
            avatar: avatars
                ? AvatarStyle.tryParse({
                    'look': i == 1 ? 1 : 0,
                    'hair': i + 1,
                    'backdrop': i,
                    'shirt': i,
                    'glasses': i == 3 ? 1 : 0
                  })
                : null,
            xp: 1000 - i * 10,
            position: i,
            isCurrentUser: meId == 'u$i',
          ),
      ];

  Future<void> pumpBoard(
    WidgetTester tester,
    AppDependencies deps, {
    ThemeData? theme,
    Size size = const Size(420, 2200),
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: theme ?? AppTheme.dark(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const LeaderboardScreen(),
        ),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 350));
    }
  }

  testWidgets(
      'Renders promotion zone divider between rank 10 and 11 with green/muted ranks in dark mode',
      (tester) async {
    final deps = await buildDeps(
      board: LeaderboardBoardData(
        period: LeaderboardPeriod.weekly,
        entries: makeEntries(12),
      ),
    );

    await pumpBoard(tester, deps, theme: AppTheme.dark());

    final divider = find.text('YÜKSƏLMƏ ZONASI');
    expect(divider, findsOneWidget);

    final rank10Y = tester.getCenter(find.text('10')).dy;
    final dividerY = tester.getCenter(divider).dy;
    final rank11Y = tester.getCenter(find.text('11')).dy;

    expect(dividerY, greaterThan(rank10Y));
    expect(dividerY, lessThan(rank11Y));

    final rank9Text = tester.widget<Text>(find.text('9'));
    final rank10Text = tester.widget<Text>(find.text('10'));
    final rank11Text = tester.widget<Text>(find.text('11'));
    final rank12Text = tester.widget<Text>(find.text('12'));
    final dividerText = tester.widget<Text>(divider);

    expect(rank9Text.style?.color, AppPalette.dark.success);
    expect(rank10Text.style?.color, AppPalette.dark.success);
    expect(dividerText.style?.color, AppPalette.dark.success);
    expect(rank11Text.style?.color, AppColors.iziOrange);
    expect(rank12Text.style?.color, AppColors.iziOrange);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Uses accessible green in dark mode', (tester) async {
    final deps = await buildDeps(
      board: LeaderboardBoardData(
        period: LeaderboardPeriod.weekly,
        entries: makeEntries(12),
      ),
    );

    await pumpBoard(tester, deps, theme: AppTheme.dark());

    expect(
      tester.widget<Text>(find.text('YÜKSƏLMƏ ZONASI')).style?.color,
      AppPalette.dark.success,
    );
    expect(
      tester.widget<Text>(find.text('10')).style?.color,
      AppPalette.dark.success,
    );
    expect(
      tester.widget<Text>(find.text('11')).style?.color,
      AppColors.iziOrange,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Places divider after tied rank 10 entries', (tester) async {
    final entries = [
      ...makeEntries(10),
      const LeaderboardEntry(
        id: 'u10b',
        name: 'İstifadəçi 10B',
        xp: 900,
        position: 10,
      ),
      const LeaderboardEntry(
        id: 'u11',
        name: 'İstifadəçi 11',
        xp: 850,
        position: 11,
      ),
    ];
    final deps = await buildDeps(
      board: LeaderboardBoardData(
        period: LeaderboardPeriod.weekly,
        entries: entries,
      ),
    );

    await pumpBoard(tester, deps);

    final dividerY = tester.getCenter(find.text('YÜKSƏLMƏ ZONASI')).dy;
    final tiedRankY = tester.getCenter(find.text('İstifadəçi 10B')).dy;
    final belowRankY = tester.getCenter(find.text('İstifadəçi 11')).dy;

    expect(dividerY, greaterThan(tiedRankY));
    expect(dividerY, lessThan(belowRankY));

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Places divider below last row when fewer than 11 entries',
      (tester) async {
    final deps = await buildDeps(
      board: LeaderboardBoardData(
        period: LeaderboardPeriod.weekly,
        entries: makeEntries(5),
      ),
    );

    await pumpBoard(tester, deps);

    final divider = find.text('YÜKSƏLMƏ ZONASI');
    expect(divider, findsOneWidget);
    expect(
      tester.getCenter(divider).dy,
      greaterThan(tester.getCenter(find.text('İstifadəçi 5')).dy),
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Places divider before unlisted current user outside top 10',
      (tester) async {
    final deps = await buildDeps(
      board: LeaderboardBoardData(
        period: LeaderboardPeriod.weekly,
        entries: makeEntries(5),
        myPosition: 15,
        myXp: 120,
      ),
    );

    await pumpBoard(tester, deps);

    final dividerY = tester.getCenter(find.text('YÜKSƏLMƏ ZONASI')).dy;
    final fifthY = tester.getCenter(find.text('İstifadəçi 5')).dy;
    final myRankY = tester.getCenter(find.text('15')).dy;

    expect(dividerY, greaterThan(fifthY));
    expect(dividerY, lessThan(myRankY));

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Hides promotion zone and shows demotion zone in the highest league (İzi)',
      (tester) async {
    final deps = await buildDeps(
      board: LeaderboardBoardData(
        period: LeaderboardPeriod.weekly,
        myRankTier: 'IZI',
        promotionZoneSize: 0,
        demotionZoneSize: 5,
        entries: makeEntries(12),
      ),
    );

    await pumpBoard(tester, deps);

    expect(find.textContaining('YÜKSƏLMƏ ZONASI'), findsNothing);
    expect(find.text('DÜŞMƏ ZONASI · SON 5'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Highlights current user tile in promotion zone', (tester) async {
    final promoDeps = await buildDeps(
      board: LeaderboardBoardData(
        period: LeaderboardPeriod.weekly,
        myRankTier: 'GOLD',
        promotionZoneSize: 5,
        demotionZoneSize: 3,
        entries: makeEntries(10, meId: 'u2'),
      ),
    );
    await pumpBoard(tester, promoDeps);
    final promoName = tester.widget<Text>(find.text('İstifadəçi 2'));
    final promoXp = tester.widget<Text>(find.text('980 XP'));
    final promoTile = tester.widget<Material>(
      find
          .ancestor(
            of: find.text('İstifadəçi 2'),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(promoTile.color, const Color(0xFF202F36));
    expect(promoName.style?.color, AppPalette.dark.success);
    expect(promoXp.style?.color, AppPalette.dark.success);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Highlights current user tile in demotion zone', (tester) async {
    final demoDeps = await buildDeps(
      board: LeaderboardBoardData(
        period: LeaderboardPeriod.weekly,
        myRankTier: 'GOLD',
        promotionZoneSize: 3,
        demotionZoneSize: 3,
        entries: makeEntries(10, meId: 'u9'),
      ),
    );
    await pumpBoard(tester, demoDeps);
    final demoName = tester.widget<Text>(find.text('İstifadəçi 9'));
    final demoXp = tester.widget<Text>(find.text('910 XP'));
    final demoRank = tester.widget<Text>(find.text('9'));
    final demoTile = tester.widget<Material>(
      find
          .ancestor(
            of: find.text('İstifadəçi 9'),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(demoTile.color, const Color(0xFF202F36));
    expect(demoName.style?.color, AppPalette.dark.error);
    expect(demoXp.style?.color, AppPalette.dark.error);
    expect(demoRank.style?.color, AppPalette.dark.error);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Renders NOT_JOINED Duolingo state before first weekly XP',
      (tester) async {
    final deps = await buildDeps(
      board: const LeaderboardBoardData(
        status: LeagueBoardStatus.notJoined,
        myRankTier: 'SILVER',
        promotionZoneSize: 12,
        demotionZoneSize: 5,
        entries: [],
      ),
    );

    await pumpBoard(tester, deps);

    expect(find.text('Gümüş liqası'), findsOneWidget);
    expect(find.text('Bu həftənin liqasına qoşul'), findsOneWidget);
    expect(find.text('MƏŞQƏ BAŞLA'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Shows Weekly League Result dialog and acknowledges on continue',
      (tester) async {
    final acknowledged = <String>[];
    final deps = await buildDeps(
      board: LeaderboardBoardData(
        myRankTier: 'GOLD',
        promotionZoneSize: 10,
        demotionZoneSize: 5,
        entries: makeEntries(12),
        pendingResult: const WeeklyLeagueResult(
          resultId: 'res-w52',
          weekId: '2026-W52',
          fromTier: 'SILVER',
          toTier: 'GOLD',
          outcome: LeagueOutcome.promoted,
          finalPosition: 2,
          finalXp: 910,
          cohortMemberCount: 30,
          rewardDiamonds: 20,
        ),
      ),
    );
    final trackedDeps = AppDependencies(
      authRepository: deps.authRepository,
      progressRepository: deps.progressRepository,
      catalogRepository: deps.catalogRepository,
      quizRepository: deps.quizRepository,
      rewards: deps.rewards,
      themeController: deps.themeController,
      leaderboardRepository: _StubLeaderboardRepository(
        await deps.leaderboardRepository.getBoard(LeaderboardPeriod.weekly),
        onAcknowledge: acknowledged.add,
      ),
    );

    await pumpBoard(tester, trackedDeps);

    expect(find.text('Qızıl liqasına yüksəldin!'), findsOneWidget);
    expect(find.text('+20 almaz mükafatı'), findsOneWidget);
    await tester.tap(find.text('DAVAM ET'));
    await tester.pumpAndSettle();
    expect(acknowledged, ['res-w52']);
    expect(find.text('Qızıl liqasına yüksəldin!'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('No layout overflow at narrow width and large text scale',
      (tester) async {
    final deps = await buildDeps(
      board: LeaderboardBoardData(
        period: LeaderboardPeriod.weekly,
        entries: makeEntries(12),
      ),
    );

    await pumpBoard(
      tester,
      deps,
      size: const Size(320, 900),
      textScale: 1.6,
    );

    final divider = find.text('YÜKSƏLMƏ ZONASI');
    await tester.scrollUntilVisible(
      divider,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pump();

    expect(divider, findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'Podium waits for the rankings tab, opens daily and replays on demand',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    const channel = MethodChannel('hazirol/sounds');
    final sounds = <String>[];
    final audioStarted = Completer<void>();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      if (call.arguments == Sfx.podium.path) {
        sounds.add(call.method);
        if (call.method == 'play') await audioStarted.future;
      }
      return null;
    });
    Sfx.enabled.value = true;
    addTearDown(() {
      Sfx.enabled.value = false;
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });
    final deps = await buildDeps(
        board: LeaderboardBoardData(
            period: LeaderboardPeriod.weekly,
            entries: makeEntries(4, meId: 'u2', avatars: true)));
    final user = deps.authRepository.currentUser!;
    final now = BakuClock.now();
    await rememberBoard(
        deps.profileStore,
        '${user.accountKey}|${user.activeTrackId}',
        podiumSnapshot(
            const LeaderboardBoardData(
                period: LeaderboardPeriod.weekly,
                entries: [
                  LeaderboardEntry(
                      id: 'old', name: 'Aylin', xp: 700, position: 1)
                ]),
            now.subtract(const Duration(days: 7)))!,
        now.subtract(const Duration(days: 7)));
    Future<void> select(int index, {bool settle = true}) async {
      await tester.pumpWidget(AppScope(
          dependencies: deps,
          child: MaterialApp(
              theme: AppTheme.dark(),
              home: AppShellScope(
                  selectedIndex: index,
                  selectTab: (_) {},
                  child: const LeaderboardScreen()))));
      if (settle) await tester.pumpAndSettle();
    }

    await select(0);
    expect(find.byType(Podium), findsNothing);
    expect(sounds, isEmpty);
    await select(2, settle: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Həftənin podiumu'), findsOneWidget);
    expect(tester.getSize(find.byType(Podium)), tester.view.physicalSize);
    expect(find.byType(LeaderboardScreen), findsNothing);
    expect(find.text('Sənin yerin · 2'), findsOneWidget);
    expect(sounds, ['play']);
    final bronze = find.text('İstifadəçi 3');
    expect(find.byIcon(Icons.replay_rounded), findsNothing);
    final close = find.byTooltip('Bağla');
    expect(close, findsNothing);
    final waiting = tester.getCenter(bronze);
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.getCenter(bronze), waiting);
    audioStarted.complete();
    await tester.idle();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2800));
    expect(tester.getCenter(bronze).dy, lessThan(waiting.dy));
    expect(close, findsNothing);
    expect(find.text('PAYLAŞ'), findsNothing);
    await tester.pump(const Duration(milliseconds: 350));
    expect(close.hitTestable(), findsOneWidget);
    expect(tester.getCenter(close).dx, lessThan(60));
    expect(find.text('PAYLAŞ').hitTestable(), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Ötən həftə'), findsNothing);
    await tester.tap(find.byTooltip('Bağla'));
    await tester.pumpAndSettle();
    expect(sounds, ['play', 'stop']);
    Sfx.enabled.value = false;
    await tester.tap(find.byTooltip('Podium'));
    await tester.pumpAndSettle();
    expect(find.byType(Podium), findsOneWidget);
    expect(sounds, ['play', 'stop']);
    await tester.tap(find.text('PAYLAŞ'));
    await tester.pumpAndSettle();
    expect(find.text('Həftənin liderləri'), findsOneWidget);
    expect(find.textContaining('Mənim yerim · 2'), findsOneWidget);
    final card = find.byKey(const ValueKey('podium-share'));
    Finder inside(Finder finder) => find.descendant(of: card, matching: finder);
    expect(inside(find.byType(MemberAvatar)), findsNWidgets(3));
    final crown = inside(find.byWidgetPredicate(
        (w) => w is AppSvgIcon && w.asset == AppIconAssets.crown));
    expect(crown, findsOneWidget);
    Offset place(int rank) => tester.getCenter(inside(find.text('$rank')));
    expect(place(2).dx, lessThan(place(1).dx));
    expect(place(3).dx, greaterThan(place(1).dx));
    expect(tester.getCenter(crown).dx, closeTo(place(1).dx, 1));
    const shareChannel = MethodChannel('izi/share');
    Uint8List? bytes;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(shareChannel,
        (call) async {
      bytes = call.arguments['png'] as Uint8List;
      return 'saved';
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(shareChannel, null));
    await tester.tap(find.text('Saxla'));
    for (var i = 0; i < 60 && bytes == null; i++) {
      await tester.pump();
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
    }
    final png = ByteData.sublistView(bytes!);
    expect(png.getUint32(16), 1080);
    expect(png.getUint32(20), 1080);
    await tester.pumpAndSettle();
    bytes = null;
    await tester.tap(find.text('Instagram'));
    await tester.pump();
    expect(find.byKey(const ValueKey('podium-story')), findsOneWidget);
    for (var i = 0; i < 60 && bytes == null; i++) {
      await tester.pump();
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
    }
    final story = ByteData.sublistView(bytes!);
    expect(story.getUint32(16), 1080);
    expect(story.getUint32(20), 1920);
    await tester.pumpAndSettle();
    expect(card, findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Bağla'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
