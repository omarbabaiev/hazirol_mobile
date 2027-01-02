import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/feed/api_feed_view.dart';
import 'package:hazirol_mobile/features/feed/feed_reaction.dart';
import 'package:hazirol_mobile/features/feed/post_comments_sheet.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _partner = SocialPerson(userId: 'u2', displayName: 'Aysel');

class _FakeSocial extends Fake implements ApiSocialRepository {
  List<SocialPost> posts = const [];
  List<SocialPerson> suggestions = const [];
  List<FriendStreakItem> streaks = const [];
  List<SocialPerson> following = const [];
  List<SocialComment> comments = [];
  Completer<
      ({
        bool kudosByMe,
        int kudosCount,
        String? myReaction,
        Map<String, int> reactionCounts,
      })>? pendingKudos;
  bool failKudos = false;
  ApiException? addCommentError;
  final addedComments = <String>[];
  String? nudgedId;
  String? openedProfileId;
  int kudosCalls = 0;

  @override
  Future<SocialFeedPage> getFeed({String? cursor, int size = 20}) async =>
      SocialFeedPage(items: posts);

  @override
  Future<SocialFeedHead> getFeedHead() async => SocialFeedHead(
        latestPostId: posts.isEmpty ? null : posts.first.id,
        unreadCount: 0,
      );

  @override
  Future<List<SocialPerson>> getSuggestions() async => suggestions;
  @override
  Future<List<String>> getHiddenSuggestions() async => [];
  @override
  Future<void> hideSuggestion(String userId) async {
    suggestions = suggestions.where((e) => e.userId != userId).toList();
  }
  @override
  Future<List<SocialPerson>> searchUsers(String query, {int page = 0, int size = 20}) async =>
      suggestions.where((e) => e.displayName.contains(query)).toList();
  @override
  Future<FollowResult> follow(String userId) async {
    following = [...following, suggestions.firstWhere((e) => e.userId == userId)];
    return FollowResult(userId: userId, isFollowing: true, followingCount: 0, followerCount: 1);
  }

  @override
  Future<List<FriendStreakItem>> getFriendStreaks() async => streaks;

  @override
  Future<List<SocialPerson>> getFollowing(
    String userId, {
    int page = 0,
    int size = 30,
  }) async =>
      following;

  @override
  Future<void> nudgeFriendStreak(String streakId) async {
    nudgedId = streakId;
  }

  @override
  Future<void> muteUser(String userId) async {}

  @override
  Future<void> blockUser(String userId) async {}

  @override
  Future<PublicUserProfile> getPublicProfile(String userId) async {
    openedProfileId = userId;
    return PublicUserProfile(userId: userId, displayName: 'Aysel');
  }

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
  }) async {
    kudosCalls++;
    if (pendingKudos != null && !pendingKudos!.isCompleted) {
      return pendingKudos!.future;
    }
    if (failKudos) {
      throw const ApiException(message: 'Server xətası', status: 400);
    }
    final code = given ? (reaction ?? 'LOVE') : null;
    return (
      kudosByMe: given,
      kudosCount: given ? 1 : 0,
      myReaction: code,
      reactionCounts: code == null ? const <String, int>{} : {code: 1},
    );
  }

  @override
  Future<List<SocialComment>> getComments(
    String postId, {
    int page = 0,
    int size = 20,
  }) async =>
      List.of(comments);

  @override
  Future<SocialComment> addComment(String postId, String text) async {
    if (addCommentError != null) throw addCommentError!;
    addedComments.add(text);
    final created = SocialComment(
      id: 'c${comments.length + 1}',
      postId: postId,
      author: _partner,
      text: text,
      canDelete: true,
    );
    comments.add(created);
    return created;
  }
}

