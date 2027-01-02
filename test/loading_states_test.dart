import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_panel_skeletons.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/features/feed/api_feed_view.dart';
import 'package:hazirol_mobile/features/profile/settings/licenses_screen.dart';

const _author = SocialPerson(userId: 'a', displayName: 'Aysel');
const _post = SocialPost(
    id: '1', type: 'WEEKLY_XP', author: _author, title: 'Həftəlik nəticə');

class _Social extends Fake implements ApiSocialRepository {
  final first = Completer<SocialFeedPage>();
  final next = Completer<SocialFeedPage>();
  final profile = Completer<PublicUserProfile>();

  @override
  Future<SocialFeedPage> getFeed({String? cursor, int size = 20}) =>
      cursor == null ? first.future : next.future;

  @override
  Future<List<SocialStoryGroup>> getStories() async => [];

  @override
  Future<SocialActivityFeed> getActivity({int page = 0, int size = 30}) async =>
      const SocialActivityFeed(unreadCount: 0, items: []);

  @override
  Future<PublicUserProfile> getPublicProfile(String userId) => profile.future;
}

void main() {
  for (final reduce in [true, false]) {
    testWidgets(
        'Panel placeholders fit narrow screens, reduced motion: $reduce',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 480));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final skeleton in const [
        IziExamListSkeleton(),
        IziTransactionsSkeleton(),
        IziDiamondPacksSkeleton(),
        IziFaqSkeleton(),
        IziInviteSkeleton(direction: Axis.vertical),
        IziInviteSkeleton(direction: Axis.horizontal),
        IziFriendSuggestionsSkeleton(),
      ]) {
        await tester.pumpWidget(MaterialApp(
          theme: AppTheme.dark(),
          home: MediaQuery(
            data: MediaQueryData(
                disableAnimations: reduce, textScaler: TextScaler.linear(1.6)),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(32),
                child: skeleton,
              ),
            ),
          ),
        ));
        await tester.pump(const Duration(milliseconds: 250));
        expect(tester.takeException(), isNull);
        expect(find.bySemanticsLabel(RegExp('[Yy]üklənir')), findsOneWidget);
        if (reduce) {
          await tester.pumpAndSettle(const Duration(milliseconds: 50),
              EnginePhase.sendSemanticsUpdate, const Duration(seconds: 1));
        } else {
          expect(tester.binding.hasScheduledFrame, isTrue);
        }
      }
    });
  }

  testWidgets('Feed pagination keeps posts and only shimmers the new card',
      (tester) async {
    final social = _Social();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      home: ApiFeedView(social: social),
    ));
    final loading = find.byType(IziFeedSkeleton);
    expect(tester.widget<IziFeedSkeleton>(loading).includeFriends, isTrue);
    expect(find.byTooltip('Dost tap'), findsNothing);
    social.first
        .complete(const SocialFeedPage(items: [_post], nextCursor: '2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daha çox göstər'));
    await tester.pump();
    expect(find.text(_post.title), findsOneWidget);
    expect(find.byTooltip('Dost tap'), findsNWidgets(5));
    expect(tester.widget<IziFeedSkeleton>(loading).includeFriends, isFalse);
    expect(tester.widget<IziFeedSkeleton>(loading).posts, 1);
    social.next.complete(const SocialFeedPage(items: []));
    await tester.pumpAndSettle();
    expect(loading, findsNothing);
    expect(find.text('Daha çox göstər'), findsNothing);
  });

  testWidgets('Profile shows the name while stats load, then exposes values',
      (tester) async {
    final social = _Social();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      home: Builder(
          builder: (context) => TextButton(
              onPressed: () => openPublicUserProfile(context, social, _author),
              child: const Text('Open'))),
    ));
    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(_author.displayName), findsOneWidget);
    expect(find.bySemanticsLabel('Yüklənir'), findsOneWidget);
    social.profile.complete(const PublicUserProfile(
        userId: 'a',
        displayName: 'Aysel',
        currentStreak: 7,
        testsCompleted: 14));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Yüklənir'), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'\b14\b')), findsOneWidget);
  });

  testWidgets('License list and text use the registry without system spinners',
      (tester) async {
    LicenseRegistry.reset();
    addTearDown(LicenseRegistry.reset);
    final entry = Completer<LicenseEntry>();
    LicenseRegistry.addLicense(() => entry.future.asStream());
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      home: const LicensesScreen(),
    ));
    expect(find.byType(IziListSkeleton), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    entry
        .complete(const LicenseEntryWithLineBreaks(['sample'], 'Sample terms'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('sample'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('Sample terms'), findsOneWidget);
  });
}
