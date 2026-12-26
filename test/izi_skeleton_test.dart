import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';

void main() {
  for (final disableAnimations in [false, true]) {
    testWidgets(
        'All Izi animated skeletons render without error (disableAnimations=$disableAnimations)',
        (tester) async {
      final skeletons = <Widget>[
        const IziSubjectsSkeleton(),
        const IziTopicsSkeleton(),
        const IziQuizSkeleton(),
        const IziLeaderboardSkeleton(),
        const IziLeaderboardSkeleton(includeHeader: false, rows: 3),
        const IziFeedSkeleton(),
        const IziListSkeleton(rows: 3),
        const IziTextBlockSkeleton(),
        const IziImageSkeleton(height: 100),
      ];

      for (final widget in skeletons) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark(),
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: disableAnimations),
              child: Scaffold(body: widget),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(IziSkeleton), findsOneWidget);
        expect(find.bySemanticsLabel('Yüklənir'), findsOneWidget);
        final skel = tester.widget<IziSkeleton>(find.byType(IziSkeleton));
        expect(skel.enabled, isTrue);
        expect(tester.takeException(), isNull);
      }
    });
  }
}
