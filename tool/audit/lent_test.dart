// Run independently with fvm flutter test --no-pub tool/audit/lent_test.dart.
// Each assertion describes the desired behavior of the API-backed Feed UI.
import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/feed/api_feed_view.dart';
import 'package:hazirol_mobile/features/feed/izi_like_burst.dart';
import 'package:hazirol_mobile/features/feed/question_image_card.dart';
import 'package:hazirol_mobile/features/feed/social_controls.dart';

const author = SocialPerson(userId: 'a', displayName: 'Aysel');

SocialDailyQuestion question(String id) => SocialDailyQuestion(
      questionId: id,
      text: 'Question $id',
      options: const [
        SocialDailyOption(label: 'A', text: 'First'),
        SocialDailyOption(label: 'B', text: 'Second'),
      ],
    );

SocialPost post(String id, {bool daily = false, int commentCount = 0}) =>
    SocialPost(
      id: id,
      type: daily ? 'DAILY_QUESTION' : 'WEEKLY_XP',
      author: daily ? const SocialPerson(userId: '', displayName: '') : author,
      title: 'Post $id',
      commentCount: commentCount,
      dailyQuestion: daily ? question(id) : null,
    );

class _Social extends Fake implements ApiSocialRepository {
  SocialFeedPage first = SocialFeedPage(items: [post('1', daily: true)]);
  final next = Completer<SocialFeedPage>();
  Completer<
      ({
        bool kudosByMe,
        int kudosCount,
        String? myReaction,
        Map<String, int> reactionCounts,
      })>? kudos;
  bool failFeed = false;
  bool offline = false;
  int unread = 0;
  int kudosCalls = 0;
  int pageRequests = 0;
  int headCalls = 0;
  int getPostCalls = 0;
  String? lastReaction;
  String? reportedReason;
  String? reportedPostId;
  List<FriendStreakItem> friendStreaks = const [];
  final comments = <SocialComment>[];
  String? nudgedId;

  @override
  Future<
      ({
        bool kudosByMe,
        int kudosCount,
        String? myReaction,
        Map<String, int> reactionCounts,
      })> setKudos(
    String postId, {
    required bool given,
    String? reaction,
  }) {
    kudosCalls++;
    lastReaction = given ? (reaction ?? 'LOVE') : null;
    if (kudos != null && !kudos!.isCompleted) {
      return kudos!.future;
    }
    return Future.value((
      kudosByMe: given,
      kudosCount: given ? 1 : 0,
      myReaction: lastReaction,
      reactionCounts:
          lastReaction == null ? const <String, int>{} : {lastReaction!: 1},
    ));
  }

  @override
  Future<List<SocialPerson>> searchUsers(String query,
      {int page = 0, int size = 20}) async {
    if (query == 'ay') return [author];
    throw Exception('offline');
  }

  @override
  Future<SocialFeedPage> getFeed({String? cursor, int size = 20}) async {
    if (failFeed) throw Exception('offline');
    if (cursor == null) return first;
    pageRequests++;
    return next.future;
  }

  @override
  Future<SocialFeedHead> getFeedHead() async {
    headCalls++;
    if (offline) throw Exception('offline');
    return SocialFeedHead(
      latestPostId: first.items.isEmpty ? null : first.items.first.id,
      unreadCount: unread,
    );
  }

  @override
  Future<SocialPost?> getPost(String postId) async {
    getPostCalls++;
    return first.items.where((p) => p.id == postId).firstOrNull;
  }

  @override
  Future<List<FriendStreakItem>> getFriendStreaks() async => friendStreaks;

  @override
  Future<void> nudgeFriendStreak(String streakId) async {
    nudgedId = streakId;
  }

  @override
  Future<List<SocialComment>> getComments(String postId,
          {int page = 0, int size = 20}) async =>
      List.of(comments);

  @override
  Future<SocialComment> addComment(String postId, String text) async {
    final c = SocialComment(
      id: 'c${comments.length + 1}',
      postId: postId,
      author: author,
      text: text,
      canDelete: true,
    );
    comments.add(c);
    return c;
  }

  @override
  Future<void> deleteComment(String postId, String commentId) async {
    comments.removeWhere((c) => c.id == commentId);
  }

  @override
  Future<void> muteUser(String userId) async {}

  @override
  Future<void> unmuteUser(String userId) async {}

