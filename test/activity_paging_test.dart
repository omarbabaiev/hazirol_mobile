import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/feed/activity_view.dart';
import 'package:hazirol_mobile/features/feed/api_feed_view.dart';

const _actor = SocialPerson(userId: '1', displayName: 'Aysel');

class _ActivityApi extends Fake implements ApiSocialRepository {
  final List<String?> cursors = [];
  @override
  Future<SocialFeedPage> getFeed({String? cursor, int size = 20}) async {
    cursors.add(cursor);
    if (cursor == null) {
      return const SocialFeedPage(items: [
        SocialPost(
            id: 'first',
            type: 'WEEKLY_XP',
            author: _actor,
            title: 'First post'),
      ], nextCursor: 'older');
    }
    return const SocialFeedPage(items: [
      SocialPost(
          id: 'older', type: 'WEEKLY_XP', author: _actor, title: 'Older post'),
    ]);
  }

  @override
  Future<List<SocialStoryGroup>> getStories() async => [];

  @override
  Future<void> blockUser(String userId) async {}

  @override
  Future<void> unblockUser(String userId) async {}

  int calls = 0;
  int marked = 0;
  int batchMarked = 0;
  int getPostCalls = 0;
  int acknowledged = 0;
  String? profile;
  String? post;
  bool failNext = false;
  bool failRead = false;
  int? getPostErrorStatus = 404;
  int? batchErrorStatus;
  List<String> lastBatchIds = const [];
  final pages = <SocialActivityFeed>[];
  Completer<SocialActivityFeed>? delayedPage;

  @override
  Future<SocialFeedHead> getFeedHead() async => const SocialFeedHead();

  @override
  Future<List<FriendStreakItem>> getFriendStreaks() async => const [];

  @override
  Future<SocialPost?> getPost(String postId) async {
    getPostCalls++;
    final status = getPostErrorStatus;
    if (status != null) {
      throw ApiException(message: 'Not found', status: status);
    }
    return SocialPost(
      id: postId,
      type: 'WEEKLY_XP',
      author: _actor,
      title: 'Direct $postId',
    );
  }

  @override
  Future<SocialActivityFeed> getActivity({int page = 0, int size = 30}) async {
    calls++;
    if (failNext) {
      failNext = false;
      throw Exception('offline');
    }
    if (page > 0 && delayedPage != null) return delayedPage!.future;
    return pages[page];
  }

  @override
  Future<({List<String> readIds, int unreadCount})> markActivityReadBatch(
    List<String> eventIds,
  ) async {
    batchMarked++;
    lastBatchIds = List.of(eventIds);
    if (batchErrorStatus != null) {
      throw ApiException(message: 'Unsupported', status: batchErrorStatus);
    }
    if (failRead) throw Exception('offline');
    final serverUnread = pages.first.unreadCount;
    final remaining = (serverUnread - eventIds.length).clamp(0, 1 << 30);
    return (readIds: eventIds, unreadCount: remaining);
  }

  @override
  Future<void> markActivityRead() async {
    marked++;
    if (failRead) throw Exception('offline');
  }
}

SocialActivityItem _event(int id) =>
    SocialActivityItem(id: '$id', title: 'Event $id', kind: 'KUDOS');

Future<void> _open(WidgetTester t, _ActivityApi api) async {
  await t.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      home: Builder(
          builder: (context) => Scaffold(
              body: TextButton(
                  onPressed: () =>
                      Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => ApiActivityScreen(
                                social: api,
                                onRead: () => api.acknowledged++,
                                onPost: (id) => api.post = id,
                                avatar: (_) => const SizedBox(),
                                openProfile: (actor) =>
                                    api.profile = actor.userId,
                              ))),
                  child: const Text('Open'))))));
  await t.tap(find.text('Open'));
  await t.pumpAndSettle();
}

Future<void> _end(WidgetTester t) async {
  final scroll = t.state<ScrollableState>(find.byType(Scrollable).first);
  for (int i = 0; i < 5; i++) {
    scroll.position.jumpTo(scroll.position.maxScrollExtent);
    await t.pumpAndSettle();
    if (scroll.position.extentAfter < 1) break;
  }
}

