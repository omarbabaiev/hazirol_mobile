import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/profile/profile_screen.dart';
import 'package:hazirol_mobile/features/profile/avatar/animated_avatar.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'package:hazirol_mobile/features/achievements/widgets/achievement_badge_art.dart';
import 'mock_url_launcher.dart';

void main() {
  testWidgets('Profile, weekly follows, invite and medals fit a narrow screen',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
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
      highlightStore: store,
    );
    await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
            theme: AppTheme.dark(),
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                        builder: (_) => const ProfileScreen())),
                child: const Text('Profilə keç'),
              ),
            ))));
    await tester.tap(find.text('Profilə keç'));
    await tester.pumpAndSettle();
    final close = find.byTooltip('Profili bağla');
    expect(tester.getCenter(close).dx, lessThan(48));
    expect(tester.getCenter(close).dy, lessThan(48));
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(find.text('Profilə keç'), findsOneWidget);
    await tester.tap(find.text('Profilə keç'));
    await tester.pumpAndSettle();
    final profileAvatar =
        tester.widget<AnimatedAvatar>(find.byType(AnimatedAvatar));
    expect(profileAvatar.gaze, Offset.zero);
    expect(find.textContaining('İLDƏN HAZIROL-DADIR'), findsOneWidget);
    expect(find.text('İzləyicilər'), findsOneWidget);
    expect(find.text('ÜMUMİ BAXIŞ'), findsOneWidget);
    expect(find.byType(AchievementBadgeArt), findsNWidgets(3));
    expect(find.text('30 sual'), findsNothing);
    await tester.tap(find.byTooltip('Ayarlar'));
    await tester.pumpAndSettle();
    final urls = recordLaunchedUrls(tester);
    await tester.ensureVisible(find.text('İstifadə qaydaları'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('İstifadə qaydaları'));
    await tester.pumpAndSettle();
    expect(urls.single, 'https://hazirol.az/terms-and-conditions');
    urls.clear();
    await tester.ensureVisible(find.text('Məxfilik siyasəti'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Məxfilik siyasəti'));
    await tester.pumpAndSettle();
    expect(urls.single, 'https://hazirol.az/privacy-policy');
    await tester.tap(find.byTooltip('Ayarları bağla'));
    await tester.pumpAndSettle();
    expect(auth.currentUser!.dailyGoalQuestions, 10);
    expect(
        deps.rewards.state.goalFor(auth.currentUser!.dailyGoalQuestions), 10);
    expect(find.byType(Switch), findsNothing);
    await tester.ensureVisible(find.byTooltip('Dəvət QR kodu'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Dəvət QR kodu'));
    await tester.pumpAndSettle();
    final qr =
        find.bySemanticsLabel('Dəvət linkini açmaq üçün QR kodu skan et');
    final avatar = find.descendant(of: qr, matching: find.byType(MemberAvatar));
    expect(tester.getCenter(avatar), tester.getCenter(qr));
    expect(tester.getCenter(find.text('Paylaş')).dy,
        tester.getCenter(find.text('Kopyala')).dy);
    await tester.tap(find.byTooltip('Paylaş'));
    await tester.pumpAndSettle();
    expect(find.text('Dəvəti paylaş'), findsOneWidget);
    await tester.tap(find.byTooltip('Bağla').last);
    await tester.pumpAndSettle();
    expect(find.text('Kopyala'), findsOneWidget);
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = call.arguments['text'] as String;
      }
      return null;
    });
    addTearDown(() =>
        messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.tap(find.text('Kopyala'));
    await tester.pumpAndSettle();
    expect(copied, 'https://hazirol.az/?ref=usr_google_demo');
    expect(find.text('Kopyala'), findsNothing);
    expect(find.text('Dəvət linki kopyalandı'), findsOneWidget);
    await tester.tap(find.byTooltip('Bağla'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Dost tap'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dost tap'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Tural');
    await tester.pumpAndSettle();
    expect(find.text('Tural Əliyev'), findsOneWidget);
    await tester.tap(find.byTooltip('İzlə').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('İzlədiklərim'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('İzlədiklərim'));
    await tester.pumpAndSettle();
    expect(find.text('Tural Əliyev'), findsOneWidget);
    expect(store.read<List>('profile.following.${auth.currentUser!.id}'),
        contains('l2'));
    await tester.tap(find.byTooltip('Bağla'));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    await tester.ensureVisible(find.text('İzlədiklərim'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('İzlədiklərim'));
    await tester.pumpAndSettle();
    expect(find.text('Tural Əliyev'), findsOneWidget);
    await tester.tap(find.byTooltip('Bağla'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Şəxsi rekordlar'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Medallar'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Şəxsi rekordlar')).dy,
      lessThan(tester.getTopLeft(find.text('Medallar')).dy),
    );
    await tester.ensureVisible(find.text('Nailiyyətlər'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nailiyyətlər'));
    await tester.pumpAndSettle();
    expect(find.text('Şəxsi rekordlar'), findsNothing);
    await tester.scrollUntilVisible(find.text('İlk test'), 140,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('İlk test'), findsOneWidget);
    final badges = find.byType(AchievementBadgeArt);
    expect(
        tester.getTopLeft(badges.at(0)).dy, tester.getTopLeft(badges.at(2)).dy);
    await tester.ensureVisible(find.text('İlk test'));
    await tester.tap(find.text('İlk test'));
    await tester.pumpAndSettle();
    expect(find.text('Növbəti hədəf'), findsOneWidget);
    await tester.tap(find.text('Məşqə başla'));
    await tester.pumpAndSettle();
    expect(find.text('Profilə keç'), findsOneWidget);
  });
}