  @override
  Future<void> blockUser(String userId) async {}

  @override
  Future<void> unblockUser(String userId) async {}

  @override
  Future<List<BlockedUser>> getBlockedUsers() async => const [];

  @override
  Future<void> reportUser(
    String userId, {
    required String reasonCode,
    required String source,
    String? targetPostId,
    String? note,
  }) async {
    reportedReason = reasonCode;
    reportedPostId = targetPostId;
  }

  @override
  Future<List<SocialPerson>> getFollowing(String userId,
          {int page = 0, int size = 30}) async =>
      [author.copyWith(isFollowing: true)];

  @override
  Future<List<SocialPerson>> getSuggestions() async =>
      const [SocialPerson(userId: 'b', displayName: 'Murad')];
}

Future<void> _open(
  WidgetTester t,
  _Social social, {
  Size size = const Size(390, 1000),
  ValueChanged<int>? selectTab,
}) async {
  await t.binding.setSurfaceSize(size);
  addTearDown(() => t.binding.setSurfaceSize(null));
  final store = MemoryKeyValueStore();
  final auth = MockAuthRepository(store: store);
  await auth.signInWithGoogle();
  final progress = LocalProgressRepository(store: store, auth: auth);
  final catalog = MockCatalogRepository(progressRepository: progress);
  final deps = AppDependencies(
    rewards: LocalRewardRepository(store: store, auth: auth, catalog: catalog),
    authRepository: auth,
    catalogRepository: catalog,
    quizRepository: MockQuizRepository(),
    progressRepository: progress,
    themeController: ThemeController(store: store),
    socialRepository: social,
  );
  await t.pumpWidget(AppScope(
    dependencies: deps,
    child: MaterialApp(
      theme: AppTheme.dark(),
      home: selectTab == null
          ? ApiFeedView(social: social)
          : AppShellScope(
              selectedId: 'feed',
              selectedIndex: 3,
              selectTab: selectTab,
              child: ApiFeedView(social: social),
            ),
    ),
  ));
  await t.pumpAndSettle();
}

