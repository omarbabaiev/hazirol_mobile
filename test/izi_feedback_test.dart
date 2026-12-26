import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';

void main() {
  testWidgets('İzi notices replace each other, dismiss and expire',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      home: const Scaffold(body: Text('Səhifə')),
    ));
    final context = tester.element(find.text('Səhifə'));
    showIziNotice(context, 'Xəta');
    await tester.pumpAndSettle();
    expect(find.text('Xəta'), findsOneWidget);
    expect(find.text('İzi'), findsOneWidget);
    showIziNotice(context, 'Hazırdır', success: true);
    await tester.pumpAndSettle();
    expect(find.text('Xəta'), findsNothing);
    expect(find.text('Hazırdır'), findsOneWidget);
    expect(find.text('Əla!'), findsOneWidget);
    await tester.tap(find.byTooltip('Bağla'));
    await tester.pumpAndSettle();
    expect(find.text('Hazırdır'), findsNothing);
    showIziNotice(context, 'Yenidən cəhd et');
    await tester.pump();
    await tester.pump(const Duration(seconds: 6));
    expect(find.text('Yenidən cəhd et'), findsNothing);
  });

  testWidgets('İzi notice renders in dark mode and supports swipe-up dismiss',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      home: const Scaffold(body: Text('Səhifə')),
    ));
    final context = tester.element(find.text('Səhifə'));
    showIziNotice(context, 'Sınaq bildirişi');
    await tester.pumpAndSettle();
    expect(find.text('Sınaq bildirişi'), findsOneWidget);

    await tester.drag(find.text('Sınaq bildirişi'), const Offset(0, -160));
    await tester.pumpAndSettle();
    expect(find.text('Sınaq bildirişi'), findsNothing);
  });
}
