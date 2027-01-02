import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_icon_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_option_card.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_press.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

void main() {
  testWidgets(
    'Quick tap inside scrollable depresses TactileButton immediately and holds briefly',
    (tester) async {
      final events = <bool>[];
      var taps = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  TactileButton(
                    label: 'Başla',
                    onPressChanged: events.add,
                    onPressed: () => taps++,
                  ),
                  const SizedBox(height: 1200),
                ],
              ),
            ),
          ),
        ),
      );

      final center = tester.getCenter(find.byType(TactileButton));
      final gesture = await tester.startGesture(center);
      await tester.pump();

      // Immediately depressed on pointer down inside a scrollable.
      expect(events, [true]);

      // Quick release after 20 ms fires tap immediately but holds visual press.
      await tester.pump(const Duration(milliseconds: 20));
      await gesture.up();
      await tester.pump();

      expect(taps, 1);
      expect(events, [true]);

      // Still depressed before minHold elapses.
      await tester.pump(const Duration(milliseconds: 50));
      expect(events, [true]);

      // Releases once minHold completes.
      await tester.pump(TactilePressController.defaultMinHold);
      expect(events, [true, false]);

      await tester.pumpAndSettle();
    },
  );

  testWidgets('Dragging past slop cancels press immediately without firing tap',
      (tester) async {
    final events = <bool>[];
    var taps = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                TactileButton(
                  label: 'Başla',
                  onPressChanged: events.add,
                  onPressed: () => taps++,
                ),
                const SizedBox(height: 1200),
              ],
            ),
          ),
        ),
      ),
    );

    final center = tester.getCenter(find.byType(TactileButton));
    final gesture = await tester.startGesture(center);
    await tester.pump();
    expect(events, [true]);

    await gesture.moveBy(const Offset(0, -24));
    await tester.pump();

    // Cancelled immediately, no need to wait for minHold.
    expect(events, [true, false]);
    expect(taps, 0);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(taps, 0);
  });

  testWidgets('Long hold stays pressed until pointer up then releases promptly',
      (tester) async {
    final events = <bool>[];
    var taps = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: Center(
            child: TactileButton(
              label: 'Saxla',
              onPressChanged: events.add,
              onPressed: () => taps++,
            ),
          ),
        ),
      ),
    );

    final gesture =
        await tester.startGesture(tester.getCenter(find.byType(TactileButton)));
    await tester.pump();
    expect(events, [true]);

    await tester.pump(const Duration(milliseconds: 220));
    expect(events, [true]);

    await gesture.up();
    await tester.pump();
    expect(events, [true, false]);
    expect(taps, 1);

    await tester.pumpAndSettle();
  });

  testWidgets(
    'Quick taps animate TactileIconButton and TactileOptionCard inside ListView',
    (tester) async {
      var iconTaps = 0;
      var cardTaps = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: ListView(
              children: [
                TactileIconButton(
                  icon: PhosphorIconsBold.gear,
                  tooltip: 'Ayarlar',
                  onPressed: () => iconTaps++,
                ),
                TactileOptionCard(
                  labelId: 'A',
                  text: 'Variant A',
                  state: OptionCardState.idle,
                  onTap: () => cardTaps++,
                ),
              ],
            ),
          ),
        ),
      );

      final iconFinder = find.byType(TactileIconButton);
      final iconGesture =
          await tester.startGesture(tester.getCenter(iconFinder));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      await iconGesture.up();
      await tester.pump(const Duration(milliseconds: 20));
      expect(iconTaps, 1);

      final iconContainer = tester.widget<AnimatedContainer>(
        find.descendant(
          of: iconFinder,
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect(iconContainer.margin, const EdgeInsets.only(top: 3, bottom: 0));
      await tester.pumpAndSettle();

      final cardFinder = find.byType(TactileOptionCard);
      final cardGesture =
          await tester.startGesture(tester.getCenter(cardFinder));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      await cardGesture.up();
      await tester.pump(const Duration(milliseconds: 20));
      expect(cardTaps, 1);

      final cardContainer = tester
          .widgetList<AnimatedContainer>(
            find.descendant(
              of: cardFinder,
              matching: find.byType(AnimatedContainer),
            ),
          )
          .first;
      expect(cardContainer.margin, const EdgeInsets.only(top: 3, bottom: 0));
      await tester.pumpAndSettle();
    },
  );
}
