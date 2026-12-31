import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
            theme: AppTheme.dark(useGoogleFonts: false),
            home: const ProfileScreen())));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Dəvət QR kodu'));
    await tester.pumpAndSettle();
    expect(find.text('Kopyala'), findsOneWidget);
    await tester.tap(find.byType(CloseButton).last);
    await tester.pumpAndSettle();
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await tester.tap(find.byTooltip('Dəvət QR kodu'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Kopyala'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kopyala'));
    await tester.pumpAndSettle();
    expect(copied, 'https://hazirol.az');
    expect(find.byType(Dialog), findsNothing);
    expect(find.text('Dəvət linki kopyalandı'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dost tap'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Tural');
    await tester.pumpAndSettle();
    expect(find.text('Tural Əliyev'), findsOneWidget);
    await tester.tap(find.byTooltip('İzlə').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('İzlədiklərim'));
    await tester.pumpAndSettle();
    expect(find.text('Tural Əliyev'), findsOneWidget);
    expect(store.read<List>('profile.following.${auth.currentUser!.id}'),
        contains('l2'));
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Nailiyyətlər'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nailiyyətlər'));
    await tester.pumpAndSettle();
    expect(find.text('Şəxsi nəticələr'), findsOneWidget);
    expect(find.text('İlk test'), findsOneWidget);
  });
}
