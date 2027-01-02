import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/app/hazirol_app.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_style.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'package:hazirol_mobile/features/streak/friend_streak_invite_art.dart';

const _invite = FriendStreakItem(
  id: 'request',
  partner: SocialPerson(userId: 'friend', displayName: 'Aysel'),
  status: 'PENDING',
  isIncomingRequest: true,
);

class _Social extends Fake implements ApiSocialRepository {
  List<FriendStreakItem> items = [_invite];
  int checks = 0;
  Completer<List<FriendStreakItem>>? loading;
  Completer<FriendStreakItem>? accepting;
  final accepted = <String>[];
  final declined = <String>[];

  @override
  Future<List<FriendStreakItem>> getFriendStreaks() async {
    checks++;
    return loading?.future ?? Future.value(items);
  }

  @override
  Future<FriendStreakItem> acceptFriendStreak(String streakId) async {
    accepted.add(streakId);
    return accepting?.future ?? Future.value(_invite);
  }

  @override
  Future<void> endFriendStreak(String streakId) async {
    declined.add(streakId);
  }
}

Future<AppDependencies> _deps(_Social social) async {
  WidgetsBinding.instance
      .handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  final store = MemoryKeyValueStore();
  final auth = MockAuthRepository(store: store);
  await auth.signInWithGoogle();
  final progress = LocalProgressRepository(store: store, auth: auth);
  final catalog = MockCatalogRepository(progressRepository: progress);
  social.bindViewer(store, auth.currentUser!.id);
  return AppDependencies(
    rewards: LocalRewardRepository(store: store, auth: auth, catalog: catalog),
    authRepository: auth,
    catalogRepository: catalog,
    quizRepository: MockQuizRepository(),
    progressRepository: progress,
    themeController: ThemeController(store: store),
    socialRepository: social,
    highlightStore: store,
  );
}

Future<void> _open(WidgetTester tester, _Social social,
    {Size size = const Size(390, 844)}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await (FontLoader('IziRounded')
        ..addFont(rootBundle.load('assets/fonts/IziRounded-Regular.ttf'))
        ..addFont(rootBundle.load('assets/fonts/IziRounded-Bold.ttf')))
      .load();
  await tester.pumpWidget(HazirolApp(dependencies: await _deps(social)));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 650));
  await _advance(tester);
}

// The offstage feed keeps animating its loading indicator.
Future<void> _advance(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 650));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1500));
}

void main() {
  final art = find.byType(FriendStreakInviteArt);
  final accept = find.text('QƏBUL ET');
  final decline = find.text('YOX, SAĞ OL');

  testWidgets('waits for the path to return, then joins both avatars',
      (tester) async {
    final social = _Social()..loading = Completer();
    await _open(tester, social);
    expect(social.checks, 1);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Lesson'))));
    await _advance(tester);
    social.loading!.complete([_invite]);
    await _advance(tester);
    expect(art, findsNothing);

    nav.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final avatars =
        find.descendant(of: art, matching: find.byType(MemberAvatar));
    expect(avatars, findsOneWidget);
    await _advance(tester);
    expect(avatars, findsNWidgets(2));
    expect(find.textContaining('Aysel'), findsOneWidget);
    await tester.tap(accept);
    await _advance(tester);
    expect(social.accepted, ['request']);
    expect(social.declined, isEmpty);
    expect(social.socialRevision.value, 1);
    expect(art, findsNothing);
    await tester.pump(const Duration(seconds: 4));
    await _advance(tester);
  });

  testWidgets('decline sends only the pending incoming request id',
      (tester) async {
    final social = _Social()
      ..items = [
        const FriendStreakItem(
            id: 'outgoing', partner: _partner, status: 'PENDING'),
        const FriendStreakItem(
            id: 'active',
            partner: _partner,
            status: 'ACTIVE',
            isIncomingRequest: true),
        const FriendStreakItem(
            id: 'blocked',
            partner: _partner,
            status: 'PENDING',
            isIncomingRequest: true),
        _invite,
      ];
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final deps = await _deps(social);
    social.setBlockedFlagLocally(_partner, true);
    await tester.pumpWidget(HazirolApp(dependencies: deps));
    await _advance(tester);
    await tester.pump(const Duration(seconds: 1));
    await _advance(tester);
    await tester.tap(decline);
    await _advance(tester);
    expect(social.declined, ['request']);
    expect(social.accepted, isEmpty);
    expect(art, findsNothing);
  });

  testWidgets('does not cover the More menu and skips motion when requested',
      (tester) async {
    final social = _Social()..items = [];
    await _open(tester, social);
    expect(art, findsNothing);
    await tester.tap(find.byKey(const Key('nav_tab_more')));
    await _advance(tester);
    social.items = [_invite];
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _advance(tester);
    expect(art, findsNothing);
    expect(social.checks, 1);

    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.tapAt(const Offset(180, 100));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump();
    expect(find.descendant(of: art, matching: find.byType(MemberAvatar)),
        findsNWidgets(2));
  });

  testWidgets('dismissal leaves the request pending without prompting again',
      (tester) async {
    final social = _Social();
    await _open(tester, social);
    expect(art, findsOneWidget);
    await tester.drag(art, const Offset(0, 400));
    await _advance(tester);
    expect(art, findsNothing);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await _advance(tester);
    nav.pop();
    await _advance(tester);
    await tester.pump(const Duration(seconds: 1));
    await _advance(tester);
    expect(art, findsNothing);
    expect(social.declined, isEmpty);
    expect(social.accepted, isEmpty);
  });

  testWidgets('serializes responses and lets the user retry after an error',
      (tester) async {
    final social = _Social()..accepting = Completer();
    await _open(tester, social, size: const Size(320, 568));
    await tester.tap(accept);
    await tester.pump();
    await tester.tap(accept);
    await tester.tap(decline);
    expect(social.accepted, ['request']);
    expect(social.declined, isEmpty);
    expect(find.bySemanticsLabel('Göndərilir'), findsOneWidget);
    social.accepting!
        .completeError(const ApiException(message: 'Server xətası'));
    await _advance(tester);
    expect(find.text('Server xətası'), findsOneWidget);
    social.accepting = null;
    await tester.tap(accept);
    await _advance(tester);
    expect(social.accepted, ['request', 'request']);
    expect(art, findsNothing);
    await tester.pump(const Duration(seconds: 4));
    await _advance(tester);
  });
}

const _partner =
    SocialPerson(userId: 'other', displayName: 'Anar', avatar: AvatarStyle());
