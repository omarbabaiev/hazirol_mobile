import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/utils/debouncer.dart';

void main() {
  group('MultiTapGuard', () {
    test('allows initial tap and blocks rapid multi-taps within window', () {
      final guard = MultiTapGuard(window: const Duration(milliseconds: 300));
      expect(guard.allow(), isTrue);
      expect(guard.allow(), isFalse);
      expect(guard.allow(), isFalse);
    });

    test('runs async action and prevents concurrent re-entry', () async {
      final guard = MultiTapGuard(window: const Duration(milliseconds: 300));
      var count = 0;

      Future<void> action() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        count++;
      }

      final f1 = guard.run(action);
      final f2 = guard.run(action);
      final f3 = guard.run(action);

      await Future.wait([f1, f2, f3]);
      expect(count, equals(1));
    });
  });

  group('Throttler', () {
    test('fires leading-edge call and suppresses trailing rapid calls', () {
      final throttler = Throttler(duration: const Duration(milliseconds: 200));
      var calls = 0;

      throttler.run(() => calls++);
      throttler.run(() => calls++);
      throttler.run(() => calls++);

      expect(calls, equals(1));
    });
  });

  group('Debouncer', () {
    test('delays execution and resets timer on consecutive calls', () async {
      final debouncer = Debouncer(delay: const Duration(milliseconds: 50));
      var calls = 0;

      debouncer.run(() => calls++);
      debouncer.run(() => calls++);
      debouncer.run(() => calls++);

      expect(calls, equals(0));
      await Future<void>.delayed(const Duration(milliseconds: 70));
      expect(calls, equals(1));
    });
  });
}