Future<void> _mountFeed(
  WidgetTester tester,
  _FakeSocial social, {
  Size size = const Size(390, 844),
  double textScale = 1.0,
  ValueChanged<int>? selectTab,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  if (textScale != 1.0) {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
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
  await tester.pumpWidget(
    AppScope(
      dependencies: deps,
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: AppShellScope(
          selectedId: 'feed',
          selectedIndex: 3,
          selectTab: selectTab ?? (_) {},
          child: ApiFeedView(social: social),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Friend slots rise into discovery. Search, follow and return update the feed',
    (tester) async {
      final social = _FakeSocial()
        ..following = const [_partner, _partner]
        ..suggestions = const [
          SocialPerson(
            userId: 'u3',
            displayName: 'Tural Əliyev',
            username: 'tural',
          ),
          SocialPerson(userId: 'u4', displayName: 'Leyla'),
          SocialPerson(userId: 'u5', displayName: 'Kamran'),
        ];
      await _mountFeed(tester, social);
      expect(find.byTooltip('Dost tap'), findsNWidgets(4));
      await tester.tap(find.byTooltip('Dost tap').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      final option = find.text('Adla axtar');
      final during = tester.getCenter(option).dy;
      await tester.pumpAndSettle();
      expect(during, greaterThan(tester.getCenter(option).dy));
      expect(find.text('Kontaktlardan tap'), findsOneWidget);
      expect(find.text('Profil linkin'), findsOneWidget);
      await tester.tap(find.byTooltip('Gizlət').first);
      await tester.pumpAndSettle();
      expect(find.text('Tural Əliyev'), findsNothing);
      await tester.tap(option);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final sliding = tester.getCenter(find.byType(TextField)).dx;
      await tester.pumpAndSettle();
      expect(sliding, greaterThan(tester.getCenter(find.byType(TextField)).dx));
      await tester.enterText(find.byType(TextField), 'Ley');
      await tester.pumpAndSettle();
      expect(find.text('Kamran'), findsNothing);
      await tester.tap(find.byTooltip('İzlə'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('İzləməni dayandır'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Leyla'), findsNothing);
      await tester.tap(find.byKey(const Key('friend_discovery_close')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('friend-u4')), findsOneWidget);
      expect(find.byTooltip('Dost tap'), findsNWidgets(3));
      await tester.tap(find.byKey(const ValueKey('friend-u4')));
      await tester.pumpAndSettle();
      expect(social.openedProfileId, 'u4');
    },
  );

  testWidgets(
    'Profile code copies a profile link and closes on compact screens',
    (tester) async {
      await _mountFeed(
        tester,
        _FakeSocial(),
        size: const Size(320, 568),
        textScale: 1.5,
      );
      await tester.tap(find.byTooltip('Dost tap').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profil linkin'));
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Profili açmaq üçün QR kodu skan et'),
        findsOneWidget,
      );
      String? copied;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = call.arguments['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await tester.ensureVisible(find.text('Kopyala'));
      await tester.tap(find.text('Kopyala'));
      await tester.pumpAndSettle();
      expect(copied, startsWith('https://hazirol.az/'));
      expect(copied, isNot(contains('?ref=')));
      expect(find.text('Profil linki kopyalandı'), findsOneWidget);
      expect(find.text('Kopyala'), findsNothing);
      expect(find.text('Adla axtar'), findsOneWidget);
    },
  );

  testWidgets('Read permission only on tap, limited contacts match locally', (
    tester,
  ) async {
    const channel = MethodChannel('flutter_contacts');
    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'permissions.request') {
        expect(call.arguments['type'], 'read');
        return 'limited';
      }
      return [
        {
          'id': '1',
          'displayName': 'Tural Əliyev',
          'phones': [
            {
              'number': '5550101',
              'label': {'label': 'mobile'},
            },
          ],
        },
        {
          'id': '2',
          'displayName': 'Leyla',
          'phones': [
            {
              'number': '5550102',
              'label': {'label': 'mobile'},
            },
          ],
        },
      ];
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await _mountFeed(
      tester,
      _FakeSocial()
        ..suggestions = const [
          SocialPerson(userId: 'u3', displayName: 'Tural Əliyev'),
          SocialPerson(userId: 'u4', displayName: 'Leyla'),
        ],
    );
    await tester.tap(find.byTooltip('Dost tap').last);
    await tester.pumpAndSettle();
    expect(calls, isEmpty);
    await tester.tap(find.text('Kontaktlardan tap'));
    await tester.pumpAndSettle();
    expect(calls, ['permissions.request', 'crud.getAll']);
    expect(find.text('Adı uyğun gələnlər (1)'), findsOneWidget);
    expect(find.byTooltip('SMS ilə dəvət et'), findsNWidgets(2));
    expect(find.byTooltip('İzlə'), findsOneWidget);
  });

  testWidgets(
    'Add remains on screen after scrolling friends and denied permission never reads contacts',
    (tester) async {
      const channel = MethodChannel('flutter_contacts');
      final messenger = tester.binding.defaultBinaryMessenger;
      final permission = Completer<String>();
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        return permission.future;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await _mountFeed(
        tester,
        _FakeSocial()
          ..following = List.generate(
            8,
            (i) => SocialPerson(userId: 'u$i', displayName: 'User $i'),
          ),
      );
      final add = find.byTooltip('Dost tap');
      final before = tester.getCenter(add);
      await tester.drag(
        find.byKey(const ValueKey('friend-u2')),
        const Offset(-200, 0),
      );
      await tester.pumpAndSettle();
      expect(tester.getCenter(add), before);
      await tester.tap(add);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kontaktlardan tap'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.bySemanticsLabel('Yüklənir'), findsOneWidget);
      permission.complete('denied');
      await tester.pumpAndSettle();
      expect(calls, ['permissions.request']);
      expect(find.text('Ayarları aç'), findsOneWidget);
      expect(find.text('Linklə dəvət et'), findsOneWidget);
    },
  );

  test('HUNDRED and CHEER aliases, reactions/reactionCounts, body/text and subjectId/topicId parse', () async {
    expect(FeedReaction.cheer.apiCode, 'HUNDRED');
    expect(FeedReaction.tryParse('HUNDRED'), FeedReaction.cheer);
    expect(FeedReaction.tryParse('CHEER'), FeedReaction.cheer);
    expect(
      FeedReaction.topReactions({'CHEER': 2, 'HUNDRED': 3, 'LOVE': 1}),
      [FeedReaction.cheer, FeedReaction.love],
    );
    expect(
      FeedReaction.applyOptimistic(
        {'CHEER': 2},
        previous: 'HUNDRED',
        next: 'LOVE',
      ),
      {'HUNDRED': 1, 'LOVE': 1},
    );

    final postFromReactions = SocialPost.fromJson({
      'id': 'p1',
      'type': 'DAILY_QUESTION',
      'author': {'userId': 'u1', 'displayName': 'Aysel'},
      'title': 'Günün sualı',
      'subjectId': 'sub-1',
      'topicId': 'top-1',
      'kudosByMe': true,
      'myReaction': 'CHEER',
      'reactions': {'CHEER': 4, 'LOVE': 2},
      'dailyQuestion': {
        'questionId': 'q1',
        'text': 'Sual?',
        'subjectId': 'sub-2',
        'topicId': 'top-2',
        'options': [
          {'label': 'A', 'text': '1'},
          {'label': 'B', 'text': '2'},
        ],
      },
    });
    expect(postFromReactions.subjectId, 'sub-1');
    expect(postFromReactions.topicId, 'top-1');
    expect(postFromReactions.reactionCounts, {'CHEER': 4, 'LOVE': 2});
    expect(postFromReactions.dailyQuestion?.subjectId, 'sub-2');
    expect(postFromReactions.dailyQuestion?.topicId, 'top-2');

    final postFromCounts = SocialPost.fromJson({
      'id': 'p2',
      'type': 'WEEKLY_XP',
      'author': {'userId': 'u1', 'displayName': 'Aysel'},
      'title': 'XP',
      'reactionCounts': {'HUNDRED': 5},
      'reactions': {'LOVE': 1},
    });
    expect(postFromCounts.reactionCounts, {'HUNDRED': 5});

    final commentBody = SocialComment.fromJson({
      'id': 'c1',
      'postId': 'p1',
      'author': {'userId': 'u1', 'displayName': 'Aysel'},
      'body': 'Əla!',
    });
    expect(commentBody.text, 'Əla!');

    final client = ApiClient(
      tokenProvider: () => 'tok',
      httpClient: MockClient((request) async {
        return http.Response(
          jsonEncode({
            'postId': 'p1',
            'kudosByMe': true,
            'kudosCount': 3,
            'myReaction': 'HUNDRED',
            'reactions': {'HUNDRED': 2, 'LOVE': 1},
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    final repo = ApiSocialRepository(client: client);
    final res = await repo.setKudos('p1', given: true, reaction: 'HUNDRED');
    expect(res.reactionCounts, {'HUNDRED': 2, 'LOVE': 1});
  });

  testWidgets('Comments enforce 140 chars, block URLs, send quick chips, show MUTUAL_FRIENDS_ONLY and open profile',
      (tester) async {
    final social = _FakeSocial()
      ..comments = [
        const SocialComment(
          id: 'c0',
          postId: 'p1',
          author: _partner,
          text: 'İlk şərh',
        ),
      ];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showPostCommentsSheet(
                context,
                social: social,
                postId: 'p1',
                initialCount: 1,
              ),
              child: const Text('Open comments'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open comments'));
    await tester.pumpAndSettle();

    // Limit is 140 characters and remaining counter appears at 100+.
    expect(tester.widget<TextField>(find.byType(TextField)).maxLength, 140);
    await tester.enterText(find.byType(TextField), 'a' * 120);
    await tester.pumpAndSettle();
    expect(find.text('20 simvol qalıb'), findsOneWidget);

    // URL validation blocks sending.
    await tester.enterText(find.byType(TextField), 'Bax https://example.com');
    await tester.tap(find.byTooltip('Göndər'));
    await tester.pumpAndSettle();
    expect(find.text('Şərhdə link (URL) paylaşmaq olmaz.'), findsOneWidget);
    expect(social.addedComments, isEmpty);

    // Quick cheer chip sends in 1 tap.
    await tester.tap(find.text('Əla nəticə! 🔥'));
    await tester.pumpAndSettle();
    expect(social.addedComments, ['Əla nəticə! 🔥']);

    // 403 MUTUAL_FRIENDS_ONLY displays clear message.
    social.addCommentError = const ApiException(
      message: 'Forbidden',
      status: 403,
      code: 'MUTUAL_FRIENDS_ONLY',
    );
    await tester.tap(find.text('Afərin! 👏'));
    await tester.pumpAndSettle();
    expect(
      find.text('Şərh yazmaq üçün qarşılıqlı izləşməlisiniz.'),
      findsWidgets,
    );

    // Tapping author name opens PublicProfileScreen.
    await tester.tap(find.text('Aysel').first);
    await tester.pumpAndSettle();
    expect(social.openedProfileId, 'u2');
  });

  testWidgets('Optimistic reaction rolls back on failure and shows stacked emojis',
      (tester) async {
    final social = _FakeSocial()
      ..posts = const [
        SocialPost(
          id: 'p1',
          type: 'WEEKLY_XP',
          author: _partner,
          title: '500 XP!',
          kudosCount: 5,
          reactionCounts: {'CELEBRATE': 3, 'HUNDRED': 2},
        ),
      ]
      ..failKudos = true;

    await _mountFeed(tester, social);
    expect(find.text('🎉'), findsOneWidget);
    expect(find.text('💯'), findsOneWidget);

    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    // Rolled back to original count after 400 failure.
    expect(find.text('5'), findsOneWidget);
    expect(social.kudosCalls, 1);
  });

  testWidgets('Friend streak card shows my-turn highlight, nudge -> nudged, profile nav and start prompt',
      (tester) async {
    final social = _FakeSocial()
      ..posts = const [
        SocialPost(
          id: 'p1',
          type: 'WEEKLY_XP',
          author: _partner,
          title: '500 XP!',
        ),
      ]
      ..streaks = const [
        FriendStreakItem(
          id: 'fs1',
          partner: _partner,
          status: 'ACTIVE',
          streakCount: 9,
          meDoneToday: false,
          partnerDoneToday: false,
          canNudge: true,
        ),
      ];
    await _mountFeed(tester, social);
    expect(find.text('Bu gün sənin növbəndir'), findsOneWidget);
    await tester.tap(find.text('Xatırlat'));
    await tester.pumpAndSettle();
    expect(social.nudgedId, 'fs1');
    expect(find.text('Xatırladıldı ✓'), findsOneWidget);

    // Tapping streak card opens partner's profile.
    await tester.tap(find.text('Aysel').first);
    await tester.pumpAndSettle();
    expect(social.openedProfileId, 'u2');
  });

  testWidgets('Empty friend streaks with existing friends shows start prompt',
      (tester) async {
    final emptySocial = _FakeSocial()
      ..following = const [_partner]
      ..streaks = const [];
    await _mountFeed(tester, emptySocial);
    expect(find.text('Dost seriyası başlat 🔥'), findsOneWidget);
  });

  testWidgets('Blocking removes author posts, friend avatars and friend streaks immediately',
      (tester) async {
    final social = _FakeSocial()
      ..posts = const [
        SocialPost(
          id: 'p1',
          type: 'WEEKLY_XP',
          author: _partner,
          title: 'Post by Aysel',
        ),
      ]
      ..following = const [_partner]
      ..streaks = const [
        FriendStreakItem(
          id: 'fs1',
          partner: _partner,
          status: 'ACTIVE',
          streakCount: 7,
          meDoneToday: false,
          partnerDoneToday: false,
          canNudge: true,
        ),
      ];
    await _mountFeed(tester, social);
    expect(find.text('Post by Aysel'), findsOneWidget);
    expect(find.text('🔥 7 gün'), findsOneWidget);
    expect(find.byKey(const ValueKey('friend-u2')), findsOneWidget);

    await tester.tap(find.byTooltip('Paylaşım seçimləri'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blokla'));
    await tester.pumpAndSettle();
    expect(find.text('Post by Aysel'), findsNothing);
    expect(find.text('🔥 7 gün'), findsNothing);
    expect(find.byKey(const ValueKey('friend-u2')), findsNothing);
  });

  testWidgets('Answered question post falls back to Subjects tab when topicId absent',
      (tester) async {
    int? selectedTab;
    final social = _FakeSocial()
      ..posts = const [
        SocialPost(
          id: 'dq1',
          type: 'DAILY_QUESTION',
          author: SocialPerson(userId: '', displayName: ''),
          title: 'Günün sualı',
          dailyQuestion: SocialDailyQuestion(
            questionId: 'q1',
            text: '2 + 2 = ?',
            answered: true,
            selectedLabel: 'B',
            correctLabel: 'B',
            correct: true,
            options: [
              SocialDailyOption(label: 'A', text: '3'),
              SocialDailyOption(label: 'B', text: '4'),
            ],
          ),
        ),
      ];
    await _mountFeed(tester, social, selectTab: (idx) => selectedTab = idx);
    expect(find.text('Məşqə davam et'), findsOneWidget);
    await tester.tap(find.text('Məşqə davam et'));
    await tester.pumpAndSettle();
    expect(selectedTab, 0);
  });

  testWidgets('Narrow 320px screen at 2x text scale has no overflow',
      (tester) async {
    final social = _FakeSocial()
      ..posts = const [
        SocialPost(
          id: 'p1',
          type: 'WEEKLY_XP',
          author: _partner,
          title: 'Bu həftə 1200 XP topladı!',
          kudosCount: 12,
          commentCount: 4,
          reactionCounts: {'CELEBRATE': 5, 'HUNDRED': 4, 'LOVE': 3},
        ),
      ]
      ..streaks = const [
        FriendStreakItem(
          id: 'fs1',
          partner: _partner,
          status: 'ACTIVE',
          streakCount: 15,
          meDoneToday: false,
          partnerDoneToday: false,
          canNudge: true,
        ),
      ];
    await _mountFeed(
      tester,
      social,
      size: const Size(320, 640),
      textScale: 2.0,
    );
    expect(tester.takeException(), isNull);
  });
}
