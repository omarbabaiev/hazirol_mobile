// Run independently with flutter test --no-pub tool/audit/lent_test.dart.
// Each assertion describes the desired behavior of the API-backed UI.
import 'dart:async';
import 'package:hazirol_mobile/data/api/api_extras_repository.dart';
import 'package:hazirol_mobile/core/design_system/widgets/network_image_view.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/feed/api_feed_view.dart';
import 'package:hazirol_mobile/features/feed/izi_like_burst.dart';

const author = SocialPerson(userId: 'a', displayName: 'Aysel');
SocialDailyQuestion question(String id, {bool answered = false}) =>
    SocialDailyQuestion(
        questionId: id,
        text: 'Question $id',
        options: const [
          SocialDailyOption(label: 'A', text: 'First'),
          SocialDailyOption(label: 'B', text: 'Second')
        ],
        answered: answered,
        correct: answered ? true : null,
        selectedLabel: answered ? 'A' : null,
        correctLabel: answered ? 'A' : null);
SocialPost post(String id, {bool daily = false}) => SocialPost(
    id: id,
    type: daily ? 'DAILY_QUESTION' : 'WEEKLY_XP',
    author: author,
    title: 'Post $id',
    dailyQuestion: daily ? question(id) : null);

class _Support extends Fake implements ApiExtrasRepository {
  final messages = <String>[];
  @override
  Future<void> sendSupportMessage(
      {required String message, String? subject}) async {
    messages.add(message);
  }
}

class _Social extends Fake implements ApiSocialRepository {
  SocialFeedPage first = SocialFeedPage(items: [post('1', daily: true)]);
  final next = Completer<SocialFeedPage>();
  final answer = Completer<SocialDailyQuestion>();
  int submissions = 0;
  bool failFeed = false;
  bool failAnswer = false;
  int kudosCalls = 0;
  int pageRequests = 0;
  final kudos = Completer<({bool kudosByMe, int kudosCount})>();
  @override
  Future<({bool kudosByMe, int kudosCount})> toggleKudos(String postId) {
    kudosCalls++;
    return kudos.future;
  }

  @override
  Future<List<SocialPerson>> searchUsers(String query,
      {int page = 0, int size = 20}) async {
    if (query == 'ay') return [author];
    throw Exception('offline');
  }

  int unread = 0;
  bool offline = false;
  List<SocialStoryGroup> stories = [];
  @override
  Future<SocialFeedPage> getFeed({String? cursor, int size = 20}) async {
    if (failFeed) throw Exception('offline');
    if (cursor == null) return first;
    pageRequests++;
    return next.future;
  }

  @override
  Future<List<SocialStoryGroup>> getStories() async => stories;
  @override
  Future<void> markStorySeen(String storyId) async {}
  @override
  Future<SocialActivityFeed> getActivity({int page = 0, int size = 30}) async {
    if (offline) throw Exception('offline');
    return SocialActivityFeed(unreadCount: unread, items: const []);
  }

  @override
  Future<SocialDailyQuestion> answerDailyQuestion(
      String postId, String selectedLabel) {
    submissions++;
    if (failAnswer) throw Exception("timeout");
    return answer.future;
  }

  @override
  Future<List<SocialPerson>> getFollowing(String userId,
          {int page = 0, int size = 30}) async =>
      [author.copyWith(isFollowing: true)];
  @override
  Future<List<SocialPerson>> getSuggestions() async =>
      const [SocialPerson(userId: 'b', displayName: 'Murad')];
}

