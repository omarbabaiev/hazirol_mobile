import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/features/rewards/demo/highlight_player.dart';
import 'package:hazirol_mobile/features/rewards/demo/highlights.dart';
import 'package:hazirol_mobile/features/leaderboard/league_header.dart';

void main() {
  test('The previews use each threshold from the live leaderboard', () {
    final leagues = HighlightItem.samples(Collection.leagues);
    expect(leagues.map((i) => i.league), League.values);
    for (final l in leagues.skip(1)) {
      expect(League.forXp(l.from).index, l.league.index - 1);
    }
  });
  testWidgets('Earned record uses the actual score with motion disabled',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(useGoogleFonts: false),
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: HighlightPlayer(const [
            HighlightItem(Highlight.record, from: 30, to: 65, sample: false)
          ]),
        )));
    await tester.pumpAndSettle();
    expect(find.text('65%'), findsOneWidget);
    expect(find.textContaining('Nümunə'), findsNothing);
  });
  for (final group in Collection.values) {
    testWidgets('Play and replay every ${group.label} scene on a small phone',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final items = HighlightItem.samples(group);
      await tester.pumpWidget(MaterialApp(
          theme: AppTheme.light(useGoogleFonts: false),
          home: HighlightGallery(group)));
      await tester.tap(find.text('Hamısını izlə (${items.length})'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      for (final item in items) {
        expect(find.text(item.title), findsOneWidget);
        await tester.tap(find.byTooltip('Yenidən izlə'));
        await tester.pump();
        for (int i = 0; i < 7; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        await tester.tap(find.text(item == items.last ? 'Bitir' : 'Davam et'));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(find.byType(HighlightGallery), findsOneWidget);
    });
  }
}
