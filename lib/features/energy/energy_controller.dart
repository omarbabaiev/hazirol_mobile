import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/core/app_logger.dart';

/// Immutable snapshot of a learner's energy state.
@immutable
class EnergyState {
  const EnergyState({
    required this.current,
    required this.max,
    required this.lastRechargeAt,
    required this.freeClaimDay,
    required this.todayOrdinal,
    this.unlimited = false,
    this.interval = EnergyController.rechargeInterval,
    this.widgetHourlyBonus = 0,
    this.widgetActive = false,
    this.nextWidgetAt,
    this.fullAt,
    this.refillCostDiamonds,
    this.adBonusStep = 5,
    this.adsRemainingToday = 0,
  });

  final int current;
  final int max;
  final DateTime lastRechargeAt;
  final int? freeClaimDay;
  final int todayOrdinal;
  final bool unlimited;
  final Duration interval;
  final int widgetHourlyBonus;
  final bool widgetActive;
  final DateTime? nextWidgetAt;
  final DateTime? fullAt;
  bool get widgetOffer => !unlimited && widgetHourlyBonus > 0;
  final int? refillCostDiamonds;
  final int adBonusStep;
  final int adsRemainingToday;

  bool get isFull => unlimited || current >= max;
  bool get isEmpty => !unlimited && current <= 0;
  bool get hasEnergy => unlimited || current > 0;
  bool get hasFreeClaim =>
      !unlimited && !isFull && freeClaimDay != todayOrdinal;
  bool get freeClaimedToday => freeClaimDay == todayOrdinal;
  double get fraction => unlimited
      ? 1.0
      : max <= 0
          ? 0
          : (current / max).clamp(0.0, 1.0);

  Duration timeUntilFull(DateTime now, Duration interval) {
    if (isFull) return Duration.zero;
    final missing = max - current;
    final elapsed = now.difference(lastRechargeAt);
    final safeElapsed = elapsed.isNegative ? Duration.zero : elapsed;
    final totalNeeded = interval * missing;
    final remaining = fullAt?.difference(now) ?? totalNeeded - safeElapsed;
    return remaining.isNegative ? Duration.zero : remaining;
  }
}

/// Manages per-account energy balance, timed regeneration, and daily free refills.
class EnergyController extends ChangeNotifier {
  EnergyController(
    this._store, {
    AuthRepository? auth,
    DateTime Function()? now,
  })  : _auth = auth,
        _calendar = now ?? BakuClock.now,
        _now = now ?? DateTime.now {
    _lastAccountKey = _auth?.currentUser?.accountKey;
    _auth?.changes.addListener(_onAuthChanged);
  }

  static const int maxEnergy = 25;
  static const int defaultInitialEnergy = 6;
  static const int bonusStep = 5;
  static const Duration rechargeInterval = Duration(minutes: 60);

  final KeyValueStore _store;
  final AuthRepository? _auth;
  final DateTime Function() _calendar;
  final DateTime Function() _now;
  String? _lastAccountKey;

  void _onAuthChanged() {
    final next = _auth?.currentUser?.accountKey;
    if (next == _lastAccountKey) return;
    _lastAccountKey = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _auth?.changes.removeListener(_onAuthChanged);
    super.dispose();
  }

  String _storageKey() {
    final account = _auth?.currentUser?.accountKey ?? 'guest';
    return 'v1_energy_$account';
  }

