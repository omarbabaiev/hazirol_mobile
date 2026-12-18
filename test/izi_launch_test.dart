import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/izi_launch.dart';

void main() {
  testWidgets('Launch shows the face, winks and reveals the app',
      (tester) async {
    const end = Key('ready');
    await tester.pumpWidget(const SizedBox(key: end));
    await tester.runAsync(() async {
      final context = tester.element(find.byKey(end));
      for (final name in ['face', 'word', 'wink']) {
        await precacheImage(AssetImage('assets/images/izi_$name.png'), context);
      }
    });
    await tester.pumpWidget(const IziLaunch(child: SizedBox(key: end)));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(end), findsNothing);
    expect(
        find.byWidgetPredicate((w) =>
            w is Image &&
            w.image == const AssetImage('assets/images/izi_face.png')),
        findsOneWidget);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 180));
    expect(
        find.byWidgetPredicate((w) =>
            w is Image &&
            w.image == const AssetImage('assets/images/izi_wink.png')),
        findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byKey(end), findsOneWidget);
  });
}
