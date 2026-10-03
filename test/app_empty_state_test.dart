import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/widgets/app_empty_state.dart';

void main() {
  testWidgets('shows title, message and fires action', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppEmptyState(
            icon: Icons.inbox,
            title: 'Boşdur',
            message: 'Heç nə yoxdur',
            actionLabel: 'Yenilə',
            onAction: () => taps++,
          ),
        ),
      ),
    );

    expect(find.text('Boşdur'), findsOneWidget);
    expect(find.text('Heç nə yoxdur'), findsOneWidget);
    await tester.tap(find.text('Yenilə'));
    expect(taps, 1);
  });

  testWidgets('scrollable variant supports pull-to-refresh', (tester) async {
    var refreshed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RefreshIndicator(
            onRefresh: () async => refreshed = true,
            child: const AppEmptyState(icon: Icons.inbox, title: 'Boşdur'),
          ),
        ),
      ),
    );

    await tester.fling(find.text('Boşdur'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(refreshed, isTrue);
  });
}
