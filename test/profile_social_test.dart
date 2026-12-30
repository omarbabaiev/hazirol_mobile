import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/profile/profile_friends.dart';
import 'package:hazirol_mobile/features/profile/public_profile_screen.dart';

const _aysel = SocialPerson(userId: 'a', displayName: 'Aysel', followsMe: true);
const _murad =
    SocialPerson(userId: 'b', displayName: 'Murad', username: 'murad7');

class _Social extends Fake implements ApiSocialRepository {
  int followingCount = 137;
  bool failFollowing = false;
  bool failPublicProfile = false;
  Object? followingError;
  Object? publicProfileError;
  int followerCalls = 0;
  final hiddenIds = <String>[];
  final pages = <int>[];
  final firstSearch = Completer<List<SocialPerson>>();
  final pendingFollow = Completer<FollowResult>();
  int followCalls = 0;

  @override
  Future<List<String>> getHiddenSuggestions() async => List.of(hiddenIds);

  @override
  Future<void> hideSuggestion(String userId) async {
    if (!hiddenIds.contains(userId)) hiddenIds.add(userId);
  }

  @override
  Future<PublicUserProfile> getPublicProfile(String userId) async {
    if (failPublicProfile) {
      throw publicProfileError ?? Exception('offline');
    }
    return PublicUserProfile(
        userId: userId,
        displayName: 'Test',
        followingCount: followingCount,
        followerCount: 42);
  }
  @override
  Future<List<SocialPerson>> getSuggestions() async => [_murad];
  @override
  Future<List<SocialPerson>> getFollowing(String userId,
      {int page = 0, int size = 30}) async {
    if (failFollowing) {
      throw followingError ?? Exception('offline');
    }
    pages.add(page);
    if (page > 0) {
      return [const SocialPerson(userId: '0', displayName: 'Üzv 0'), _aysel];
    }
    return List.generate(
        size, (i) => SocialPerson(userId: '$i', displayName: 'Üzv $i'));
  }

  @override
  Future<List<SocialPerson>> getFollowers(String userId,
      {int page = 0, int size = 30}) async {
    followerCalls++;
    return [SocialPerson(userId: userId, displayName: 'Self'), _aysel];
  }
  @override
  Future<FollowResult> follow(String userId) {
    followCalls++;
    return pendingFollow.future;
  }

  @override
  Future<void> blockUser(String userId) async {}

  @override
  Future<void> unblockUser(String userId) async {}

  @override
  Future<List<SocialPerson>> searchUsers(String query,
      {int page = 0, int size = 20}) async {
    if (query == 'ay') return firstSearch.future;
    return [_murad];
  }
}

