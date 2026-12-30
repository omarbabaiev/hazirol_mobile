import 'dart:async';
import 'package:hazirol_mobile/core/app_logger.dart';

import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/network/json_read.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/catalog_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';

class HintConsumeResult {
  const HintConsumeResult({
    required this.questionId,
    required this.eliminatedLabels,
    required this.hintCount,
  });

  final String questionId;
  final List<String> eliminatedLabels;
  final int hintCount;
}

/// Authoritative server-backed rewards, diamond wallet, chests, streak repair,
/// and shop repository wired to `/api/v1/rewards/*`, `/api/v1/shop/*`, and
/// `/api/v1/wallet/*`.
class ApiRewardRepository extends ChangeNotifier
    implements
        OutfitShop,
        WalletHistoryRepository,
        GoalRewardRepository,
        ShopRewardRepository,
        EnergyRewardRepository {
  ApiRewardRepository({
    required ApiClient client,
    required KeyValueStore store,
    required ApiAuthRepository auth,
    required CatalogRepository catalog,
    DateTime Function()? now,
    this.onDailySolvedSynced,
  })  : _client = client,
        _store = store,
        _auth = auth,
        _now = now ?? DateTime.now {
    _lastUserId = _auth.currentUser?.id;
    if (_lastUserId != null) {
      _hydrateCache(_lastUserId!);
    }
    _auth.changes.addListener(_onAuthChanged);
  }

  static const defaultDailyDiamonds = 10;
  static const defaultGoalDiamonds = 15;
  static const defaultTopicDiamonds = 25;
  static const defaultRepairCost = 20;
  static const defaultEnergyRefillCost = 60;

  final ApiClient _client;
  final KeyValueStore _store;
  final ApiAuthRepository _auth;
  final DateTime Function() _now;
  final void Function(int? dailySolved, {int? dayOrdinal})? onDailySolvedSynced;

  static String _cacheKey(String userId) => 'api_rewards_cache_$userId';

  Future<void> _pending = Future.value();
  String? _lastUserId;
  bool _disposed = false;
  bool _hasLoadedRemote = false;

  int? _serverBalance;
  int? _serverDay;
  int? _serverStreak;
  int? _serverLongestStreak;
  int? _longestStreakDay;
  bool _practicedToday = false;
  int? _dailySolved;
  int? _goalForDay;
  int? _freezeArmedDay;
  int? _repairableDay;
  int _repairedStreak = 0;
  int _freezeCount = 0;
  int _hintCount = 0;
  DateTime? _xpBoostUntil;
  int? _claimedGoal;
  bool _dailyClaimed = false;
  bool _goalClaimed = false;
  int _dailyChestAmount = defaultDailyDiamonds;
  int _goalChestAmount = defaultGoalDiamonds;
  Set<String> _topicClaims = const {};
  Set<int> _practiceDays = const {};
  Set<int> _frozenDays = const {};
  Set<int> _repairs = const {};
  int _adsRemainingToday = 0;
  int _repairCost = defaultRepairCost;
  int _energyRefillCost = defaultEnergyRefillCost;
  final Map<ShopItem, int> _itemCosts = {
    ShopItem.streakFreeze: 30,
    ShopItem.xpBoost: 25,
    ShopItem.hint: 15,
  };

  int get adsRemainingToday => _adsRemainingToday;
  int? get repairableDay => _repairableDay;
  int? get longestStreakDay => _longestStreakDay;
  bool get practicedToday => _practicedToday;
  int? get dailySolved => _dailySolved;
  int? get goalForDay => _goalForDay;
  int? get freezeArmedDay => _freezeArmedDay;
  bool get hasLoadedRemote => _hasLoadedRemote;

  void _onAuthChanged() {
    final nextUserId = _auth.currentUser?.id;
    if (nextUserId == _lastUserId) return;
    _lastUserId = nextUserId;
    _resetCache();
    if (nextUserId != null) {
      _hydrateCache(nextUserId);
    }
    if (!_disposed) notifyListeners();
  }

  void _resetCache() {
    _hasLoadedRemote = false;
    _outfitPrices.clear();
    _owned.clear();
    _serverBalance = null;
    _serverDay = null;
    _serverStreak = null;
    _serverLongestStreak = null;
    _longestStreakDay = null;
    _practicedToday = false;
    _dailySolved = null;
    _goalForDay = null;
    _freezeArmedDay = null;
    _repairableDay = null;
    _repairedStreak = 0;
    _freezeCount = 0;
    _hintCount = 0;
    _xpBoostUntil = null;
    _claimedGoal = null;
    _dailyClaimed = false;
    _goalClaimed = false;
    _dailyChestAmount = defaultDailyDiamonds;
    _goalChestAmount = defaultGoalDiamonds;
    _topicClaims = const {};
    _practiceDays = const {};
    _frozenDays = const {};
    _repairs = const {};
    _adsRemainingToday = 0;
  }

  void _hydrateCache(String userId) {
    final raw = _store.read<Map<dynamic, dynamic>>(_cacheKey(userId));
    if (raw == null) return;
    final saved = raw['outfits'];
    if (saved is List) {
      _owned.addAll(Outfit.values.where((o) => saved.contains(o.code)));
    }
    _serverBalance = jIntOrNull(raw['balance']);
    _serverDay = jIntOrNull(raw['day']);
    _serverStreak = jIntOrNull(raw['streak']);
    _serverLongestStreak = jIntOrNull(raw['longestStreak']);
    _longestStreakDay = jIntOrNull(raw['longestStreakDay']);
    _practicedToday = jBool(raw['practicedToday']);
    _dailySolved = jIntOrNull(raw['dailySolved']);
    _goalForDay = jIntOrNull(raw['goalForDay']);
    _freezeArmedDay = jIntOrNull(raw['freezeArmedDay']);
    _repairableDay = jIntOrNull(raw['repairableDay']);
    _repairedStreak = jInt(raw['repairedStreak']);
    _freezeCount = jInt(raw['freezeCount']);
    _hintCount = jInt(raw['hintCount']);
    _xpBoostUntil = jDate(raw['xpBoostUntil']);
    final cg = jIntOrNull(raw['claimedGoal']);
    _claimedGoal = cg != null && cg > 0 ? cg : null;
    _dailyClaimed = jBool(raw['dailyClaimed']);
    _goalClaimed = jBool(raw['goalClaimed']);
    _dailyChestAmount = jInt(raw['dailyChestAmount'], defaultDailyDiamonds);
    _goalChestAmount = jInt(raw['goalChestAmount'], defaultGoalDiamonds);
    _topicClaims = Set.unmodifiable(jStrings(raw['topicClaims']));
    _practiceDays = _intSet(raw['practiceDays']);
    _frozenDays = _intSet(raw['frozenDays']);
    _repairs = _intSet(raw['repairs']);
    _adsRemainingToday = jInt(raw['adsRemainingToday']);
    _repairCost = jInt(raw['repairCost'], defaultRepairCost);
    _energyRefillCost = jInt(raw['energyRefillCost'], defaultEnergyRefillCost);
    final rawCosts = jMap(raw['itemCosts']);
    if (rawCosts != null) {
      for (final item in ShopItem.values) {
        final v = jIntOrNull(rawCosts[item.name]);
        if (v != null && v >= 0) _itemCosts[item] = v;
      }
    }
    _hasLoadedRemote = _serverBalance != null;
    if (_dailySolved != null && _serverDay != null) {
      onDailySolvedSynced?.call(_dailySolved, dayOrdinal: _serverDay);
    }
  }

  void _persistCache(String? userId) {
    if (userId == null || userId.isEmpty) return;
    unawaited(
      _store.write(_cacheKey(userId), {
        'outfits': _owned.map((o) => o.code).toList(),
        if (_serverBalance != null) 'balance': _serverBalance,
        if (_serverDay != null) 'day': _serverDay,
        if (_serverStreak != null) 'streak': _serverStreak,
        if (_serverLongestStreak != null) 'longestStreak': _serverLongestStreak,
        if (_longestStreakDay != null) 'longestStreakDay': _longestStreakDay,
        'practicedToday': _practicedToday,
        if (_dailySolved != null) 'dailySolved': _dailySolved,
        if (_goalForDay != null) 'goalForDay': _goalForDay,
        if (_freezeArmedDay != null) 'freezeArmedDay': _freezeArmedDay,
        if (_repairableDay != null) 'repairableDay': _repairableDay,
        'repairedStreak': _repairedStreak,
        'freezeCount': _freezeCount,
        'hintCount': _hintCount,
        if (_xpBoostUntil != null)
          'xpBoostUntil': _xpBoostUntil!.toIso8601String(),
        if (_claimedGoal != null) 'claimedGoal': _claimedGoal,
        'dailyClaimed': _dailyClaimed,
        'goalClaimed': _goalClaimed,
        'dailyChestAmount': _dailyChestAmount,
        'goalChestAmount': _goalChestAmount,
        'topicClaims': _topicClaims.toList(),
        'practiceDays': _practiceDays.toList(),
        'frozenDays': _frozenDays.toList(),
        'repairs': _repairs.toList(),
        'adsRemainingToday': _adsRemainingToday,
        'repairCost': _repairCost,
        'energyRefillCost': _energyRefillCost,
        'itemCosts': {
          for (final entry in _itemCosts.entries) entry.key.name: entry.value,
        },
      }).catchError((Object e) => logIgnoredError('api_reward_repository.persist_item_costs', e)),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _auth.changes.removeListener(_onAuthChanged);
    super.dispose();
  }

  @override
  int get repairCost => _repairCost;

  @override
  int get energyRefillCost => _energyRefillCost;

  @override
  int itemCost(ShopItem item) => _itemCosts[item] ?? 20;

  @override
  int amount(TopicChest? chest) =>
      chest == null ? _dailyChestAmount : defaultTopicDiamonds;

  int get goalChestAmount => _goalChestAmount;

  int get _today {
    final baku = _now().toUtc().add(const Duration(hours: 4));
    return DateTime.utc(baku.year, baku.month, baku.day)
            .millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
  }

  @override
  RewardState get state {
    final user = _auth.currentUser;
    if (user == null) return const RewardState(day: 0, streak: 0);
    final today = _serverDay ?? _today;
    final streak = _serverStreak ?? (user.streakDays < 0 ? 0 : user.streakDays);
    final longest = _serverLongestStreak ??
        (user.longestStreak > streak ? user.longestStreak : streak);
    return RewardState(
      day: today,
      streak: streak,
      balance: _serverBalance ?? 0,
      dailyClaimed: _dailyClaimed,
      goalClaimed: _goalClaimed,
      topicClaims: _topicClaims,
      repairedStreak: _repairedStreak,
      longestStreak: longest,
      practiceDays: _practiceDays,
      repairs: _repairs,
      claimedGoal: _claimedGoal ??
          (_goalForDay != null && _goalForDay! > 0 ? _goalForDay : null),
      xpBoostUntil: _xpBoostUntil,
      freezeCount: _freezeCount,
      hintCount: _hintCount,
      frozenDays: _frozenDays,
    );
  }

  Future<T> _serial<T>(Future<T> Function(String userId) action) {
    final userId = _auth.currentUser?.id;
    final result = _pending.then((_) {
      if (userId == null || userId != _auth.currentUser?.id) {
        throw StateError('Account changed');
      }
      return action(userId);
    });
    _pending = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  @override
  Future<void> checkIn() async {
    if (!_auth.isAuthenticated) return;
    final expectedUserId = _auth.currentUser?.id;

    final checkInJson = await _client
        .post(ApiConstants.checkIn, auth: true)
        .catchError((Object _) => null);
    if (_disposed || _auth.currentUser?.id != expectedUserId) return;

    if (checkInJson != null) {
      final profile = jMap(checkInJson['profile']);
      if (profile != null) {
        final xp = jInt(profile['totalXp']);
        final rawStreak = jInt(profile['currentStreak']);
        final normalizedStreak = rawStreak < 0 ? 0 : rawStreak;
        _serverStreak = normalizedStreak;
        _auth.updateGamificationStats(
          xpPoints: xp,
          streakDays: normalizedStreak,
        );
      }
    }

    await Future.wait([
      refreshDiamonds(),
      fetchShopItems().catchError((Object e) => logIgnoredError('api_reward_repository.refresh_shop_items', e)),
    ]);
  }

  /// Fetches the authoritative reward snapshot from `GET /api/v1/rewards/state`.
  @override
  Future<void> refreshDiamonds() => _refreshDiamonds(strict: false);

  Future<void> refreshProfileRewards() => _refreshDiamonds(strict: true);

  Future<void> _refreshDiamonds({required bool strict}) async {
    if (!_auth.isAuthenticated) return;
    final expectedUserId = _auth.currentUser?.id;
    try {
      final json = await _client.get(ApiConstants.rewardsState, auth: true);
      if (strict && json?['balance'] is! num) {
        throw const FormatException('Incomplete rewards');
      }
      if (_disposed ||
          json == null ||
          _auth.currentUser?.id != expectedUserId) {
        return;
      }
      _applyRewardState(json);
    } catch (_) {
      // Fall back to lightweight wallet endpoint if state fetch temporarily fails.
      final walletJson = await _client
          .get(ApiConstants.wallet, auth: true)
          .catchError((Object _) => null);
      if (strict && walletJson?['balance'] is! num) rethrow;
      if (_disposed ||
          walletJson == null ||
          _auth.currentUser?.id != expectedUserId) {
        return;
      }
      _serverBalance = jInt(walletJson['balance']);
      _hasLoadedRemote = true;
      _persistCache(expectedUserId);
      notifyListeners();
    }
  }

  void _applyRewardState(Map<String, dynamic> json) {
    _hasLoadedRemote = true;
    _serverBalance = jInt(json['balance'], _serverBalance ?? 0);
    _serverDay = jIntOrNull(json['dayOrdinal']) ?? _today;
    final rawStreak = jInt(json['streak']);
    _serverStreak = rawStreak < 0 ? 0 : rawStreak;
    _serverLongestStreak = jInt(json['longestStreak'], _serverStreak!);
    _longestStreakDay = jIntOrNull(json['longestStreakDay']);
    _practicedToday = jBool(json['practicedToday']);
    _dailySolved = jIntOrNull(json['dailySolved']);
    _goalForDay = jIntOrNull(json['goalForDay']);
    _freezeArmedDay = jIntOrNull(json['freezeArmedDay']);
    _repairableDay = jIntOrNull(json['repairableDay']);
    _repairedStreak = jInt(json['repairedStreak']);
    _freezeCount = jInt(json['freezeCount']);
    _hintCount = jInt(json['hintCount']);
    _xpBoostUntil = jDate(json['xpBoostUntil']);
    final cg = jIntOrNull(json['claimedGoal']);
    _claimedGoal = cg != null && cg > 0 ? cg : null;
    _adsRemainingToday = jInt(json['adsRemainingToday']);

    final dailyChest = jMap(json['dailyChest']);
    if (dailyChest != null) {
      _dailyClaimed = jBool(dailyChest['claimed']);
      _dailyChestAmount = jInt(dailyChest['diamonds'], defaultDailyDiamonds);
    }
    final goalChest = jMap(json['goalChest']);
    if (goalChest != null) {
      _goalClaimed = jBool(goalChest['claimed']);
      _goalChestAmount = jInt(goalChest['diamonds'], defaultGoalDiamonds);
    }

    final rawTopics = json['topicChests'];
    if (rawTopics is List) {
      final claims = <String>{};
      for (final item in rawTopics) {
        final m = jMap(item);
        if (m == null) continue;
        final sId = jStr(m['subjectId']);
        final tId = jStr(m['topicId']);
        if (sId != null && tId != null) claims.add('$sId/$tId');
      }
      _topicClaims = Set.unmodifiable(claims);
    }

    _practiceDays = _intSet(json['practiceDays']);
    _frozenDays = _intSet(json['frozenDays']);
    _repairs = _intSet(json['repairs']);

    final user = _auth.currentUser;
    if (user != null) {
      _auth.updateGamificationStats(
        xpPoints: user.xpPoints,
        streakDays: _serverStreak!,
      );
      _persistCache(user.id);
    }
    onDailySolvedSynced?.call(_dailySolved, dayOrdinal: _serverDay);
    notifyListeners();
  }

  Set<int> _intSet(Object? raw) {
    if (raw is! List) return const {};
    return Set.unmodifiable({
      for (final v in raw)
        if (v is num) v.toInt(),
    });
  }

  final _outfitPrices = <Outfit, int>{};
  final _owned = <Outfit>{};
  @override
  int? priceFor(Outfit outfit) => _outfitPrices[outfit];
  @override
  bool owns(Outfit outfit) => _owned.contains(outfit);
  @override
  Future<bool> unlock(Outfit outfit, int price) => _serial((id) async {
        if (owns(outfit)) return true;
        if (priceFor(outfit) != price || state.balance < price) return false;
        final key = newIdempotencyKey();
        final json =
            await _client.post(ApiConstants.shopPurchase, auth: true, headers: {
          'Idempotency-Key': key
        }, body: {
          'itemCode': outfit.code,
          'expectedPriceDiamonds': price,
          'idempotencyKey': key
        });
        if (_disposed ||
            _auth.currentUser?.id != id ||
            json == null ||
            json['success'] == false ||
            jIntOrNull(json['balance']) == null) {
          return false;
        }
        _owned.add(outfit);
        _serverBalance = jInt(json['balance']);
        _persistCache(id);
        notifyListeners();
        return true;
      });

  Future<void> fetchShopItems() async {
    if (!_auth.isAuthenticated) return;
    final expectedUserId = _auth.currentUser?.id;
    final json = await _client.get(ApiConstants.shopItems, auth: true);
    if (_disposed || json == null || _auth.currentUser?.id != expectedUserId) {
      return;
    }
    if (json['balance'] != null) {
      _serverBalance = jInt(json['balance']);
    }
    final items = json['items'];
    if (items is List) {
      _outfitPrices.clear();
      for (final raw in items) {
        final m = jMap(raw);
        if (m == null) continue;
        final code = (jStr(m['code']) ??
                jStr(m['itemCode']) ??
                jStr(m['item']) ??
                jStr(m['id']) ??
                '')
            .toUpperCase();
        final cost = jIntOrNull(m['priceDiamonds']) ??
            jIntOrNull(m['price']) ??
            jIntOrNull(m['cost']) ??
            jIntOrNull(m['diamondCost']) ??
            jIntOrNull(m['diamonds']);
        if (cost == null || cost < 0) continue;
        for (final outfit in Outfit.values) {
          if (code != outfit.code) continue;
          if (m['owned'] == true) _owned.add(outfit);
          if (m['owned'] == false) _owned.remove(outfit);
          if (m['owned'] == false && m['available'] != false) {
            _outfitPrices[outfit] = cost;
          }
        }
        switch (code) {
          case 'STREAK_FREEZE':
            _itemCosts[ShopItem.streakFreeze] = cost;
          case 'XP_BOOST':
            _itemCosts[ShopItem.xpBoost] = cost;
          case 'HINT':
            _itemCosts[ShopItem.hint] = cost;
          case 'STREAK_REPAIR':
            _repairCost = cost;
          case 'ENERGY_REFILL':
            _energyRefillCost = cost;
        }
      }
    }
    _persistCache(expectedUserId);
    notifyListeners();
  }

  @override
  Future<int> claim(TopicChest? chest) => _serial((userId) async {
        final key = newIdempotencyKey();
        final Map<String, dynamic>? json;
        if (chest == null) {
          if (_dailyClaimed) return 0;
          json = await _client.post(
            ApiConstants.rewardsChestDailyClaim,
            auth: true,
            headers: {'Idempotency-Key': key},
          );
        } else {
          final topicKey = '${chest.subjectId}/${chest.topicId}';
          if (_topicClaims.contains(topicKey)) return 0;
          json = await _client.post(
            ApiConstants.rewardsChestTopicClaim,
            auth: true,
            headers: {'Idempotency-Key': key},
            body: {
              'subjectId': chest.subjectId,
              'topicId': chest.topicId,
            },
          );
        }
        if (_disposed || _auth.currentUser?.id != userId || json == null) {
          return 0;
        }
        final gained = jInt(json['diamonds']);
        _serverBalance = jInt(json['balance'], _serverBalance ?? 0);
        final boost = jDate(json['xpBoostUntil']);
        if (boost != null) _xpBoostUntil = boost;
        if (chest == null) {
          _dailyClaimed = true;
        } else {
          _topicClaims = Set.unmodifiable({
            ..._topicClaims,
            '${chest.subjectId}/${chest.topicId}',
          });
        }
        _persistCache(userId);
        notifyListeners();
        return gained;
      });

  @override
  Future<int> claimGoal({
    required int day,
    required int Function() dailySolved,
  }) =>
      _serial((userId) async {
        if (_goalClaimed) return 0;
        final key = newIdempotencyKey();
        final json = await _client.post(
          ApiConstants.rewardsChestGoalClaim,
          auth: true,
          headers: {'Idempotency-Key': key},
        );
        if (_disposed || _auth.currentUser?.id != userId || json == null) {
          return 0;
        }
        final gained = jInt(json['diamonds']);
        _serverBalance = jInt(json['balance'], _serverBalance ?? 0);
        final boost = jDate(json['xpBoostUntil']);
        if (boost != null) _xpBoostUntil = boost;
        _goalClaimed = true;
        _persistCache(userId);
        notifyListeners();
        return gained;
      });

  @override
  Future<bool> repair({required int day}) => _serial((userId) async {
        final targetDay = _repairableDay ?? day;
        if (targetDay <= 0) return false;
        final key = newIdempotencyKey();
        try {
          final json = await _client.post(
            ApiConstants.rewardsStreakRepair,
            auth: true,
            headers: {'Idempotency-Key': key},
            body: {'dayOrdinal': targetDay},
          );
          if (_disposed || _auth.currentUser?.id != userId || json == null) {
            return false;
          }
          _serverStreak = jInt(json['streak'], _serverStreak ?? 0);
          _serverLongestStreak =
              jInt(json['longestStreak'], _serverLongestStreak ?? 0);
          _serverBalance = jInt(json['balance'], _serverBalance ?? 0);
          _repairableDay = null;
          _repairedStreak = 0;
          _repairs = Set.unmodifiable({..._repairs, targetDay});
          final user = _auth.currentUser;
          if (user != null) {
            _auth.updateGamificationStats(
              xpPoints: user.xpPoints,
              streakDays: _serverStreak!,
            );
          }
          _persistCache(userId);
          notifyListeners();
          return true;
        } on ApiException catch (e) {
          if (e.status == 400 || e.status == 402 || e.status == 409) {
            return false;
          }
          rethrow;
        }
      });

  @override
  Future<bool> purchase(ShopItem item) => _serial((userId) async {
        final code = switch (item) {
          ShopItem.streakFreeze => 'STREAK_FREEZE',
          ShopItem.xpBoost => 'XP_BOOST',
          ShopItem.hint => 'HINT',
        };
        final expectedPrice = _itemCosts[item];
        final key = newIdempotencyKey();
        try {
          final json = await _client.post(
            ApiConstants.shopPurchase,
            auth: true,
            headers: {'Idempotency-Key': key},
            body: {
              'itemCode': code,
              if (expectedPrice != null) 'expectedPriceDiamonds': expectedPrice,
              'idempotencyKey': key,
            },
          );
          if (_disposed || _auth.currentUser?.id != userId || json == null) {
            return false;
          }
          _serverBalance = jInt(json['balance'], _serverBalance ?? 0);
          _freezeCount = jInt(json['freezeCount'], _freezeCount);
          _hintCount = jInt(json['hintCount'], _hintCount);
          final boost = jDate(json['xpBoostUntil']);
          if (boost != null) _xpBoostUntil = boost;
          _persistCache(userId);
          notifyListeners();
          return true;
        } on ApiException catch (e) {
          if (e.status == 402 || e.status == 409) {
            // Sync latest price and balance if changed on backend (e.g. admin update).
            unawaited(fetchShopItems().catchError((Object e) => logIgnoredError('api_reward_repository.sync_shop_items_after_error', e)));
            return false;
          }
          rethrow;
        }
      });

  @override
  Future<bool> consumeHint() async {
    // Server hints require an attemptId and questionId; see consumeHintForQuestion.
    return _hintCount > 0;
  }

  Future<HintConsumeResult?> consumeHintForQuestion({
    required String attemptId,
    required String questionId,
    String? idempotencyKey,
  }) =>
      _serial((userId) async {
        final key = idempotencyKey ?? newIdempotencyKey();
        final json = await _client.post(
          ApiConstants.shopHintsConsume,
          auth: true,
          body: {
            'attemptId': attemptId,
            'questionId': questionId,
            'idempotencyKey': key,
          },
        );
        if (_disposed || _auth.currentUser?.id != userId || json == null) {
          return null;
        }
        _hintCount = jInt(json['hintCount'], _hintCount);
        _persistCache(userId);
        notifyListeners();
        return HintConsumeResult(
          questionId: jStr(json['questionId']) ?? questionId,
          eliminatedLabels: jStrings(json['eliminatedLabels']),
          hintCount: _hintCount,
        );
      });

  @override
  Future<bool> spendForEnergyRefill({
    required bool Function() canRefill,
    required Future<void> Function() refill,
  }) =>
      _serial((userId) async {
        if (!canRefill()) return false;
        try {
          await refill();
          await refreshDiamonds();
          return true;
        } on ApiException catch (e) {
          if (e.status == 402 || e.status == 409) return false;
          rethrow;
        }
      });

  Future<int> claimAdDiamonds(String nonce) async {
    if (!_auth.isAuthenticated) return 0;
    final json = await _client.post(
      ApiConstants.rewardsAdsClaim,
      auth: true,
      body: {'nonce': nonce},
    );
    if (json == null || _disposed) return 0;
    final gained = jInt(json['diamonds']);
    _serverBalance = jInt(json['balance'], _serverBalance ?? 0);
    _adsRemainingToday = jInt(json['adsRemainingToday'], _adsRemainingToday);
    _persistCache(_auth.currentUser?.id);
    notifyListeners();
    return gained;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchWalletTransactions({
    int page = 0,
    int size = 30,
  }) async {
    final list = await _client.getList(
      ApiConstants.walletTransactions,
      auth: true,
      query: {'page': '$page', 'size': '$size'},
    );
    return [
      for (final item in list)
        if (jMap(item) != null) jMap(item)!
    ];
  }

  /// Ensures Baku clock helper import is available if extended later.
  static DateTime bakuNow() => BakuClock.now();
}