Future<void> refresh(WidgetTester t) async {
  await t.drag(find.byType(CustomScrollView), const Offset(0, 430));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('Following includes users absent from suggestions', (t) async {
    final s = _Social()..first = const SocialFeedPage(items: []);
    await _open(t, s);
    await t.tap(find.byTooltip('Dost tap').first);
    await t.pumpAndSettle();
    expect(find.text('Murad'), findsOneWidget);
    await t.tap(find.byKey(const Key('friend_discovery_close')));
    await t.pumpAndSettle();
    await t.tap(find.text('Dost seriyası başlat 🔥'));
    await t.pumpAndSettle();
    expect(find.text('Aysel'), findsOneWidget);
  });

  testWidgets('Daily question renders automatically as a non-interactive image card',
      (t) async {
    final s = _Social();
    await _open(t, s);
    expect(find.byType(QuestionImageCard), findsOneWidget);
    expect(find.textContaining('Yoxla'), findsNothing);
    s.first = SocialFeedPage(items: [post('2', daily: true)]);
    await refresh(t);
    expect(find.byType(QuestionImageCard), findsOneWidget);
  });

  testWidgets('Overlapping cursor pages show each post once', (t) async {
    final s = _Social()
      ..first = SocialFeedPage(items: [post('1')], nextCursor: 'more');
    await _open(t, s);
    s.next.complete(SocialFeedPage(items: [post('1'), post('2')]));
    await t.tap(find.text('Daha çox göstər'));
    await t.pumpAndSettle();
    expect(find.text('Post 2'), findsOneWidget);
    expect(find.text('Post 1'), findsOneWidget);
  });

  testWidgets('Feed head outage preserves the unread badge', (t) async {
    final s = _Social()..unread = 4;
    await _open(t, s);
    final badge = find.bySemanticsLabel(RegExp('4 oxunmamış'));
    expect(badge, findsOneWidget);
    s.offline = true;
    s.first = SocialFeedPage(items: [post('2')]);
    await refresh(t);
    expect(find.text('Post 2'), findsOneWidget);
    expect(badge, findsOneWidget);
  });

  testWidgets('Friend discovery fits 320 x 568 with large type', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(t, _Social(), size: const Size(320, 568));
    expect(find.byTooltip('Dost tap'), findsNWidgets(4));
    await t.tap(find.byTooltip('Dost tap').last);
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Murad'), 250, scrollable: find.byType(Scrollable).first);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets('Stale cursor page is ignored after refresh', (t) async {
    final s = _Social()
      ..first = SocialFeedPage(items: [post('1')], nextCursor: 'old');
    await _open(t, s);
    await t.tap(find.text('Daha çox göstər'));
    await t.pump(const Duration(milliseconds: 400));
    expect(s.pageRequests, 1);
    s.first = SocialFeedPage(items: [post('2')]);
    await t.drag(find.byType(CustomScrollView), const Offset(0, 430));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.pump();
    expect(find.text('Post 2'), findsOneWidget);
    s.next.complete(SocialFeedPage(items: [post('3')]));
    await t.pumpAndSettle();
    expect(find.text('Post 2'), findsOneWidget);
    expect(find.text('Post 3'), findsNothing);
  });

  testWidgets('Search outage does not show previous results under new query',
      (t) async {
    final s = _Social()..first = const SocialFeedPage(items: []);
    await _open(t, s);
    await t.tap(find.byTooltip('Dost tap').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Adla axtar'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'ay');
    await t.pumpAndSettle();
    expect(find.text('Aysel'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'ra');
    await t.pumpAndSettle();
    expect(find.text('Aysel'), findsNothing);
  });

  testWidgets('Kudos updates optimistically and coalesces pending taps',
      (t) async {
    final s = _Social()
      ..first = SocialFeedPage(items: [post('1')])
      ..kudos = Completer();
    await _open(t, s);
    await t.tap(find.text('0').first);
    await t.pump();
    expect(find.text('1'), findsOneWidget);
    expect(s.kudosCalls, 1);
    await t.tap(find.text('1').first);
    await t.pump();
    expect(find.text('0'), findsNWidgets(2)); // kudos + comment count
    await t.tap(find.text('0').first);
    await t.pump();
    expect(find.text('1'), findsOneWidget);
    expect(s.kudosCalls, 1);
    s.kudos!.complete((
      kudosByMe: true,
      kudosCount: 1,
      myReaction: 'LOVE',
      reactionCounts: const {'LOVE': 1},
    ));
    await t.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    expect(s.kudosCalls, 1);
  });

  testWidgets(
      'Double-tap anywhere likes optimistically and replays burst when already liked',
      (t) async {
    final s = _Social()
      ..first = SocialFeedPage(items: [post('1')])
      ..kudos = Completer();
    await _open(t, s);
    await t.tap(find.text('Aysel').last);
    await t.pump(const Duration(milliseconds: 60));
    await t.tap(find.text('Aysel').last);
    await t.pump();
    expect(find.text('1'), findsOneWidget);
    expect(s.kudosCalls, 1);
    expect(t.widget<IziLikeBurst>(find.byType(IziLikeBurst)).burstId, 1);
    s.kudos!.complete((
      kudosByMe: true,
      kudosCount: 1,
      myReaction: 'LOVE',
      reactionCounts: const {'LOVE': 1},
    ));
    await t.pumpAndSettle();
    await t.tap(find.text('Post 1'));
    await t.pump(const Duration(milliseconds: 60));
    await t.tap(find.text('Post 1'));
    await t.pump();
    expect(find.text('1'), findsOneWidget);
    expect(s.kudosCalls, 1);
    expect(t.widget<IziLikeBurst>(find.byType(IziLikeBurst)).burstId, 2);
    await t.pumpAndSettle();
  });

  testWidgets('Long-press slide selects reaction and releases without lift',
      (t) async {
    final s = _Social()..first = SocialFeedPage(items: [post('1')]);
    await _open(t, s);
    final pos = t.getCenter(find.text('Post 1'));
    final g = await t.startGesture(pos);
    await t.pump(kLongPressTimeout + const Duration(milliseconds: 120));
    await g.moveTo(t.getCenter(find.text('👏')));
    await t.pump(const Duration(milliseconds: 80));
    expect(find.text('Afərin!'), findsOneWidget);
    await g.up();
    await t.pumpAndSettle();
    expect(s.lastReaction, 'HIGH_FIVE');
  });

  testWidgets('Feed header omits settings icon; post menu mutes and controls restore',
      (t) async {
    final s = _Social()..first = SocialFeedPage(items: [post('1')]);
    await _open(t, s);
    expect(find.byTooltip('Lent ayarları'), findsNothing);
    await t.tap(find.byTooltip('Paylaşım seçimləri'));
    await t.pumpAndSettle();
    await t.tap(find.text('Səssizə al'));
    await t.pumpAndSettle();
    expect(find.text('Post 1'), findsNothing);
    expect(s.mutedPeople.keys, contains('a'));
    unawaited(showSocialControls(t.element(find.byType(ApiFeedView)), s));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Səssizdən çıxar'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Bağla'));
    await t.pumpAndSettle();
    expect(find.text('Post 1'), findsOneWidget);
  });

  test('Block preference survives restart, is reversible and account-scoped',
      () async {
    final store = MemoryKeyValueStore();
    final s = _Social()..bindViewer(store, 'x');
    await s.setVisibility(author, block: true, enabled: true);
    final next = _Social()..bindViewer(store, 'x');
    expect(next.blockedIds, contains('a'));
    expect(next.hidesPosts('a'), isTrue);
    next.bindViewer(store, 'y');
    expect(next.hidesPosts('a'), isFalse);
    next.bindViewer(store, 'x');
    await next.setVisibility(author, block: true, enabled: false);
    expect(next.blockedIds, isEmpty);
  });

  testWidgets('Reported post calls structured server report API', (t) async {
    final s = _Social()..first = SocialFeedPage(items: [post('1')]);
    await _open(t, s);
    await t.tap(find.byTooltip('Paylaşım seçimləri'));
    await t.pumpAndSettle();
    await t.tap(find.text('Şikayət et'));
    await t.pumpAndSettle();
    await t.tap(find.text('Spam'));
    await t.pumpAndSettle();
    expect(s.reportedReason, 'SPAM');
    expect(s.reportedPostId, '1');
  });

  testWidgets('Comments sheet loads, adds, deletes and syncs post count',
      (t) async {
    final s = _Social()..first = SocialFeedPage(items: [post('1')]);
    await _open(t, s);
    await t.tap(find.byIcon(Icons.chat_bubble_outline_rounded));
    await t.pumpAndSettle();
    expect(find.text('Hələ şərh yoxdur. İlk təbriki sən yaz!'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Afərin sənə!');
    await t.tap(find.byTooltip('Göndər'));
    await t.pumpAndSettle();
    expect(find.text('Afərin sənə!'), findsOneWidget);
    expect(find.text('Şərhlər (1)'), findsOneWidget);
    await t.tap(find.byTooltip('Bağla'));
    await t.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('Friend streak strip shows active streak and sends nudge',
      (t) async {
    final s = _Social()
      ..first = SocialFeedPage(items: [post('1')])
      ..friendStreaks = const [
        FriendStreakItem(
          id: 'fs1',
          partner: author,
          status: 'ACTIVE',
          streakCount: 12,
          meDoneToday: true,
          partnerDoneToday: false,
          canNudge: true,
        ),
      ];
    await _open(t, s);
    expect(find.text('🔥 12 gün'), findsOneWidget);
    await t.tap(find.text('Xatırlat'));
    await t.pumpAndSettle();
    expect(s.nudgedId, 'fs1');
  });

  testWidgets('Unfollow removes cards even if the next read fails', (t) async {
    final s = _Social()..first = SocialFeedPage(items: [post('1')]);
    await _open(t, s);
    expect(find.text('Post 1'), findsOneWidget);
    s.failFeed = true;
    s.notifySocialChanged(userId: 'a', following: false);
    await t.pumpAndSettle();
    expect(find.text('Post 1'), findsNothing);
    s.failFeed = false;
    s.notifySocialChanged(userId: 'a', following: true);
    await t.pumpAndSettle();
    expect(find.text('Post 1'), findsOneWidget);
  });

  test('Billing option schema and duplicate labels are rejected', () {
    for (final options in [
      [
        {'target': 'FULL_MONTHLY'},
        {'target': 'FULL_YEARLY'},
      ],
      [
        {'label': 'A', 'text': '1'},
        {'label': 'A', 'text': '2'},
      ],
    ]) {
      expect(
        SocialDailyQuestion.fromJson({
          'questionId': 'q',
          'text': '?',
          'options': options,
        }).valid,
        isFalse,
      );
    }
  });
}