Future<void> _open(WidgetTester tester, _Social social,
    {MemoryKeyValueStore? persisted}) async {
  await tester.binding.setSurfaceSize(const Size(360, 800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final store = persisted ?? MemoryKeyValueStore();
  final auth = MockAuthRepository(store: store);
  await auth.signInWithGoogle();
  final progress = LocalProgressRepository(store: store, auth: auth);
  final catalog = MockCatalogRepository(progressRepository: progress);
  final deps = AppDependencies(
      authRepository: auth,
      catalogRepository: catalog,
      progressRepository: progress,
      rewards:
          LocalRewardRepository(store: store, auth: auth, catalog: catalog),
      quizRepository: MockQuizRepository(),
      themeController: ThemeController(store: store),
      highlightStore: store,
      socialRepository: social);
  await tester.pumpWidget(AppScope(
      dependencies: deps,
      child: MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
              body: SingleChildScrollView(
                  child: ProfileFriends(
                      user: auth.currentUser!,
                      trackIcon: AppIconAssets.navHome))))));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'Suggestions open a public profile and persist hiding across sessions',
      (tester) async {
    final store = MemoryKeyValueStore();
    await _open(tester, _Social(), persisted: store);
    expect(find.text('@murad7'), findsOneWidget);
    await tester.tap(find.text('Murad'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Profili bağla'), findsOneWidget);
    await tester.tap(find.byTooltip('Profili bağla'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Gizlət'));
    await tester.pumpAndSettle();
    expect(find.text('Murad'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await _open(tester, _Social(), persisted: store);
    expect(find.text('Murad'), findsNothing);
    await tester.tap(find.text('Dost tap'));
    await tester.pumpAndSettle();
    expect(find.text('Murad'), findsNothing);
    await tester.enterText(find.byType(TextField), 'mu');
    await tester.pumpAndSettle();
    expect(find.text('Murad'), findsOneWidget);
  });

  testWidgets(
      'Following uses server totals, retries errors and merges overlapping pages',
      (tester) async {
    final social = _Social()..failFollowing = true;
    await _open(tester, social);
    expect(find.text('137'), findsOneWidget);
    await tester.tap(find.text('İzlədiklərim'));
    await tester.pumpAndSettle();
    expect(find.text('Hələ heç kimi izləmirsən.'), findsNothing);
    social.failFollowing = false;
    await tester.tap(find.text('Yenidən cəhd et'));
    await tester.pumpAndSettle();
    expect(find.text('Üzv 0'), findsOneWidget);
    expect(find.text('Murad'), findsNothing);
    await tester.scrollUntilVisible(find.text('Daha çox göstər'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daha çox göstər'));
    await tester.pumpAndSettle();
    expect(social.pages, [0, 1]);
    expect(find.text('Aysel'), findsOneWidget);
    expect(find.text('Daha çox göstər'), findsNothing);
    await tester.scrollUntilVisible(find.byType(TextField), -300,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'üzv 0');
    await tester.pumpAndSettle();
    expect(find.text('Üzv 0'), findsOneWidget);
  });

  testWidgets(
      'Follow-back serializes taps, notifies other screens and refreshes viewer counts',
      (tester) async {
    final social = _Social();
    await _open(tester, social);
    await tester.tap(find.text('İzləyicilər'));
    await tester.pumpAndSettle();
    expect(find.text('Self'), findsNothing);
    expect(find.textContaining('Səni izləyir'), findsOneWidget);
    final tap = tester.getCenter(find.byTooltip('Qarşılıqlı izlə'));
    await tester.tapAt(tap);
    await tester.tapAt(tap);
    await tester.pump();
    expect(social.followCalls, 1);
    social.followingCount++;
    social.pendingFollow.complete(const FollowResult(
        userId: 'a', isFollowing: true, followerCount: 3, followingCount: 9));
    await tester.pumpAndSettle();
    expect(social.socialRevision.value, 1);
    expect(find.byTooltip('İzləməni dayandır'), findsOneWidget);
    await tester.tap(find.byTooltip('Bağla'));
    await tester.pumpAndSettle();
    expect(find.text('138'), findsOneWidget);
  });

  testWidgets('Search ignores late results and updates after blocking a user',
      (tester) async {
    final social = _Social();
    await _open(tester, social);
    await tester.tap(find.text('Dost tap'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ay');
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'mu');
    await tester.pumpAndSettle();
    social.firstSearch.complete([_aysel]);
    await tester.pumpAndSettle();
    expect(find.text('Aysel'), findsNothing);
    expect(find.text('Murad'), findsOneWidget);
    await social.setVisibility(_murad, block: true, enabled: true);
    await tester.pumpAndSettle();
    expect(find.text('Murad'), findsNothing);
  });

  testWidgets(
      'Filter chips stay on one row and API error details are surfaced',
      (tester) async {
    final social = _Social()
      ..failFollowing = true
      ..followingError = const ApiException(
        message: 'Serverdə xəta baş verdi.',
        status: 500,
      )
      ..failPublicProfile = true
      ..publicProfileError = const ApiException(
        message: 'İstifadəçi tapılmadı.',
        status: 404,
      );
    await _open(tester, social);
    expect(find.text('Dostlar yenilənmədi. Yenidən cəhd et'), findsOneWidget);
    expect(find.text('İstifadəçi tapılmadı.'), findsOneWidget);
    await tester.tap(find.text('Dost tap'));
    await tester.pumpAndSettle();

    final yAll = tester.getCenter(find.text('Hamısı')).dy;
    final yFollowing = tester.getCenter(find.text('İzlədiklərim')).dy;
    final yFollowers = tester.getCenter(find.text('İzləyicilər')).dy;
    expect(yFollowing, closeTo(yAll, 1.0));
    expect(yFollowers, closeTo(yAll, 1.0));

    await tester.tap(find.text('İzlədiklərim'));
    await tester.pumpAndSettle();
    expect(find.text('İstifadəçilər yüklənmədi.'), findsOneWidget);
    expect(find.text('Serverdə xəta baş verdi.'), findsOneWidget);
  });

  testWidgets(
      'Follow-back in followers tab updates row in place without wiping list',
      (tester) async {
    final social = _Social();
    await _open(tester, social);
    await tester.tap(find.text('İzləyicilər'));
    await tester.pumpAndSettle();
    expect(social.followerCalls, 1);
    await tester.tap(find.byTooltip('Qarşılıqlı izlə'));
    social.pendingFollow.complete(const FollowResult(
        userId: 'a', isFollowing: true, followerCount: 3, followingCount: 9));
    await tester.pumpAndSettle();
    expect(social.followerCalls, 1);
    expect(find.byTooltip('İzləməni dayandır'), findsOneWidget);
  });

  testWidgets(
      'Public profile follow does not overwrite target followingCount and enables followers tap',
      (tester) async {
    final targetSocial = _TargetProfileSocial();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryKeyValueStore();
    final auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle();
    final progress = LocalProgressRepository(store: store, auth: auth);
    final catalog = MockCatalogRepository(progressRepository: progress);
    final deps = AppDependencies(
        authRepository: auth,
        catalogRepository: catalog,
        progressRepository: progress,
        rewards:
            LocalRewardRepository(store: store, auth: auth, catalog: catalog),
        quizRepository: MockQuizRepository(),
        themeController: ThemeController(store: store),
        highlightStore: store,
        socialRepository: targetSocial);
    await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
            theme: AppTheme.dark(),
            home: PublicProfileScreen(
                social: targetSocial, initial: _murad))));
    await tester.pumpAndSettle();
    expect(find.text('14'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    await tester.tap(find.text('İzlə'));
    await tester.pumpAndSettle();
    // Target followingCount stays 14 (not overwritten by viewer's 99)
    expect(find.text('14'), findsOneWidget);
    expect(find.text('99'), findsNothing);
    expect(find.text('1'), findsOneWidget);
    // Followers stat is now tappable and loads connections
    await tester.tap(find.text('İzləyicilər'));
    await tester.pumpAndSettle();
    expect(targetSocial.followersOpened, isTrue);
  });

  testWidgets(
      'Public profile connections paginate and deduplicate overlapping pages',
      (tester) async {
    final targetSocial = _TargetProfileSocial()..pagedFollowers = true;
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryKeyValueStore();
    final auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle();
    final progress = LocalProgressRepository(store: store, auth: auth);
    final catalog = MockCatalogRepository(progressRepository: progress);
    final deps = AppDependencies(
        authRepository: auth,
        catalogRepository: catalog,
        progressRepository: progress,
        rewards:
            LocalRewardRepository(store: store, auth: auth, catalog: catalog),
        quizRepository: MockQuizRepository(),
        themeController: ThemeController(store: store),
        highlightStore: store,
        socialRepository: targetSocial);
    await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
            theme: AppTheme.dark(),
            home: PublicProfileScreen(
                social: targetSocial, initial: _murad))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('İzləyicilər'));
    await tester.pumpAndSettle();
    expect(find.text('Üzv 0'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Daha çox göstər'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daha çox göstər'));
    await tester.pumpAndSettle();
    expect(targetSocial.followerPages, [0, 1]);
    expect(find.text('Aysel'), findsOneWidget);
    expect(find.text('Daha çox göstər'), findsNothing);
  });
}

class _TargetProfileSocial extends Fake implements ApiSocialRepository {
  bool followersOpened = false;
  bool pagedFollowers = false;
  final followerPages = <int>[];

  @override
  Future<PublicUserProfile> getPublicProfile(String userId) async =>
      PublicUserProfile(
        userId: 'b',
        displayName: 'Murad',
        username: 'murad7',
        followingCount: 14,
        followerCount: pagedFollowers ? 21 : 0,
        isFollowing: false,
      );

  @override
  Future<FollowResult> follow(String userId) async => const FollowResult(
        userId: 'b',
        isFollowing: true,
        followerCount: 1,
        followingCount: 99,
      );

  @override
  Future<List<SocialPerson>> getFollowers(String userId,
      {int page = 0, int size = 30}) async {
    followersOpened = true;
    followerPages.add(page);
    if (!pagedFollowers) return const [_aysel];
    if (page > 0) {
      return const [SocialPerson(userId: '0', displayName: 'Üzv 0'), _aysel];
    }
    return List.generate(
      size,
      (i) => SocialPerson(userId: '$i', displayName: 'Üzv $i'),
    );
  }
}
