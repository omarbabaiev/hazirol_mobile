import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/features/achievements/widgets/medal_art.dart';
import 'package:hazirol_mobile/features/feed/api_feed_view.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_style.dart';

class _Social extends Fake implements ApiSocialRepository {
  bool fail = false;
  int marked = 0;
  List<String> markedBatchIds = const [];
  String? opened;
  List<SocialActivityItem> items = [];

  @override
  Future<SocialFeedPage> getFeed({String? cursor, int size = 20}) async =>
      const SocialFeedPage(items: []);

  @override
  Future<SocialFeedHead> getFeedHead() async => SocialFeedHead(
        unreadCount: items.where((e) => !e.read).length,
      );

  @override
  Future<List<SocialStoryGroup>> getStories() async => [];

  @override
  Future<SocialActivityFeed> getActivity({int page = 0, int size = 30}) async {
    if (fail && size > 1) throw Exception('offline');
    return SocialActivityFeed(
        unreadCount: items.where((e) => !e.read).length,
        items: items.take(size).toList());
  }

  @override
  Future<void> markActivityRead() async {
    marked++;
  }

  @override
  Future<({List<String> readIds, int unreadCount})> markActivityReadBatch(
      List<String> eventIds) async {
    markedBatchIds = List.of(eventIds);
    marked++;
    final remaining =
        items.where((e) => !e.read && !eventIds.contains(e.id)).length;
    return (readIds: eventIds, unreadCount: remaining);
  }

  @override
  Future<PublicUserProfile> getPublicProfile(String userId) async {
    opened = userId;
    return PublicUserProfile(userId: userId, displayName: 'Aysel');
  }
}

List<SocialActivityItem> _events() {
  final now = BakuClock.now();
  final today = DateTime.utc(now.year, now.month, now.day)
      .subtract(const Duration(hours: 4));
  SocialActivityItem award(String title, int day, int hour,
          {bool medal = false, bool read = true}) =>
      SocialActivityItem(
          id: title,
          kind: medal ? 'MEDAL' : 'ACHIEVEMENT',
          title: medal ? 'Yeni medal: $title' : 'Yeni nailiyyət: $title',
          read: read,
          createdAt: today.add(Duration(days: day, hours: hour, minutes: 56)));
  return [
    award('Qoşa xəzinə', 0, 13, read: false),
    award('Öz ritmində', 0, 13, medal: true, read: false),
    SocialActivityItem(
        id: '3',
        kind: 'KUDOS',
        actor: SocialPerson(
            userId: 'a',
            displayName: 'Aysel',
            avatar: const AvatarStyle().withLook(1)),
        title: 'Nailiyyətini təbrik etdi',
        createdAt: today.subtract(const Duration(hours: 4, minutes: 17)),
        read: true),
    award('Yeddi gün', -1, 18),
    award('Qızıl qələm II', -1, 17),
    award('Məşq təqvimi', -1, 16),
    award('Alov qoruyucusu', -1, 15),
    award('Başqa nailiyyət', -2, 10),
  ];
}

Future<void> _open(WidgetTester tester, _Social social) async {
  await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark(), home: ApiFeedView(social: social)));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Bildirişlər'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    final font = FontLoader('IziRounded');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/IziRounded-$weight.ttf'));
    }
    await font.load();
  });
  testWidgets(
      'Activity groups rewards by Baku date and opens the sender profile',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final social = _Social()..items = _events();
    await _open(tester, social);
    expect(social.marked, 1);
    expect(social.markedBatchIds, containsAll(['Qoşa xəzinə', 'Öz ritmində']));
    for (final value in [
      'Bu gün',
      'Dünən',
      'Daha əvvəl',
      'Qoşa xəzinə',
      'Qızıl qələm II',
      'Öz ritmində',
      'Başqa nailiyyət',
      '19:43'
    ]) {
      expect(find.text(value), findsOneWidget);
    }
    expect(find.byType(MedalArt), findsOneWidget);
    expect(
        find.byWidgetPredicate(
            (w) => w is AppSvgIcon && w.asset.endsWith('ach_weekPerfect.svg')),
        findsOneWidget);
    await tester.tap(find.text('Nailiyyətini təbrik etdi'));
    await tester.pumpAndSettle();
    expect(social.opened, 'a');
    expect(find.byTooltip('Profili bağla'), findsOneWidget);
  });
  testWidgets(
      'Failed activity request preserves unread dot until retry succeeds',
      (tester) async {
    final social = _Social()
      ..fail = true
      ..items = _events();
    await _open(tester, social);
    expect(social.marked, 0);
    expect(find.text('Bildirişlər yüklənmədi'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('2 oxunmamış')), findsOneWidget);
    await tester.tap(find.byTooltip('Bildirişlər'));
    await tester.pumpAndSettle();
    social
      ..fail = false
      ..items = [];
    await tester.tap(find.text('Yenidən cəhd et'));
    await tester.pumpAndSettle();
    // An empty inbox must not mark new arrivals read.
    expect(social.marked, 0);
    expect(find.text('Hələ bildiriş yoxdur'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('2 oxunmamış')), findsNothing);
  });
  testWidgets('Large text fits on a narrow phone and supports refresh',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(300, 580));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final social = _Social()..items = _events();
    await _open(tester, social);
    expect(tester.takeException(), isNull);
    social.items = [];
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 420));
    await tester.pumpAndSettle();
    expect(find.text('Hələ bildiriş yoxdur'), findsOneWidget);
  });
}