void main() {
  for (final id in ['older', 'deleted']) {
    testWidgets(
        'Kudos resolves $id post in the API feed and returns to the list',
        (t) async {
      final api = _ActivityApi()
        ..pages.add(SocialActivityFeed(unreadCount: 1, items: [
          SocialActivityItem(
              id: 'a',
              title: 'Təbrik etdi',
              kind: 'KUDOS',
              actor: _actor,
              postId: id),
        ]));
      await t.pumpWidget(
          MaterialApp(theme: AppTheme.dark(), home: ApiFeedView(social: api)));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Bildirişlər'));
      await t.pumpAndSettle();
      await t.tap(find.text('Təbrik etdi'));
      await t.pumpAndSettle();
      expect(api.cursors, contains('older'));
      expect(find.text('First post'), findsNothing);
      expect(
          find.text(id == 'older'
              ? 'Older post'
              : 'Paylaşım silinib və ya artıq əlçatan deyil.'),
          findsOneWidget);
      if (id == 'older') {
        await t.binding.handlePopRoute();
      } else {
        await t.tap(find.byTooltip('Lentə qayıt'));
      }
      await t.pumpAndSettle();
      expect(find.text('First post'), findsOneWidget);
    });
  }

  testWidgets('Paged activity waits for last page, retries and deduplicates',
      (t) async {
    final api = _ActivityApi()
      ..pages.addAll([
        SocialActivityFeed(unreadCount: 51, items: List.generate(50, _event)),
        SocialActivityFeed(unreadCount: 51, items: [_event(49), _event(50)]),
      ]);
    await _open(t, api);
    expect(api.marked, 0);
    await _end(t);
    api.failNext = true;
    await t.tap(find.text('Daha çox göstər'));
    await t.pumpAndSettle();
    expect(api.marked, 0);
    expect(find.text('Əvvəlki bildirişlər yüklənmədi.'), findsOneWidget);
    await _end(t);
    await t.tap(find.text('Yenidən cəhd et'));
    await t.pumpAndSettle();
    await _end(t);
    expect(find.text('Event 49'), findsOneWidget);
    expect(find.text('Event 50'), findsOneWidget);
    expect(api.batchMarked, greaterThanOrEqualTo(1));
    expect(api.lastBatchIds, contains('50'));
  });

  testWidgets('Explicit read all on a partial page does not re-mark old items',
      (t) async {
    final api = _ActivityApi()
      ..pages.addAll([
        SocialActivityFeed(unreadCount: 51, items: List.generate(50, _event)),
        const SocialActivityFeed(unreadCount: 0, items: [
          SocialActivityItem(
              id: '50', title: 'Event 50', kind: 'KUDOS', read: true),
        ]),
      ]);
    await _open(t, api);
    await _end(t);
    expect(api.marked, 0);
    await t.tap(find.text('Hamısını oxunmuş say'));
    await t.pumpAndSettle();
    expect(api.marked, 1);
    await t.tap(find.text('Daha çox göstər'));
    await t.pumpAndSettle();
    await _end(t);
    expect(find.text('Event 50'), findsOneWidget);
    expect(find.text('Yenidən cəhd et'), findsNothing);
    expect(api.marked, 1);
  });

  testWidgets('Refresh drops delayed older activity page', (t) async {
    final api = _ActivityApi()
      ..delayedPage = Completer<SocialActivityFeed>()
      ..pages.add(SocialActivityFeed(
          unreadCount: 51, items: List.generate(50, _event)));
    await _open(t, api);
    await _end(t);
    await t.tap(find.text('Daha çox göstər'));
    await t.pump(const Duration(milliseconds: 400));
    expect(api.calls, 2);
    api.pages[0] = SocialActivityFeed(unreadCount: 1, items: [_event(100)]);
    t.state<ScrollableState>(find.byType(Scrollable).first).position.jumpTo(0);
    await t.pump();
    await t.drag(find.byType(CustomScrollView), const Offset(0, 420));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.pump();
    expect(api.calls, 3);
    api.delayedPage!
        .complete(SocialActivityFeed(unreadCount: 51, items: [_event(50)]));
    await t.pumpAndSettle();
    expect(find.text('Event 50'), findsNothing);
    expect(find.text('Event 100'), findsOneWidget);
    expect(api.batchMarked, greaterThanOrEqualTo(1));
    expect(api.lastBatchIds, ['100']);
  });

  testWidgets('New arrivals keep unread count until fetched', (t) async {
    final api = _ActivityApi()
      ..pages.add(SocialActivityFeed(unreadCount: 2, items: [_event(1)]));
    await _open(t, api);
    expect(api.marked, 0);
    expect(api.batchMarked, 1);
    expect(find.text('Hamısını oxunmuş say'), findsOneWidget);
  });

  testWidgets('Unsupported batch read falls back to global markActivityRead',
      (t) async {
    final api = _ActivityApi()
      ..batchErrorStatus = 404
      ..pages.add(SocialActivityFeed(unreadCount: 1, items: [_event(1)]));
    await _open(t, api);
    expect(api.batchMarked, 1);
    expect(api.marked, 1);
    expect(api.acknowledged, 1);
  });

  testWidgets('Kudos opens post directly via getPost without scanning feed',
      (t) async {
    final api = _ActivityApi()
      ..getPostErrorStatus = null
      ..pages.add(SocialActivityFeed(unreadCount: 1, items: [
        SocialActivityItem(
          id: 'a',
          title: 'Təbrik etdi',
          kind: 'KUDOS',
          actor: _actor,
          postId: 'direct-42',
        ),
      ]));
    await t.pumpWidget(
      MaterialApp(theme: AppTheme.dark(), home: ApiFeedView(social: api)),
    );
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Bildirişlər'));
    await t.pumpAndSettle();
    await t.tap(find.text('Təbrik etdi'));
    await t.pumpAndSettle();
    expect(api.getPostCalls, 1);
    expect(api.cursors, isNot(contains('older')));
    expect(find.text('Direct direct-42'), findsOneWidget);
  });

  testWidgets('Read failure preserves dot and can be retried', (t) async {
    final api = _ActivityApi()
      ..failRead = true
      ..pages.add(SocialActivityFeed(unreadCount: 1, items: [_event(1)]));
    await _open(t, api);
    expect(api.acknowledged, 0);
    expect(t.widget<ActivityRow>(find.byType(ActivityRow)).unread, isTrue);
    api.failRead = false;
    await t.tap(find.text('Hamısını oxunmuş say'));
    await t.pumpAndSettle();
    expect(api.acknowledged, 1);
    expect(t.widget<ActivityRow>(find.byType(ActivityRow)).unread, isFalse);
  });

  testWidgets('Follow opens profile and kudos pops to target post', (t) async {
    final api = _ActivityApi()
      ..pages.add(const SocialActivityFeed(unreadCount: 2, items: [
        SocialActivityItem(
            id: '1', kind: 'FOLLOW', actor: _actor, title: 'Follow'),
        SocialActivityItem(
            id: '2',
            kind: 'KUDOS',
            actor: _actor,
            title: 'Kudos',
            postId: 'post-id'),
      ]));
    await _open(t, api);
    await t.tap(find.text('Follow'));
    await t.pumpAndSettle();
    expect(api.profile, _actor.userId);
    expect(api.post, isNull);
    await t.tap(find.text('Kudos'));
    await t.pumpAndSettle();
    expect(api.post, 'post-id');
    expect(find.text('Open'), findsOneWidget);
  });

  testWidgets('Blocking from profile immediately filters existing activity',
      (t) async {
    final api = _ActivityApi()
      ..bindViewer(MemoryKeyValueStore(), 'me')
      ..pages.add(const SocialActivityFeed(unreadCount: 1, items: [
        SocialActivityItem(
            id: '1', kind: 'FOLLOW', actor: _actor, title: 'Follow'),
      ]));
    await _open(t, api);
    expect(find.text('Aysel'), findsOneWidget);
    await api.setVisibility(_actor, block: true, enabled: true);
    await t.pumpAndSettle();
    expect(find.text('Aysel'), findsNothing);
    expect(find.text('Hələ bildiriş yoxdur'), findsOneWidget);
  });

  testWidgets('Award activities open catalog details', (t) async {
    final api = _ActivityApi()
      ..pages.add(const SocialActivityFeed(unreadCount: 2, items: [
        SocialActivityItem(
            id: '1',
            kind: 'MEDAL',
            actor: _actor,
            title: 'Yeni medal: Öz ritmində'),
        SocialActivityItem(
            id: '2', kind: 'ACHIEVEMENT', title: 'Yeni nailiyyət: İlk test'),
      ]));
    await _open(t, api);
    await t.tap(find.text('Öz ritmində'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('3 günlük seriya qur'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.text('İlk test'));
    await t.pumpAndSettle();
    expect(find.text('İlk testini tamamla'), findsOneWidget);
  });
}
