import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/widgets/diamond_count.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_art.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';

class _Wallet extends Fake implements RewardRepository {
  @override
  RewardState state = const RewardState(day: 1, streak: 1, balance: 97);
}

void main() {
  for (final (amount, count, spacing) in [
    (10, 10, 100),
    (25, 25, 65),
    (35, 15, 65)
  ]) {
    testWidgets(
        '$amount diamonds arrive with $count synchronized sounds and balance updates',
        (tester) async {
      final wallet = _Wallet();
      final balance = ValueNotifier(97);
      final sounds = <String>[];
      const channel = MethodChannel('hazirol/sounds');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'play') sounds.add(call.arguments as String);
        return null;
      });
      final enabled = Sfx.enabled.value;
      Sfx.enabled.value = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      addTearDown(() {
        Sfx.enabled.value = enabled;
        messenger.setMockMethodCallHandler(channel, null);
      });
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Builder(
        builder: (context) => Column(children: [
          ValueListenableBuilder<int>(
              valueListenable: balance,
              builder: (_, value, __) => DiamondCount(value, wallet: wallet)),
          TextButton(
              onPressed: () => showDialog<void>(
                    context: context,
                    builder: (context) => Center(
                        child: TextButton(
                            onPressed: () {
                              wallet.state = RewardState(
                                  day: 1, streak: 1, balance: 97 + amount);
                              DiamondCount.deliver(
                                  wallet, amount, const Offset(240, 350));
                              balance.value = 97 + amount;
                              Navigator.of(context).pop();
                            },
                            child: const Text('Collect'))),
                  ),
              child: const Text('Open')),
        ]),
      ))));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Collect'));
      await tester.pump();
      await tester.pump();
      final flight = find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is WalletDiamondFlight);
      await tester
          .pump(const Duration(milliseconds: DiamondDelivery.travel - 1));
      expect(flight, findsOneWidget);
      expect(find.text('97'), findsOneWidget);
      expect(sounds, isEmpty);
      for (var i = 0; i < count; i++) {
        await tester.pump(Duration(milliseconds: i == 0 ? 1 : spacing));
        final expected = 97 + (amount * (i + 1) / count).round();
        expect(find.text('$expected'), findsOneWidget);
        expect(sounds, hasLength(i + 1));
      }
      expect(sounds.last, Sfx.gemNotes.last.path);
      await tester.pumpAndSettle();
      expect(flight, findsNothing);
      expect(sounds, hasLength(count));
      expect(find.text('${97 + amount}'), findsOneWidget);
    });
  }
}
