import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/app/hazirol_app.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/streak/friend_streak_milestone.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lottie/lottie.dart';

Map<String, dynamic> _post(String id,
        {String author = 'friend',
        int days = 14,
        String type = 'STREAK_MILESTONE',
        bool reacted = false,
        int hours = 1}) =>
    {
      'id': id,
      'type': type,
      'value': days,
      'kudosByMe': reacted,
      'author': {'userId': author, 'displayName': 'Aysel', 'isFollowing': true},
      'createdAt': DateTime.now()
          .toUtc()
          .subtract(Duration(hours: hours))
          .toIso8601String(),
    };

class _Server {
  final posts = [_post('personal')];
  final reactions = <http.Request>[];
  Completer<void>? loading;
  Completer<void>? sending;
  bool fail = false;
  bool offline = false;
  bool invite = false;
  int feedReads = 0;

  Future<http.Response> respond(http.Request request) async {
    http.Response ok(Object value) => http.Response(jsonEncode(value), 200,
        headers: {'content-type': 'application/json; charset=utf-8'});
    switch (request.url.path) {
      case '/api/v1/social/friend-streaks':
        return ok([
          {
            'id': 'shared',
            'partner': {'userId': 'friend', 'displayName': 'Aysel'},
            'status': invite ? 'PENDING' : 'ACTIVE',
            'isIncomingRequest': invite,
            'streakCount': 4,
          }
        ]);
      case '/api/v1/social/feed':
        feedReads++;
        await loading?.future;
        return ok({'items': posts});
      case '/api/v1/social/posts/personal/kudos':
        reactions.add(request);
        await sending?.future;
        if (offline) throw http.ClientException('Offline');
        return ok({
          'postId': 'personal',
          'kudosByMe': !fail,
          'kudosCount': fail ? 0 : 1,
          'myReaction': 'CELEBRATE'
        });
      default:
        return ok([]);
    }
  }
}

Future<AppDependencies> _app(_Server server,
    {KeyValueStore? profileStore}) async {
  final store = MemoryKeyValueStore();
  final auth = MockAuthRepository(store: store);
  await auth.signInWithGoogle();
  final progress = LocalProgressRepository(store: store, auth: auth);
  final catalog = MockCatalogRepository(progressRepository: progress);
  final social = ApiSocialRepository(
      client: ApiClient(
          tokenProvider: () => 'test', httpClient: MockClient(server.respond)));
  social.bindViewer(store, auth.currentUser!.id);
  return AppDependencies(
    rewards: LocalRewardRepository(store: store, auth: auth, catalog: catalog),
    authRepository: auth,
    catalogRepository: catalog,
    quizRepository: MockQuizRepository(),
    progressRepository: progress,
    themeController: ThemeController(store: store),
    socialRepository: social,
    highlightStore: profileStore ?? store,
  );
}

// The hidden feed's loading indicator doesn't settle.
Future<void> _advance(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 650));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1000));
}

Future<void> _open(WidgetTester tester, AppDependencies deps) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 568);
  addTearDown(tester.view.reset);
  await (FontLoader('IziRounded')
        ..addFont(rootBundle.load('assets/fonts/IziRounded-Regular.ttf'))
        ..addFont(rootBundle.load('assets/fonts/IziRounded-Bold.ttf')))
      .load();
  await tester.pumpWidget(HazirolApp(dependencies: deps));
  await _advance(tester);
  await _advance(tester);
}

void main() {
  final sheet = find.byType(FriendStreakMilestoneSheet);
  final send = find.text('TƏBRİK ET');
  final done = find.text('TƏBRİK ETDİN');
  final confetti = find.descendant(of: sheet, matching: find.byType(Lottie));

  testWidgets('reacts once to the personal milestone, even on repeated taps',
      (tester) async {
    final server = _Server()..sending = Completer();
    final deps = await _app(server);
    await _open(tester, deps);
    expect(find.textContaining('Aysel 14'), findsOneWidget);
    expect(confetti, findsNothing);
    await tester.tap(send);
    await tester.pump();
    await tester.tap(find.text('GÖNDƏRİLİR…'));
    await tester.pump();
    expect(server.reactions.single.method, 'PUT');
    expect(
        server.reactions.single.url.queryParameters['reaction'], 'CELEBRATE');
    expect(done, findsNothing);
    server.sending!.complete();
    await _advance(tester);
    expect(done, findsOneWidget);
    expect(confetti, findsOneWidget);
    expect(deps.socialRepository!.socialRevision.value, 1);
    await tester.tap(done);
    await tester.tap(find.text('BAĞLA'));
    await _advance(tester);
    expect(server.reactions, hasLength(1));
    expect(sheet, findsNothing);
  });

  testWidgets('filters hidden, old, own, invalid and already reacted posts',
      (tester) async {
    final server = _Server();
    final deps = await _app(server);
    deps.socialRepository!.setBlockedFlagLocally(
        const SocialPerson(userId: 'hidden', displayName: 'Anar'), true);
    server.posts
      ..clear()
      ..addAll([
        _post('blocked', author: 'hidden'),
        _post('self', author: deps.authRepository.currentUser!.id),
        _post('old', hours: 25),
        _post('invalid', days: 0),
        _post('xp', type: 'WEEKLY_XP'),
        _post('sent', reacted: true)
      ]);
    await _open(tester, deps);
    expect(server.feedReads, 1);
    expect(sheet, findsNothing);
  });

  testWidgets('dismissal does not react or show the same post after remount',
      (tester) async {
    final server = _Server();
    final deps = await _app(server);
    await _open(tester, deps);
    expect(sheet, findsOneWidget);
    await tester.drag(sheet, const Offset(0, 420));
    await _advance(tester);
    expect(sheet, findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await _open(tester, await _app(server, profileStore: deps.profileStore));
    expect(server.feedReads, 2);
    expect(sheet, findsNothing);
    expect(server.reactions, isEmpty);
  });

  testWidgets('can retry a rejected reaction with reduced motion',
      (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final server = _Server()..fail = true;
    await _open(tester, await _app(server));
    await tester.tap(send);
    await _advance(tester);
    expect(find.textContaining('Təbrik göndərilmədi'), findsOneWidget);
    expect(done, findsNothing);
    server.fail = false;
    await tester.tap(send);
    await _advance(tester);
    expect(done, findsOneWidget);
    expect(server.reactions, hasLength(2));
    expect(confetti, findsNothing);
  });

  testWidgets('network failures keep the sheet open for retry', (tester) async {
    final server = _Server()..offline = true;
    await _open(tester, await _app(server));
    await tester.tap(send);
    await _advance(tester);
    expect(find.textContaining('Təbrik göndərilmədi'), findsOneWidget);
    expect(done, findsNothing);
    server.offline = false;
    await tester.tap(send);
    await _advance(tester);
    expect(done, findsOneWidget);
  });

  testWidgets('pending invitations take priority and dismiss without chaining',
      (tester) async {
    final server = _Server()..invite = true;
    await _open(tester, await _app(server));
    expect(find.text('QƏBUL ET'), findsOneWidget);
    await tester.tapAt(const Offset(120, 40));
    await _advance(tester);
    expect(sheet, findsNothing);
    expect(server.feedReads, 0);
  });

  testWidgets('late feed response never covers another route', (tester) async {
    final server = _Server()..loading = Completer();
    await _open(tester, await _app(server));
    expect(server.feedReads, 1);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await _advance(tester);
    server.loading!.complete();
    await _advance(tester);
    expect(sheet, findsNothing);
    nav.pop();
    await _advance(tester);
    await _advance(tester);
    expect(sheet, findsOneWidget);
  });
}
