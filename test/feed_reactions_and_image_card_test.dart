import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/features/feed/api_feed_view.dart';
import 'package:hazirol_mobile/features/feed/question_image_card.dart';

class _FakeSocial extends Fake implements ApiSocialRepository {
  _FakeSocial(this.posts);

  final List<SocialPost> posts;
  final List<({String postId, bool given, String? reaction})> kudosCalls = [];
  int feedCalls = 0;
  int headCalls = 0;
  int getPostCalls = 0;

  @override
  Future<SocialFeedPage> getFeed({String? cursor, int size = 20}) async {
    feedCalls++;
    return SocialFeedPage(items: posts);
  }

  @override
  Future<SocialFeedHead> getFeedHead() async {
    headCalls++;
    return SocialFeedHead(
      latestPostId: posts.isEmpty ? null : posts.first.id,
      unreadCount: 0,
    );
  }

  @override
  Future<SocialPost?> getPost(String postId) async {
    getPostCalls++;
    return posts.where((p) => p.id == postId).firstOrNull;
  }

  @override
  Future<List<SocialStoryGroup>> getStories() async => const [];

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
    kudosCalls.add((postId: postId, given: given, reaction: reaction));
    final code = given ? (reaction ?? 'LOVE') : null;
    return (
      kudosByMe: given,
      kudosCount: given ? 1 : 0,
      myReaction: code,
      reactionCounts: code == null ? const <String, int>{} : {code: 1},
    );
  }
}

void main() {
  testWidgets(
      'API feed renders shared question as image card with double-tap and long-press slide reactions',
      (tester) async {
    final post = SocialPost(
      id: 'p1',
      type: 'SHARED_QUESTION',
      author: const SocialPerson(userId: 'u2', displayName: 'Aysel'),
      title: '“Məntiq” sualını paylaşdı',
      subject: 'Məntiq',
      dailyQuestion: const SocialDailyQuestion(
        questionId: 'q1',
        text: '2 + 2 = ?',
        options: [
          SocialDailyOption(label: 'A', text: '3'),
          SocialDailyOption(label: 'B', text: '4'),
        ],
      ),
      createdAt: DateTime.now().subtract(const Duration(minutes: 5)),
    );
    final social = _FakeSocial([post]);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark(), home: ApiFeedView(social: social)),
    );
    await tester.pumpAndSettle();

    // Renders as non-interactive QuestionImageCard — no "Yoxla" button!
    expect(find.byType(QuestionImageCard), findsOneWidget);
    expect(find.textContaining('Yoxla'), findsNothing);
    expect(social.headCalls, 1);

    // Double-tap anywhere on the post likes with LOVE via idempotent PUT.
    final center = tester.getCenter(find.text('“Məntiq” sualını paylaşdı'));
    await tester.tapAt(center);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(center);
    await tester.pumpAndSettle();

    expect(social.kudosCalls.last.postId, 'p1');
    expect(social.kudosCalls.last.given, isTrue);
    expect(social.kudosCalls.last.reaction, 'LOVE');

    // Long-press and slide finger across reaction bar without lifting.
    final gesture = await tester.startGesture(center);
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 120));
    expect(find.text('🎉'), findsOneWidget);
    expect(find.text('👏'), findsOneWidget);
    expect(find.text('💪'), findsOneWidget);
    expect(find.text('💯'), findsOneWidget);

    // Slide to the CELEBRATE emoji center and release without prior lift.
    final celebrateCenter = tester.getCenter(find.text('🎉'));
    await gesture.moveTo(celebrateCenter);
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('Təbrik!'), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();

    expect(social.kudosCalls.last.given, isTrue);
    expect(social.kudosCalls.last.reaction, 'CELEBRATE');
  });
}
