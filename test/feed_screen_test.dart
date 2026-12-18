import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/features/feed/feed_screen.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets('Feed on narrow screen, dark=$dark', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(
        theme: dark
            ? AppTheme.dark(useGoogleFonts: false)
            : AppTheme.light(useGoogleFonts: false),
        home: const FeedScreen(),
      ));
      await tester.pumpAndSettle();
      Future<void> tap(Finder target) async {
        await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tester.tap(find.text('Əli').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('Cavabını lentdə yoxla'), findsOneWidget);
      await tester.drag(find.byType(PageView), const Offset(-280, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Aysel'), findsOneWidget);
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('Bir sual paylaşdı'));
        await tester.pump(const Duration(milliseconds: 80));
        await tester.tap(find.text('Bir sual paylaşdı'));
        await tester.pumpAndSettle();
        expect(find.text('25'), findsOneWidget);
      }
      await tap(find.text('25'));
      await tester.drag(find.byType(ListView), const Offset(0, 800));
      await tester.pumpAndSettle();
      await tap(find.byTooltip('Bildirişlər'));
      await tap(find.text('İzlə').first);
      await tap(find.text('Murad'));
      expect(find.text('Son 7 gün'), findsOneWidget);
      expect(find.text('İzləyirsən'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(find.text('4'));
      await tap(find.text('Yoxla'));
      expect(find.text('Doğru cavab 5-dir'), findsOneWidget);
      expect(find.text('+5 XP'), findsNothing);
      for (var i = 0; i < 2; i++) {
        await tap(find.text('Yenidən həll et'));
        await tap(find.text('5'));
        await tap(find.text('Yoxla'));
        expect(find.text('Əla, düzdür!'), findsOneWidget);
        expect(find.text('+5 XP'), i == 0 ? findsOneWidget : findsNothing);
      }
      await tap(find.text('24'));
      expect(find.text('25'), findsOneWidget);
      await tap(find.byTooltip('Paylaş').first);
      expect(find.text('Dostla paylaş'), findsOneWidget);
      await tap(find.text('Aysel').last);
      await tester.drag(find.byType(ListView), const Offset(0, -1400));
      await tester.pumpAndSettle();
      expect(find.textContaining('10 sualın'), findsOneWidget);
    });
  }
}