  int _dayOrdinal(DateTime dt) {
    return DateTime.utc(dt.year, dt.month, dt.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
  }

  Future<void> _pending = Future.value();
  Future<T> _serial<T>(Future<T> Function() action) {
    final key = _storageKey();
    final result = _pending.then((_) {
      if (_storageKey() != key) throw StateError('Account changed');
      return action();
    });
    _pending = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  EnergyState _readRaw(DateTime now) {
    final raw = _store.read<Map<dynamic, dynamic>>(_storageKey());
    final today = _dayOrdinal(_calendar());
    final adsLeft = raw?['adDay'] == today ? (raw?['adsLeft'] as int? ?? 3) : 3;
    if (raw == null) {
      // Anchor initial timer so a fresh session mirrors ~18h 31m remaining.
      final seeded = EnergyState(
        current: defaultInitialEnergy,
        max: maxEnergy,
        lastRechargeAt: now.subtract(const Duration(minutes: 29)),
        freeClaimDay: null,
        todayOrdinal: today,
        adsRemainingToday: adsLeft,
      );

      return seeded;
    }

    final savedCurrent =
        ((raw['current'] as int?) ?? defaultInitialEnergy).clamp(0, maxEnergy);
    final savedAt =
        DateTime.tryParse(raw['lastRechargeAt']?.toString() ?? '') ?? now;
    final freeClaimDay = raw['freeClaimDay'] as int?;

    if (savedCurrent >= maxEnergy) {
      return EnergyState(
        current: maxEnergy,
        max: maxEnergy,
        lastRechargeAt: now,
        freeClaimDay: freeClaimDay,
        todayOrdinal: today,
        adsRemainingToday: adsLeft,
      );
    }

    final elapsed = now.difference(savedAt);
    final gained = elapsed.isNegative
        ? 0
        : elapsed.inSeconds ~/ rechargeInterval.inSeconds;
    if (gained <= 0) {
      return EnergyState(
        current: savedCurrent,
        max: maxEnergy,
        lastRechargeAt: savedAt,
        freeClaimDay: freeClaimDay,
        todayOrdinal: today,
        adsRemainingToday: adsLeft,
      );
    }

    final nextCurrent = (savedCurrent + gained).clamp(0, maxEnergy);
    final nextAt =
        nextCurrent >= maxEnergy ? now : savedAt.add(rechargeInterval * gained);
    return EnergyState(
      current: nextCurrent,
      max: maxEnergy,
      lastRechargeAt: nextAt,
      freeClaimDay: freeClaimDay,
      todayOrdinal: today,
      adsRemainingToday: adsLeft,
    );
  }

  Map<String, dynamic> _encode(EnergyState state) => {
        'current': state.current,
        'adDay': _store.read<Map>(_storageKey())?['adDay'],
        'adsLeft': _store.read<Map>(_storageKey())?['adsLeft'],
        'refillRevision':
            _store.read<Map>(_storageKey())?['refillRevision'] ?? 0,
        'lastRechargeAt': state.lastRechargeAt.toUtc().toIso8601String(),
        'freeClaimDay': state.freeClaimDay,
      };

  EnergyState get state {
    final now = _now();
    final value = _readRaw(now);
    if (_store.read<Map>(_storageKey()) == null) {
      _serial<void>(() async {
        final key = _storageKey();
        if (_store.read<Map>(key) == null) {
          await _store.write(key, _encode(value));
        }
      }).catchError((Object e) =>
          logIgnoredError('energy_controller.persist_snapshot', e));
    }
    return value;
  }

  Duration timeUntilNext(EnergyState snapshot) {
    if (snapshot.isFull) return Duration.zero;
    final regular = snapshot.lastRechargeAt.add(snapshot.interval);
    final widget = snapshot.nextWidgetAt;
    final next = widget != null && widget.isBefore(regular) ? widget : regular;
    final remaining = next.difference(_now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  /// Expose the time-based balance immediately, even when remote sync is throttled.
  void onRechargeDue() {
    notifyListeners();
    sync();
  }

  /// Re-read inside the queue so regeneration never overwrites a later spend.
  void sync() {
    _serial(() async {
      final key = _storageKey();
      final raw = _store.read<Map>(key);
      final next = _readRaw(_now());
      if (raw?['current'] != next.current) {
        await _store.write(key, _encode(next));
        notifyListeners();
      }
    });
  }

  static const streakLength = 5;
  static const streakBonus = 6;

  Future<int> grantStreakBonus({int milestones = 1}) =>
      _grant(streakBonus * milestones, daily: false);

  /// Grants the daily free +5 energy bonus if eligible.
  Future<int> claimFree() => _grant(bonusStep, daily: true);

  Future<bool> claimAdReward(String nonce) async =>
      await _grant(bonusStep, daily: false, ad: true) > 0;

  Future<int> _grant(int amount, {required bool daily, bool ad = false}) =>
      _serial(() async {
        final now = _now();
        final current = _readRaw(now);
        if ((ad && current.adsRemainingToday <= 0) ||
            amount <= 0 ||
            current.isFull ||
            (daily && !current.hasFreeClaim)) {
          return 0;
        }

        final nextCurrent = (current.current + amount).clamp(0, maxEnergy);
        final gained = nextCurrent - current.current;
        final next = EnergyState(
          current: nextCurrent,
          max: maxEnergy,
          lastRechargeAt:
              nextCurrent >= maxEnergy ? now : current.lastRechargeAt,
          freeClaimDay: daily ? current.todayOrdinal : current.freeClaimDay,
          todayOrdinal: current.todayOrdinal,
        );
        final data = _encode(next);
        if (ad) {
          data['adDay'] = current.todayOrdinal;
          data['adsLeft'] = current.adsRemainingToday - 1;
        }
        await _store.write(_storageKey(), data);
        notifyListeners();
        return gained;
      });

  /// Deducts [amount] energy down to 0. Returns true when at least 1 unit was spent.
  Future<bool> consume([int amount = 1]) => _serial(() async {
        if (amount <= 0) return true;
        final now = _now();
        final current = _readRaw(now);
        if (current.current <= 0) return false;
        final nextCurrent = (current.current - amount).clamp(0, maxEnergy);
        final next = EnergyState(
          current: nextCurrent,
          max: maxEnergy,
          // When dropping from full, start the recharge timer from now.
          lastRechargeAt: current.isFull ? now : current.lastRechargeAt,
          freeClaimDay: current.freeClaimDay,
          todayOrdinal: current.todayOrdinal,
        );
        await _store.write(_storageKey(), _encode(next));
        notifyListeners();
        return true;
      });

  /// Restores energy to [maxEnergy].
  Future<void> refillFull() => _serial(() async {
        final now = _now();
        final current = _readRaw(now);
        final next = EnergyState(
          current: maxEnergy,
          max: maxEnergy,
          lastRechargeAt: now,
          freeClaimDay: current.freeClaimDay,
          todayOrdinal: current.todayOrdinal,
        );
        // The receipt and the refill must survive or disappear together.
        final data = _encode(next);
        data['refillRevision'] = (data['refillRevision'] as int) + 1;
        await _store.write(_storageKey(), data);
        notifyListeners();
      });
}

/// Formats a countdown in concise Azerbaijani uppercase for the Energy header.
String formatEnergyCountdown(Duration duration) {
  if (duration <= Duration.zero) return 'HAZIRDIR';
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  final seconds = duration.inSeconds.remainder(60);
  if (hours > 0) {
    return '$hours SAAT $minutes DƏQ';
  }
  if (minutes > 0) {
    return '$minutes DƏQ $seconds SAN';
  }
  return '$seconds SAN';
}
