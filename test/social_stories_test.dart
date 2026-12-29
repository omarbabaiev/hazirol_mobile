import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/features/feed/social_stories.dart';

class _Social extends Fake implements ApiSocialRepository {
  final writes = <String>[];
  final pending = Completer<void>();
  bool returned = false;

  @override
  Future<void> markStorySeen(String storyId) async {
    writes.add(storyId);
    await pending.future;
  }
}

const _partialGroup = SocialStoryGroup(
  author: SocialPerson(userId: 'u1', displayName: 'Aysel Əliyeva'),
  allSeen: false,
  stories: [
    SocialStoryItem(
        id: '1',
        type: 'STREAK_MILESTONE',
        title: '10 günlük seriya!',
        seen: true),
    SocialStoryItem(
        id: '2', type: 'WEEKLY_XP', title: 'Aysel bu həftə 1200 XP qazandı!'),
    SocialStoryItem(
        id: '3',
        type: 'PERFECT_QUIZ',
        title: 'İlk mükəmməl nəticə',
        subject: 'Məntiq'),
  ],
);

const _seenGroup = SocialStoryGroup(
  author: SocialPerson(userId: 'u1', displayName: 'Aysel Əliyeva'),
  allSeen: true,
  stories: [
    SocialStoryItem(
        id: '1',
        type: 'STREAK_MILESTONE',
        title: '10 günlük seriya!',
        seen: true),
    SocialStoryItem(
        id: '2',
        type: 'WEEKLY_XP',
        title: 'Aysel bu həftə 1200 XP qazandı!',
        seen: true),
  ],
);

Future<_Social> _open(
  WidgetTester t, {
  SocialStoryGroup group = _partialGroup,
  bool reduced = false,
}) async {
  final social = _Social();
  await t.pumpWidget(MaterialApp(
    theme: AppTheme.dark(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
      child: child!,
    ),
    home: Builder(
        builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  await showSocialStories(context, social, group);
                  social.returned = true;
                },
                child: const Text('Aç'),
              ),
            )),
  ));
  await t.tap(find.text('Aç'));
  await t.pump();
  await t.pump(const Duration(milliseconds: 350));
  return social;
}

void main() {
  testWidgets(
      'Starts at first unread, hides bottom controls, auto-plays and waits for seen writes',
      (t) async {
    final social = await _open(t);
    expect(social.writes, ['2']);
    expect(find.text('Aysel bu həftə 1200 XP qazandı!'), findsOneWidget);
    expect(t.widget<AppSvgIcon>(find.byType(AppSvgIcon)).asset,
        AppIconAssets.xpBolt);
    expect(find.byTooltip('Əvvəlki'), findsNothing);
    expect(find.byTooltip('Növbəti'), findsNothing);
    expect(find.byTooltip('Avtomatik göstər'), findsNothing);
    expect(find.byTooltip('Fasilə'), findsNothing);
    expect(find.byTooltip('Bitir'), findsNothing);

    // Auto-advances from story 2 to story 3 after 7 seconds.
    await t.pump(const Duration(seconds: 7));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Məntiq'), findsOneWidget);
    expect(t.widget<AppSvgIcon>(find.byType(AppSvgIcon)).asset,
        AppIconAssets.achPerfect);
    expect(social.writes, ['2', '3']);

    // Auto-closes after the last story finishes.
    await t.pump(const Duration(seconds: 7));
    await t.pump(const Duration(milliseconds: 350));
    expect(find.text('Aç'), findsOneWidget);
    expect(social.returned, isFalse);
    social.pending.complete();
    await t.pump();
    expect(social.returned, isTrue);
  });

  testWidgets('All-seen story group starts from index 0 and auto-plays',
      (t) async {
    final social = await _open(t, group: _seenGroup);
    social.pending.complete();
    expect(social.writes, isEmpty);
    expect(find.text('10 günlük seriya!'), findsOneWidget);

    await t.pump(const Duration(seconds: 7));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Aysel bu həftə 1200 XP qazandı!'), findsOneWidget);

    await t.pump(const Duration(seconds: 7));
    await t.pump(const Duration(milliseconds: 350));
    expect(find.text('Aç'), findsOneWidget);
    expect(social.returned, isTrue);
  });

  testWidgets('System back waits for receipts even on error', (t) async {
    final social = await _open(t);
    await t.binding.handlePopRoute();
    await t.pump();
    await t.pump(const Duration(milliseconds: 350));
    expect(social.returned, isFalse);
    social.pending.completeError(Exception('offline'));
    await t.pump();
    expect(t.takeException(), isNull);
    expect(social.returned, isTrue);
    expect(social.writes, ['2']);
  });

  testWidgets('Reduced motion and 2x labels fit on a compact screen',
      (t) async {
    await t.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => t.binding.setSurfaceSize(null));
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final social = await _open(t, reduced: true);
    social.pending.complete();
    expect(find.text('Aysel bu həftə 1200 XP qazandı!'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.tap(find.byTooltip('Bağla'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 350));
    expect(t.takeException(), isNull);
    expect(social.returned, isTrue);
  });
}