Future<void> _open(WidgetTester t, _Social social,
    {Size size = const Size(390, 1000),
    _Support? support,
    ValueChanged<int>? selectTab}) async {
  await t.binding.setSurfaceSize(size);
  addTearDown(() => t.binding.setSurfaceSize(null));
  final store = MemoryKeyValueStore();
  final auth = MockAuthRepository(store: store);
  await auth.signInWithGoogle();
  final progress = LocalProgressRepository(store: store, auth: auth);
  final catalog = MockCatalogRepository(progressRepository: progress);
  final deps = AppDependencies(
      rewards:
          LocalRewardRepository(store: store, auth: auth, catalog: catalog),
      authRepository: auth,
      catalogRepository: catalog,
      quizRepository: MockQuizRepository(),
      progressRepository: progress,
      themeController: ThemeController(store: store),
      extrasRepository: support,
      socialRepository: social);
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
                  child: ApiFeedView(social: social)))));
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
    await t.tap(find.text('Dost tap'));
    await t.pumpAndSettle();
    expect(find.text('Murad'), findsOneWidget);
    await t.tap(find.text('İzlədiklərim'));
    await t.pumpAndSettle();
    expect(find.text('Aysel'), findsOneWidget);
  });
  testWidgets('Replacing a question resets the selected option', (t) async {
    final s = _Social();
    await _open(t, s);
    await t.tap(find.text('First'));
    await t.pumpAndSettle();
    s.first = SocialFeedPage(items: [post('2', daily: true)]);
    await refresh(t);
    expect(find.text('Question 2'), findsOneWidget);
    expect(
        t.widget<TactileButton>(find.byType(TactileButton)).onPressed, isNull);
  });
  testWidgets('Late answer must not overwrite a different question', (t) async {
    final s = _Social();
    await _open(t, s);
    await t.tap(find.text('First'));
    await t.pumpAndSettle();
    await t.tap(find.text('Yoxla (+10 XP)'));
    await t.pump(const Duration(milliseconds: 400));
    expect(s.submissions, 1);
    s.first = SocialFeedPage(items: [post('2', daily: true)]);
    await refresh(t);
    expect(find.text('Question 2'), findsOneWidget);
    s.answer.complete(question('1', answered: true));
    await t.pumpAndSettle();
    expect(find.text('Post 2'), findsOneWidget);
    expect(find.text('Question 2'), findsOneWidget);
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
  testWidgets('Activity outage preserves the unread badge', (t) async {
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
  testWidgets('Weekly XP story fits 320 x 568 with large type', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final s = _Social()
      ..first = const SocialFeedPage(items: [])
      ..stories = const [
        SocialStoryGroup(author: author, allSeen: false, stories: [
          SocialStoryItem(
              id: 'story',
              type: 'WEEKLY_XP',
              title: 'Aysel bu həftə 1200 XP qazandı!')
        ])
      ];
    await _open(t, s, size: const Size(320, 568));
    await t.tap(find.text('Aysel'));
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
    await t.tap(find.text('Dost tap'));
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
    final s = _Social()..first = SocialFeedPage(items: [post('1')]);
    await _open(t, s);
    expect(find.textContaining('Təbrik'), findsNothing);
    await t.tap(find.text('0'));
    await t.pump();
    expect(find.text('1'), findsOneWidget);
    expect(s.kudosCalls, 1);
    await t.tap(find.text('1'));
    await t.pump();
    expect(find.text('0'), findsOneWidget);
    await t.tap(find.text('0'));
    await t.pump();
    expect(find.text('1'), findsOneWidget);
    expect(s.kudosCalls, 1);
    s.kudos.complete((kudosByMe: true, kudosCount: 1));
    await t.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    expect(s.kudosCalls, 1);
  });
  testWidgets(
      'Double-tap anywhere likes optimistically and replays burst when already liked',
      (t) async {
    final s = _Social()..first = SocialFeedPage(items: [post('1')]);
    await _open(t, s);
    await t.tap(find.text('Aysel'));
    await t.pump(const Duration(milliseconds: 60));
    await t.tap(find.text('Aysel'));
    await t.pump();
    expect(find.text('1'), findsOneWidget);
    expect(s.kudosCalls, 1);
    expect(t.widget<IziLikeBurst>(find.byType(IziLikeBurst)).burstId, 1);
    s.kudos.complete((kudosByMe: true, kudosCount: 1));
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
  testWidgets('An answered daily question cannot be submitted again',
      (t) async {
    final s = _Social();
    await _open(t, s);
    await t.tap(find.text('First'));
    await t.pumpAndSettle();
    s.answer.complete(question('1', answered: true));
    await t.tap(find.text('Yoxla (+10 XP)'));
    await t.pumpAndSettle();
    expect(s.submissions, 1);
    expect(find.text('Əla, düzdür!'), findsOneWidget);
    expect(find.text('Yoxla (+10 XP)'), findsNothing);
  });

  testWidgets('Post menu mutes a person and feed settings restore them',
      (t) async {
    final s = _Social()..first = SocialFeedPage(items: [post('1')]);
    await _open(t, s);
    await t.tap(find.byTooltip('Paylaşım seçimləri'));
    await t.pumpAndSettle();
    await t.tap(find.text('Səssizə al'));
    await t.pumpAndSettle();
    expect(find.text('Post 1'), findsNothing);
    expect(s.mutedPeople.keys, contains('a'));
    await t.tap(find.byTooltip('Lent ayarları'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Səssizdən çıxar'));
    await t.pumpAndSettle();
    await t.tap(find.text('Bağla'));
    await t.pumpAndSettle();
    expect(find.text('Post 1'), findsOneWidget);
  });
  test('Local block survives restart, is reversible and account-scoped',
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
  testWidgets('Reported post includes selected reason and identifiers',
      (t) async {
    final s = _Social()..first = SocialFeedPage(items: [post('1')]);
    final support = _Support();
    await _open(t, s, support: support);
    await t.tap(find.byTooltip('Paylaşım seçimləri'));
    await t.pumpAndSettle();
    await t.tap(find.text('Şikayət et'));
    await t.pumpAndSettle();
    await t.tap(find.text('Spam'));
    await t.pumpAndSettle();
    expect(support.messages.single, contains('userId=a'));
    expect(support.messages.single, contains('postId=1'));
    expect(support.messages.single, contains('Spam'));
  });
  testWidgets('Question and choice images must load before submission',
      (t) async {
    final s = _Social()
      ..first = SocialFeedPage(items: [
        post('1').copyWith(
            dailyQuestion: SocialDailyQuestion.fromJson({
          'questionId': 'q',
          'text': 'Choose',
          'imageUrl': 'invalid://question',
          'options': [
            {'label': 'A', 'text': 'First', 'imageUrl': 'invalid://option'},
            {'label': 'B', 'text': 'Second'}
          ],
        }))
      ]);
    await _open(t, s);
    expect(find.byType(NetworkImageView), findsNWidgets(2));
    await t.tap(find.text('First'));
    await t.pumpAndSettle();
    expect(
        t.widget<TactileButton>(find.byType(TactileButton)).onPressed, isNull);
    expect(s.submissions, 0);
  });
  test('Billing option schema and duplicate labels are rejected', () {
    for (final options in [
      [
        {'target': 'FULL_MONTHLY'},
        {'target': 'FULL_YEARLY'}
      ],
      [
        {'label': 'A', 'text': '1'},
        {'label': 'A', 'text': '2'}
      ],
    ]) {
      expect(
          SocialDailyQuestion.fromJson(
              {'questionId': 'q', 'text': '?', 'options': options}).valid,
          isFalse);
    }
  });
  testWidgets('Daily answer links back to the learning tab', (t) async {
    final s = _Social()
      ..first = SocialFeedPage(items: [
        post('1', daily: true)
            .copyWith(dailyQuestion: question('1', answered: true))
      ]);
    int? selected;
    await _open(t, s, selectTab: (i) => selected = i);
    await t.tap(find.text('Məşqə davam et'));
    await t.pumpAndSettle();
    expect(selected, 0);
  });

  testWidgets('An uncertain answer requires reconciliation before resubmission',
      (t) async {
    final s = _Social();
    await _open(t, s);
    s.failFeed = true;
    s.failAnswer = true;
    await t.tap(find.text('First'));
    await t.pumpAndSettle();
    await t.tap(find.text('Yoxla (+10 XP)'));
    await t.pumpAndSettle();
    expect(s.submissions, 1);
    expect(find.text('Yoxla (+10 XP)'), findsNothing);
    s.failFeed = false;
    s.first = SocialFeedPage(items: [
      post('1', daily: true)
          .copyWith(dailyQuestion: question('1', answered: true))
    ]);
    await t.tap(find.text('Vəziyyəti yenilə'));
    await t.pumpAndSettle();
    expect(find.text('Əla, düzdür!'), findsOneWidget);
    expect(s.submissions, 1);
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
  test('Inconsistent answered payload does not expose an invented result', () {
    final payload = {
      'questionId': 'q',
      'text': '?',
      'options': [
        {'label': 'A', 'text': '1'},
        {'label': 'B', 'text': '2'}
      ],
      'answered': true,
      'selectedLabel': 'B',
      'correctLabel': 'A'
    };
    expect(SocialDailyQuestion.fromJson(payload).valid, isFalse);
    expect(SocialDailyQuestion.fromJson({...payload, 'correct': true}).valid,
        isFalse);
    expect(SocialDailyQuestion.fromJson({...payload, 'correct': false}).valid,
        isTrue);
  });
}
