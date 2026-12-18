import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/json_read.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/data/repositories/catalog_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';

/// Bridges backend `/gamification/check-in` and authoritative server wallet
/// `/billing/coins` with local chest claim tracking.
class ApiRewardRepository extends ChangeNotifier implements RewardRepository {
  ApiRewardRepository({
    required ApiClient client,
    required KeyValueStore store,
    required ApiAuthRepository auth,
    required CatalogRepository catalog,
    DateTime Function()? now,
  })  : _client = client,
        _store = store,
        _auth = auth,
        _catalog = catalog,
        _now = now ?? DateTime.now {
    _lastUserId = _auth.currentUser?.id;
    _auth.changes.addListener(_onAuthChanged);
  }

  static const dailyCoins = 10;
  static const topicCoins = 25;

  final ApiClient _client;
  final KeyValueStore _store;
  final ApiAuthRepository _auth;
  final CatalogRepository _catalog;
  final DateTime Function() _now;

  Future<void> _pending = Future.value();
  String? _lastUserId;
  int? _serverStreak;
  int? _serverCoins;

  void _onAuthChanged() {
    final nextUserId = _auth.currentUser?.id;
    if (nextUserId == _lastUserId) return;
    _lastUserId = nextUserId;
    _serverStreak = null;
    _serverCoins = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _auth.changes.removeListener(_onAuthChanged);
    super.dispose();
  }

  @override
  int get repairCost => 20;

  @override
  int amount(TopicChest? chest) => chest == null ? dailyCoins : topicCoins;

  int get _today {
    final baku = _now().toUtc().add(const Duration(hours: 4));
    return DateTime.utc(baku.year, baku.month, baku.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
  }

  String _key(UserProfile user) => 'api_rewards_${user.id}';

  _LocalChestLedger? _readLedger(UserProfile user) {
    final data = _store.read<Map<dynamic, dynamic>>(_key(user));
    return data == null ? null : _LocalChestLedger.fromJson(data);
  }

  @override
  RewardState get state {
    final user = _auth.currentUser;
    if (user == null) return const RewardState(day: 0, streak: 0);
    final today = _today;
    final ledger = _readLedger(user);
    final streak = _serverStreak ?? (user.streakDays < 0 ? 0 : user.streakDays);
    // Keep coin wallet strictly authoritative from backend `/billing/coins`.
    final balance = _serverCoins ?? 0;
    final dailyClaimed = ledger != null && ledger.day == today
        ? ledger.dailyClaimed
        : false;
    return RewardState(
      day: today,
      streak: streak,
      balance: balance,
      dailyClaimed: dailyClaimed,
      topicClaims: ledger?.topicClaims ?? const {},
    );
  }

  Future<T> _serial<T>(Future<T> Function(UserProfile) action) {
    final user = _auth.currentUser;
    final result = _pending.then((_) {
      if (user == null || user.id != _auth.currentUser?.id) {
        throw StateError('Account changed');
      }
      return action(user);
    });
    _pending = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  @override
  Future<void> checkIn() async {
    if (!_auth.isAuthenticated) return;
    final expectedUserId = _auth.currentUser?.id;

    // Run check-in before reading wallet balance so any XP-to-coin grant from
    // the check-in reflects immediately in `/billing/coins`.
    final checkInJson = await _client
        .post(ApiConstants.checkIn, auth: true)
        .catchError((Object _) => null);
    if (_auth.currentUser?.id != expectedUserId) return;

    final coinsJson = await _client
        .get(ApiConstants.billingCoins, auth: true)
        .catchError((Object _) => null);
    if (_auth.currentUser?.id != expectedUserId) return;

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

    if (coinsJson != null) {
      _serverCoins = jInt(coinsJson['balance']);
    }

    notifyListeners();
  }

  /// Refreshes authoritative server coin balance and gamification stats.
  @override
  Future<void> refreshCoins() async {
    if (!_auth.isAuthenticated) return;
    final expectedUserId = _auth.currentUser?.id;
    final coinsJson = await _client
        .get(ApiConstants.billingCoins, auth: true)
        .catchError((Object _) => null);
    if (_auth.currentUser?.id != expectedUserId) return;
    if (coinsJson != null) {
      _serverCoins = jInt(coinsJson['balance']);
      notifyListeners();
    }
  }

  @override
  Future<int> claim(TopicChest? chest) => _serial((user) async {
        if (chest != null) {
          final topics = await _catalog.getTopics(chest.subjectId);
          final index = topics.indexWhere((t) => t.id == chest.topicId);
          if (_auth.currentUser?.id != user.id ||
              index < 1 ||
              index.isEven ||
              index + 1 >= topics.length ||
              !topics[index].isCompleted) {
            throw StateError('Topic chest locked');
          }
        }

        final today = _today;
        final existing = _readLedger(user);
        final alreadyDaily =
            existing != null && existing.day == today && existing.dailyClaimed;
        final topicKey =
            chest == null ? null : '${chest.subjectId}/${chest.topicId}';
        final alreadyTopic =
            topicKey != null && (existing?.topicClaims.contains(topicKey) ?? false);

        if ((chest == null && alreadyDaily) || (chest != null && alreadyTopic)) {
          return 0;
        }

        final prevCoins = _serverCoins ?? 0;
        await checkIn();
        if (_auth.currentUser?.id != user.id) return 0;

        final serverDelta = ((_serverCoins ?? 0) - prevCoins).clamp(0, 100000);

        final next = _LocalChestLedger(
          day: today,
          localBonus: 0,
          dailyClaimed: chest == null ? true : alreadyDaily,
          topicClaims: topicKey == null
              ? (existing?.topicClaims ?? const {})
              : Set.unmodifiable({
                  ...(existing?.topicClaims ?? const <String>{}),
                  topicKey,
                }),
        );
        await _store.write(_key(user), next.toJson());
        notifyListeners();
        return serverDelta;
      });

  @override
  Future<bool> repair({required int day}) async => false;
}

class _LocalChestLedger {
  const _LocalChestLedger({
    required this.day,
    required this.localBonus,
    required this.dailyClaimed,
    required this.topicClaims,
  });

  final int day;
  final int localBonus;
  final bool dailyClaimed;
  final Set<String> topicClaims;

  Map<String, dynamic> toJson() => {
        'day': day,
        'localBonus': localBonus,
        'dailyClaimed': dailyClaimed,
        'topics': topicClaims.toList(),
      };

  factory _LocalChestLedger.fromJson(Map<dynamic, dynamic> json) {
    return _LocalChestLedger(
      day: (json['day'] as num?)?.toInt() ?? 0,
      localBonus: (json['localBonus'] as num?)?.toInt() ?? 0,
      dailyClaimed: json['dailyClaimed'] as bool? ?? false,
      topicClaims: Set.unmodifiable(
        ((json['topics'] as List?) ?? const []).cast<String>(),
      ),
    );
  }
}
