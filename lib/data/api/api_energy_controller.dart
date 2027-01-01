import 'dart:async';
import 'package:flutter/services.dart';
import 'package:hazirol_mobile/core/app_logger.dart';

import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/json_read.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/energy/energy_controller.dart';

/// Server-authoritative energy controller backed by `/api/v1/energy/*`.
/// Extends [EnergyController] so existing screens work transparently while
/// keeping every balance, claim, consume, and refill strictly server-verified.
class ApiEnergyController extends EnergyController {
  ApiEnergyController({
    required ApiClient client,
    required KeyValueStore store,
    required AuthRepository auth,
    Future<void> Function()? onWalletChanged,
    DateTime Function()? now,
  })  : _client = client,
        _energyStore = store,
        _auth = auth,
        _onWalletChanged = onWalletChanged,
        _clock = now ?? DateTime.now,
        _baku = now ?? BakuClock.now,
        super(store, auth: auth, now: now) {
    _auth.changes.addListener(_handleAuthChange);
    _lastUserId = _auth.currentUser?.id;
    if (_lastUserId != null) {
      _hydrateCache(_lastUserId!);
    }
    if (_auth.isAuthenticated) {
      unawaited(refreshRemote());
    }
  }

  static String _cacheKey(String userId) => 'api_energy_cache_$userId';

  final ApiClient _client;
  final KeyValueStore _energyStore;
  final AuthRepository _auth;
  final Future<void> Function()? _onWalletChanged;
  final DateTime Function() _clock;
  final DateTime Function() _baku;

  String? _lastUserId;
  _RemoteEnergySnapshot? _snapshot;
  Future<void>? _syncInFlight;
  DateTime? _lastSyncAt;
  bool _disposed = false;
  int _revision = 0;
  static const _widgets = MethodChannel('com.hazirol.mobile/widgets');

  bool get hasLoadedRemote => _snapshot != null;

