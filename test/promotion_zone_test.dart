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
  _StubLeaderboardRepository(this.data);
  final LeaderboardBoardData data;

  @override
  Future<LeaderboardBoardData> getBoard(LeaderboardPeriod period) async => data;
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

  List<LeaderboardEntry> makeEntries(int count, {String? meId}) => [
        for (var i = 1; i <= count; i++)
          LeaderboardEntry(
            id: 'u$i',
            name: 'İstifadəçi $i',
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
    expect(rank11Text.style?.color, AppPalette.dark.muted);
    expect(rank12Text.style?.color, AppPalette.dark.muted);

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
      AppPalette.dark.muted,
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

  testWidgets('Hides promotion zone in the highest league (İzi)',
      (tester) async {
    final deps = await buildDeps(
      extraXp: 2600,
      board: LeaderboardBoardData(
        period: LeaderboardPeriod.weekly,
        entries: makeEntries(12),
      ),
    );

    await pumpBoard(tester, deps);

    expect(find.text('YÜKSƏLMƏ ZONASI'), findsNothing);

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
}
