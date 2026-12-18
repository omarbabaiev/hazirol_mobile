import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/catalog_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';

extension _LocalRewards on RewardState {
  RewardState checkIn(int today) {
    final gap = today - day;
    if (gap <= 0) return this;
    return RewardState(
      day: today,
      balance: balance,
      topicClaims: topicClaims,
      streak: gap == 1 ? streak + 1 : 1,
      repairedStreak: gap == 2 ? streak + 2 : 0,
    );
  }

  RewardState _credit(TopicChest? chest, int amount, {bool goal = false}) =>
      RewardState(
        day: day,
        streak: streak,
        balance: balance + amount,
        dailyClaimed: dailyClaimed || (chest == null && !goal),
        goalClaimed: goalClaimed || goal,
        repairedStreak: repairedStreak,
        topicClaims: chest == null
            ? topicClaims
            : Set.unmodifiable({
                ...topicClaims,
                '${chest.subjectId}/${chest.topicId}',
              }),
      );

  Map<String, dynamic> toJson() => {
        'day': day,
        'streak': streak,
        'balance': balance,
        'dailyClaimed': dailyClaimed,
        'goalClaimed': goalClaimed,
        'topics': topicClaims.toList(),
        'repairedStreak': repairedStreak,
      };

  static RewardState fromJson(Map<dynamic, dynamic> json) => RewardState(
        day: json['day'] as int,
        streak: json['streak'] as int,
        balance: json['balance'] as int,
        dailyClaimed: json['dailyClaimed'] as bool,
        goalClaimed: json['goalClaimed'] == true,
        topicClaims: Set.unmodifiable((json['topics'] as List).cast<String>()),
        repairedStreak: json['repairedStreak'] as int,
      );
}

/// Local, per-account ledger. Credits and their claim markers share one write.
class LocalRewardRepository extends ChangeNotifier
    implements GoalRewardRepository {
  LocalRewardRepository({
    required KeyValueStore store,
    required AuthRepository auth,
    required CatalogRepository catalog,
    DateTime Function()? now,
  })  : _store = store,
        _auth = auth,
        _catalog = catalog,
        _now = now ?? DateTime.now;

  static const dailyCoins = 10;
  static const topicCoins = 25;
  @override
  int get repairCost => 20;
  @override
  int amount(TopicChest? chest) => chest == null ? dailyCoins : topicCoins;

  final KeyValueStore _store;
  final AuthRepository _auth;
  final CatalogRepository _catalog;
  final DateTime Function() _now;
  Future<void> _pending = Future.value();

  // Convert local calendar dates to ordinals without daylight-saving offsets.
  int get _today {
    final dt = _now();
    return DateTime.utc(dt.year, dt.month, dt.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
  }

  String _key(UserProfile user) => 'v3_rewards_${user.accountKey}';

  RewardState? _read(UserProfile user) {
    final data = _store.read<Map<dynamic, dynamic>>(_key(user));
    return data == null ? null : _LocalRewards.fromJson(data);
  }

  RewardState _current(UserProfile user, RewardState? saved) {
    final today = _today;
    return saved?.checkIn(today) ??
        RewardState(
          day: today,
          streak: user.streakDays > 0 ? user.streakDays : 1,
        );
  }

  @override
  RewardState get state {
    final user = _auth.currentUser;
    if (user == null) return const RewardState(day: 0, streak: 0);
    return _current(user, _read(user));
  }

  // Serialize rapid gestures, lifecycle check-ins and simultaneous dialogs.
  Future<T> _serial<T>(Future<T> Function(UserProfile) action) {
    final user = _auth.currentUser;
    final result = _pending.then((_) {
      if (user == null || user.accountKey != _auth.currentUser?.accountKey) {
        throw StateError('Account changed');
      }
      return action(user);
    });
    _pending = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<void> _save(UserProfile user, RewardState next) async {
    await _store.write(_key(user), next.toJson());
    notifyListeners();
  }

  @override
  Future<void> refreshCoins() async {
    // State is read from local storage on each access.
    await _pending;
    notifyListeners();
  }

  @override
  Future<void> checkIn() => _serial((user) async {
        final saved = _read(user);
        final next = _current(user, saved);
        if (saved != next) await _save(user, next);
      });

  @override
  Future<int> claim(TopicChest? chest) => _serial((user) async {
        if (chest != null) {
          final topics = await _catalog.getTopics(chest.subjectId);
          final index = topics.indexWhere((t) => t.id == chest.topicId);
          if (_auth.currentUser?.accountKey != user.accountKey ||
              index < 1 ||
              index.isEven ||
              index + 1 >= topics.length ||
              !topics[index].isCompleted) {
            throw StateError('Topic chest locked');
          }
        }
        final current = _current(user, _read(user));
        if (current.claimed(chest)) return 0;
        await _save(user, current._credit(chest, amount(chest)));
        return amount(chest);
      });

  @override
  Future<int> claimGoal(
          {required int day, required int Function() dailySolved}) =>
      _serial((user) async {
        final current = _current(user, _read(user));
        if (current.goalClaimed) return 0;
        if (day != current.day ||
            dailySolved() < user.dailyGoalQuestions.clamp(1, 200)) {
          throw StateError('Daily goal not reached');
        }
        await _save(user, current._credit(null, dailyCoins, goal: true));
        return dailyCoins;
      });

  @override
  Future<bool> repair({required int day}) => _serial((user) async {
        final current = _current(user, _read(user));
        if (current.day != day ||
            !current.canRepair ||
            current.balance < repairCost) {
          return false;
        }
        await _save(
            user,
            RewardState(
              day: day,
              streak: current.repairedStreak,
              balance: current.balance - repairCost,
              dailyClaimed: current.dailyClaimed,
              goalClaimed: current.goalClaimed,
              topicClaims: current.topicClaims,
            ));
        return true;
      });
}