  int get _todayOrdinal {
    final dt = _baku();
    return DateTime.utc(dt.year, dt.month, dt.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
  }

  void _handleAuthChange() {
    final nextUser = _auth.currentUser?.id;
    if (nextUser == _lastUserId) return;
    _revision++;
    _lastUserId = nextUser;
    _snapshot = null;
    _lastSyncAt = null;
    if (nextUser != null) {
      _hydrateCache(nextUser);
    }
    if (!_disposed) notifyListeners();
    if (nextUser != null && _auth.isAuthenticated) {
      unawaited(refreshRemote(force: true));
    }
  }

  void _hydrateCache(String userId) {
    final raw = _energyStore.read<Map<dynamic, dynamic>>(_cacheKey(userId));
    if (raw == null) return;
    final current = jIntOrNull(raw['current']);
    final max = jIntOrNull(raw['max']);
    final lastRecharge = jDate(raw['lastRechargeAt']);
    if (current == null || max == null || lastRecharge == null) return;
    _snapshot = _RemoteEnergySnapshot(
      current: current,
      max: max,
      interval: _interval(raw),
      widgetHourlyBonus: jInt(raw['widgetHourlyBonus']),
      widgetUntil: jDate(raw['widgetUntil']),
      nextWidgetAt: jDate(raw['nextWidgetAt']),
      fullAt: jDate(raw['fullAt']),
      unlimited: jBool(raw['unlimited']),
      lastRechargeAt: lastRecharge,
      freeClaimAvailable: jBool(raw['freeClaimAvailable']),
      freeClaimedToday: jBool(raw['freeClaimedToday']),
      refillCostDiamonds: jIntOrNull(raw['refillCostDiamonds']),
      adBonusStep: jInt(raw['adBonusStep'], EnergyController.bonusStep),
      adsRemainingToday: jInt(raw['adsRemainingToday']),
      cachedDayOrdinal: jIntOrNull(raw['cachedDayOrdinal']),
    );
  }

  void _persistCache(String? userId, _RemoteEnergySnapshot snap) {
    if (userId == null || userId.isEmpty) return;
    unawaited(
      _energyStore.write(_cacheKey(userId), {
        'current': snap.current,
        'rechargeSeconds': snap.interval.inSeconds,
        'widgetHourlyBonus': snap.widgetHourlyBonus,
        'widgetUntil': snap.widgetUntil?.toIso8601String(),
        'nextWidgetAt': snap.nextWidgetAt?.toIso8601String(),
        'fullAt': snap.fullAt?.toIso8601String(),
        'max': snap.max,
        'unlimited': snap.unlimited,
        'lastRechargeAt': snap.lastRechargeAt.toIso8601String(),
        'freeClaimAvailable': snap.freeClaimAvailable,
        'freeClaimedToday': snap.freeClaimedToday,
        if (snap.refillCostDiamonds != null)
          'refillCostDiamonds': snap.refillCostDiamonds,
        'adBonusStep': snap.adBonusStep,
        'adsRemainingToday': snap.adsRemainingToday,
        'cachedDayOrdinal': snap.cachedDayOrdinal ?? _todayOrdinal,
      }).catchError((Object e) =>
          logIgnoredError('api_energy_controller.persist_snapshot', e)),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _auth.changes.removeListener(_handleAuthChange);
    super.dispose();
  }

  @override
  EnergyState get state {
    final snap = _snapshot;
    final today = _todayOrdinal;
    final now = _clock();
    if (snap == null) {
      // Safe non-blocking initial snapshot until first remote GET finishes.
      return EnergyState(
        current: EnergyController.maxEnergy,
        max: EnergyController.maxEnergy,
        lastRechargeAt: now,
        freeClaimDay: null,
        todayOrdinal: today,
      );
    }

    var current = snap.current;
    final until = snap.widgetUntil;
    var nextWidget = snap.nextWidgetAt;
    final active =
        until != null && now.isBefore(until) && snap.widgetHourlyBonus > 0;
    if (!snap.unlimited &&
        nextWidget != null &&
        until != null &&
        current < snap.max) {
      final cutoff = now.isBefore(until) ? now : until;
      if (!cutoff.isBefore(nextWidget)) {
        final ticks = 1 + cutoff.difference(nextWidget).inHours;
        current = (current + ticks * snap.widgetHourlyBonus).clamp(0, snap.max);
        nextWidget = nextWidget.add(Duration(hours: ticks));
        if (nextWidget.isAfter(until)) nextWidget = null;
      }
    }
    var lastRechargeAt = snap.lastRechargeAt;
    if (!snap.unlimited && current < snap.max) {
      final elapsed = now.difference(snap.lastRechargeAt);
      final gained =
          elapsed.isNegative ? 0 : elapsed.inSeconds ~/ snap.interval.inSeconds;
      if (gained > 0) {
        current = (current + gained).clamp(0, snap.max);
        lastRechargeAt = current >= snap.max
            ? now
            : snap.lastRechargeAt.add(snap.interval * gained);
      }
    }

    final isSameDay =
        snap.cachedDayOrdinal == null || snap.cachedDayOrdinal == today;
    return EnergyState(
      current: current,
      max: snap.max,
      lastRechargeAt: lastRechargeAt,
      freeClaimDay: isSameDay
          ? (snap.freeClaimedToday
              ? today
              : (snap.freeClaimAvailable ? null : today))
          : null,
      todayOrdinal: today,
      unlimited: snap.unlimited,
      interval: snap.interval,
      widgetHourlyBonus: snap.widgetHourlyBonus,
      widgetActive: active,
      nextWidgetAt: active && current < snap.max ? nextWidget : null,
      fullAt: snap.fullAt,
      refillCostDiamonds: snap.refillCostDiamonds,
      adBonusStep: snap.adBonusStep,
      adsRemainingToday: snap.adsRemainingToday,
    );
  }

  @override
  void sync() {
    if (!_auth.isAuthenticated) return;
    final last = _lastSyncAt;
    if (last != null &&
        _clock().difference(last) < const Duration(seconds: 10)) {
      return;
    }
    unawaited(refreshRemote());
  }

  Future<void> refreshRemote({bool force = false}) {
    if (!_auth.isAuthenticated) return Future.value();
    if (!force && _syncInFlight != null) return _syncInFlight!;
    final userId = _auth.currentUser?.id;
    if (force) _revision++;
    final future = _fetchEnergy(userId);
    _syncInFlight = future;
    return future.whenComplete(() {
      if (identical(_syncInFlight, future)) _syncInFlight = null;
    });
  }

  Future<void> _fetchEnergy(String? expectedUserId) async {
    final revision = _revision;
    bool valid() =>
        !_disposed &&
        revision == _revision &&
        expectedUserId == _auth.currentUser?.id;
    try {
      bool? installed;
      try {
        installed = await _widgets
            .invokeMethod<bool>('installed')
            .timeout(const Duration(seconds: 2));
      } catch (_) {
        // Unknown OS status must never clear a previously reported widget.
      }
      if (!valid()) return;
      final json = await _client.get(ApiConstants.energy, auth: true);
      if (!valid() || json == null) return;
      final until = jDate(json['widgetUntil']);
      final renew = until == null || until.difference(_clock()).inHours < 23;
      final report =
          installed == true ? renew : installed == false && until != null;
      if (report &&
          jInt(json['widgetHourlyBonus']) > 0 &&
          !jBool(json['unlimited'])) {
        try {
          final updated = await _client.post(ApiConstants.energyWidget,
              body: {'installed': installed}, auth: true);
          if (!valid()) return;
          if (updated != null) {
            _applyJson(updated);
            return;
          }
        } catch (_) {
          if (!valid()) return;
        }
      }
      _applyJson(json);
    } catch (_) {}
  }

  static Duration _interval(Map<dynamic, dynamic> data) =>
      Duration(seconds: jInt(data['rechargeSeconds'], 3600).clamp(1, 86400));

  /// Applies an energy snapshot returned inline by another endpoint (e.g.
  /// `PUT /exam/attempts/{id}/questions/{qid}/answer`) to avoid a duplicate
  /// HTTP round-trip.
  void applyServerJson(Map<String, dynamic> json) {
    if (_disposed || !_auth.isAuthenticated) return;
    _applyJson(json);
  }

  void _applyJson(Map<String, dynamic> json) {
    final now = _clock();
    final current = jInt(json['current'], EnergyController.maxEnergy);
    final max = jInt(json['max'], EnergyController.maxEnergy);
    final unlimited = jBool(json['unlimited']);
    final lastRecharge = jDate(json['lastRechargeAt']) ?? now;
    final secondsUntilFull = jIntOrNull(json['secondsUntilFull']);
    final interval = _interval(json);
    final nextRecharge =
        jDate(json['nextRegularRechargeAt'] ?? json['nextRechargeAt']);
    var effectiveLastRecharge = lastRecharge;
    if (!unlimited && current < max) {
      // Anchor both the countdown and projected balance to the same deadline.
      if (nextRecharge != null) {
        effectiveLastRecharge = nextRecharge.subtract(interval);
      } else if (secondsUntilFull != null && secondsUntilFull >= 0) {
        effectiveLastRecharge = now.subtract(
          interval * (max - current) - Duration(seconds: secondsUntilFull),
        );
      }
    }

    final next = _RemoteEnergySnapshot(
      current: current,
      max: max,
      unlimited: unlimited,
      lastRechargeAt: effectiveLastRecharge,
      interval: interval,
      widgetHourlyBonus: jInt(json['widgetHourlyBonus']),
      widgetUntil: jDate(json['widgetUntil']),
      nextWidgetAt: jDate(json['nextWidgetAt']),
      fullAt: secondsUntilFull == null
          ? null
          : now.add(Duration(seconds: secondsUntilFull)),
      freeClaimAvailable: jBool(json['freeClaimAvailable']),
      freeClaimedToday: jBool(json['freeClaimedToday']),
      refillCostDiamonds: jIntOrNull(json['refillCostDiamonds']),
      adBonusStep: jInt(json['adBonusStep'], EnergyController.bonusStep),
      adsRemainingToday: jInt(json['adsRemainingToday']),
      cachedDayOrdinal: _todayOrdinal,
    );
    _revision++;
    _snapshot = next;
    _persistCache(_auth.currentUser?.id, next);
    _lastSyncAt = now;
    if (!_disposed) notifyListeners();
  }

  @override
  Future<int> claimFree() async {
    if (!_auth.isAuthenticated) return 0;
    final expectedUserId = _auth.currentUser?.id;
    final before = state.current;
    final json = await _client.post(
      ApiConstants.energyClaimDailyFree,
      auth: true,
    );
    if (_disposed || json == null || expectedUserId != _auth.currentUser?.id) {
      return 0;
    }
    _applyJson(json);
    return (state.current - before).clamp(0, state.max);
  }

  @override
  Future<bool> consume([int amount = 1]) async {
    // Server only accepts energy consumption tied to an attemptId + questionId.
    await refreshRemote(force: true);
    return state.hasEnergy;
  }

  Future<bool> consumeForQuestion({
    required String attemptId,
    required String questionId,
    int amount = 1,
    String? idempotencyKey,
  }) async {
    if (!_auth.isAuthenticated) return false;
    final expectedUserId = _auth.currentUser?.id;
    final key = idempotencyKey ?? newIdempotencyKey();
    final json = await _client.post(
      ApiConstants.energyConsume,
      auth: true,
      body: {
        'amount': amount,
        'attemptId': attemptId,
        'questionId': questionId,
        'idempotencyKey': key,
      },
    );
    if (_disposed || json == null || expectedUserId != _auth.currentUser?.id) {
      return false;
    }
    final energyMap = jMap(json['energy']);
    if (energyMap != null) _applyJson(energyMap);
    return jBool(json['charged']);
  }

  @override
  Future<void> refillFull() async {
    await refillFromServer();
  }

  Future<bool> refillFromServer({String? idempotencyKey}) async {
    if (!_auth.isAuthenticated) return false;
    final expectedUserId = _auth.currentUser?.id;
    final key = idempotencyKey ?? newIdempotencyKey();
    final json = await _client.post(
      ApiConstants.energyRefill,
      auth: true,
      headers: {'Idempotency-Key': key},
    );
    if (_disposed || json == null || expectedUserId != _auth.currentUser?.id) {
      return false;
    }
    _applyJson(json);
    await _onWalletChanged?.call();
    return true;
  }

  @override
  Future<bool> claimAdReward(String nonce) async {
    if (!_auth.isAuthenticated) return false;
    final expectedUserId = _auth.currentUser?.id;
    final json = await _client.post(
      ApiConstants.energyClaimAdReward,
      auth: true,
      body: {'nonce': nonce},
    );
    if (_disposed || json == null || expectedUserId != _auth.currentUser?.id) {
      return false;
    }
    _applyJson(json);
    return true;
  }

  @override
  Future<int> grantStreakBonus({int milestones = 1}) async {
    await refreshRemote(force: true);
    return 0;
  }
}

class _RemoteEnergySnapshot {
  const _RemoteEnergySnapshot({
    required this.current,
    required this.interval,
    required this.widgetHourlyBonus,
    required this.widgetUntil,
    required this.nextWidgetAt,
    required this.fullAt,
    required this.max,
    required this.unlimited,
    required this.lastRechargeAt,
    required this.freeClaimAvailable,
    required this.freeClaimedToday,
    required this.refillCostDiamonds,
    required this.adBonusStep,
    required this.adsRemainingToday,
    this.cachedDayOrdinal,
  });

  final int current;
  final Duration interval;
  final int widgetHourlyBonus;
  final DateTime? widgetUntil;
  final DateTime? nextWidgetAt;
  final DateTime? fullAt;
  final int max;
  final bool unlimited;
  final DateTime lastRechargeAt;
  final bool freeClaimAvailable;
  final bool freeClaimedToday;
  final int? refillCostDiamonds;
  final int adBonusStep;
  final int adsRemainingToday;
  final int? cachedDayOrdinal;
}
