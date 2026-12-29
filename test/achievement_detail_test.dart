import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/features/achievements/achievement_definitions.dart';
import 'package:hazirol_mobile/features/achievements/achievement_store.dart';
import 'package:hazirol_mobile/features/achievements/widgets/achievement_detail_sheet.dart';

void main() {
  for (final (size, padding) in [
    (const Size(320, 568), const FakeViewPadding(top: 20)),
    (const Size(360, 640), const FakeViewPadding(top: 24, bottom: 48)),
    (const Size(375, 667), const FakeViewPadding(top: 20)),
    (const Size(375, 812), const FakeViewPadding(top: 44, bottom: 34)),
    (const Size(390, 844), const FakeViewPadding(top: 59, bottom: 34)),
  ]) {
    testWidgets('Achievement fits without scrolling at $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.view.padding = padding;
      addTearDown(tester.view.reset);
      final family = size.width == 360 ? 'IziRounded' : 'IziRoundedIOS';
      await (FontLoader(family)
            ..addFont(rootBundle.load('assets/fonts/$family-Regular.ttf'))
            ..addFont(rootBundle.load('assets/fonts/$family-Bold.ttf')))
          .load();
      await tester.pumpWidget(
          MaterialApp(theme: AppTheme.dark(), home: const Scaffold()));
      for (final spec in AchievementCatalog.all) {
        for (final tier in spec.tiers) {
          final item = AchievementProgress(spec: spec, value: tier.target);
          showAchievementDetail(tester.element(find.byType(Scaffold)), item);
          await tester.pumpAndSettle();
          expect(find.text('Nəticəni paylaş'), findsOneWidget);
          final extent = tester
              .state<ScrollableState>(find.byType(Scrollable))
              .position
              .maxScrollExtent;
          expect(tester.getBottomRight(find.byType(TactileButton)).dy,
              lessThanOrEqualTo(size.height - padding.bottom));
          expect(extent, 0, reason: '${spec.id} level ${tier.level}');
          await tester.pageBack();
          await tester.pumpAndSettle();
        }
      }
    },
        variant: TargetPlatformVariant.only(
            size.width == 360 ? TargetPlatform.android : TargetPlatform.iOS));
  }
}
