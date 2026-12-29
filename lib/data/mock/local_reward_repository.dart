import 'package:hazirol_mobile/core/baku_clock.dart';
import 'dart:math' as math;
import 'mock_catalog_repository.dart';
import 'exam_ledger.dart';

import 'local_progress_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/catalog_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';

enum DemoCredit {
  handful(50, 'Bir ovuc almaz', '0.99'),
  pouch(120, 'Kiçik kisə', '1.99'),
  sack(350, 'Böyük kisə', '4.99'),
  chest(800, 'Almaz sandığı', '9.99'),
  royal(2000, 'Kral xəzinəsi', '19.99'),
  ad(5, 'Reklam izlə'),
  invite(50, 'Dostunu dəvət et');

  const DemoCredit(this.amount, this.title, [this.price]);
  final int amount;
  final String title;
  final String? price;
  static final packs =
      values.where((e) => e.price != null).toList(growable: false);
  static DemoCredit suggest(int missing) =>
      packs.firstWhere((p) => p.amount >= missing, orElse: () => royal);
}

class _LocalRewards extends RewardState {
  const _LocalRewards({
    required super.day,
    required super.streak,
    super.balance,
    super.dailyClaimed,
    super.goalClaimed,
    super.topicClaims,
    super.repairedStreak,
    super.longestStreak,
    super.practiceDays,
    super.repairs,
    super.claimedGoal,
    super.xpBoostUntil,
    super.freezeCount,
    super.hintCount,
    super.frozenDays,
    this.freezeArmedDay,
    this.ads = 0,
    this.invited = false,
    this.outfits = const {},
    this.exams,
    this.history = const [],
  });

  final int? freezeArmedDay;
  final Set<String> outfits;
  final Map? exams;
  final List<Map<String, dynamic>> history;
  final int ads;
  final bool invited;

  _LocalRewards forDay(int today, Set<int> studied, int goal) {
    final current = math.max(day, today);
    final yesterday = current - 1;
    final armedDay = freezeArmedDay;
    final frozen = {...frozenDays};
    var remaining = freezeCount;
    if (remaining > 0 && armedDay != null) {
      final covered = {...studied, ...repairs, ...frozen};
      var start = yesterday;
      while (start >= armedDay &&
          yesterday - start < remaining &&
          !covered.contains(start)) {
        start--;
      }
      // Only spend protection if the entire gap can be bridged.
      if (covered.contains(start)) {
        for (var d = start + 1; d <= yesterday; d++) {
          frozen.add(d);
          remaining--;
        }
      }
    }
    final days = {...studied, ...repairs, ...frozen}.toList()..sort();
    int run = 0, best = longestStreak, repair = 0;
    int? previous;
    for (final d in days) {
      if (d > current) break;
      if (d == current && previous == current - 2) repair = run + 2;
      run = previous == d - 1 ? run + 1 : 1;
      best = math.max(best, run);
      previous = d;
    }
    return _LocalRewards(
        day: current,
        ads: day == current ? ads : 0,
        invited: invited,
        outfits: outfits,
        exams: exams,
        history: history,
        frozenDays: Set.unmodifiable(frozen),
        freezeCount: remaining,
        freezeArmedDay: remaining == 0 ? null : armedDay,
        hintCount: hintCount,
        xpBoostUntil: xpBoostUntil,
        balance: balance,
        topicClaims: topicClaims,
        streak: previous != null && previous >= current - 1 ? run : 0,
        repairedStreak: repair,
        longestStreak: best,
        practiceDays: studied,
        repairs: repairs,
        dailyClaimed: day == current && dailyClaimed,
        goalClaimed: day == current && goalClaimed,
        claimedGoal: day == current ? claimedGoal ?? goal : goal);
  }

  DateTime _extendBoost(DateTime now) =>
      (isXpBoostActive(now) ? xpBoostUntil! : now)
          .add(const Duration(minutes: 15));

  _LocalRewards _update({
    required int delta,
    String? reason,
    DateTime? at,
    DemoCredit? credit,
    Outfit? outfit,
    ExamLedger? ledger,
    int? goal,
    bool daily = false,
    TopicChest? chest,
    DateTime? boostUntil,
    bool buyFreeze = false,
    int? hints,
    bool repair = false,
  }) =>
      _LocalRewards(
        day: day,
        streak: repair ? repairedStreak : streak,
        balance: balance + delta,
        history: delta == 0
            ? history
            : [
                {
                  'reason': reason!,
                  'delta': delta,
                  'balanceAfter': balance + delta,
                  'createdAt': at!.toUtc().toIso8601String()
                },
                ...history.take(199),
              ],
        ads: ads + (credit == DemoCredit.ad ? 1 : 0),
        outfits: outfit == null ? outfits : {...outfits, outfit.code},
        exams: ledger?.toJson() ?? exams,
        invited: invited || credit == DemoCredit.invite,
        dailyClaimed: dailyClaimed || daily,
        goalClaimed: goalClaimed || goal != null,
        claimedGoal: goal ?? claimedGoal,
        longestStreak:
            repair ? math.max(longestStreak, repairedStreak) : longestStreak,
        practiceDays: practiceDays,
        repairs: repair ? {...repairs, day - 1} : repairs,
        repairedStreak: repair ? 0 : repairedStreak,
        frozenDays: frozenDays,
        freezeCount: freezeCount + (buyFreeze ? 1 : 0),
        freezeArmedDay: buyFreeze && freezeCount == 0 ? day : freezeArmedDay,
        hintCount: hints ?? hintCount,
        xpBoostUntil: boostUntil ?? xpBoostUntil,
        topicClaims: chest == null
            ? topicClaims
            : Set.unmodifiable({
                ...topicClaims,
                '${chest.subjectId}/${chest.topicId}',
              }),
      );

  Map<String, dynamic> toJson() => {
        'day': day,
        'ads': ads,
        'outfits': outfits.toList(),
        if (exams != null) 'unitExamsV1': exams,
        'invited': invited,
        'xpBoostUntil': xpBoostUntil?.toUtc().toIso8601String(),
        'freezeCount': freezeCount,
        'freezeArmedDay': freezeArmedDay,
        'hintCount': hintCount,
        'frozenDays': frozenDays.toList(),
        'best': longestStreak,
        'repairs': repairs.toList(),
        'goal': claimedGoal,
        'streak': streak,
        'balance': balance,
        'history': history,
        'dailyClaimed': dailyClaimed,
        'goalClaimed': goalClaimed,
        'topics': topicClaims.toList(),
        'repairedStreak': repairedStreak,
      };

  static _LocalRewards fromJson(Map<dynamic, dynamic> json,
      {required int goal}) {
    final freezeCount = json['freezeCount'] as int? ?? 0;
    return _LocalRewards(
      day: json['day'] as int,
      outfits: Set<String>.from(json['outfits'] as List? ?? const []),
      exams: json['unitExamsV1'] as Map?,
      ads: json['ads'] as int? ?? 0,
      invited: json['invited'] == true,
      xpBoostUntil: DateTime.tryParse(json['xpBoostUntil']?.toString() ?? ''),
      freezeCount: freezeCount,
      freezeArmedDay: freezeCount > 0
          ? (json['freezeArmedDay'] ?? json['day']) as int
          : null,
      hintCount: json['hintCount'] as int? ?? 0,
      frozenDays: Set<int>.from(json['frozenDays'] ?? const []),
      longestStreak: (json['best'] ?? json['streak'] ?? 0) as int,
      claimedGoal:
          json['goal'] as int? ?? (json['goalClaimed'] == true ? goal : null),
      repairs: Set<int>.from(json['repairs'] ?? const []),
      streak: json['streak'] as int,
      balance: json['balance'] as int,
      history: [
        for (final row
            in (json['history'] as List? ?? const []).whereType<Map>())
          Map<String, dynamic>.from(row)
      ],
      dailyClaimed: json['dailyClaimed'] as bool,
      goalClaimed: json['goalClaimed'] == true,
      topicClaims: Set.unmodifiable((json['topics'] as List).cast<String>()),
      repairedStreak: json['repairedStreak'] as int,
    );
  }
}

/// Local, per-account ledger. Credits and their claim markers share one write.
class LocalRewardRepository extends ChangeNotifier
    implements
        OutfitShop,
        WalletHistoryRepository,
        GoalRewardRepository,
        ShopRewardRepository,
        EnergyRewardRepository {
  LocalRewardRepository({
    required KeyValueStore store,
    required AuthRepository auth,
    required CatalogRepository catalog,
    DateTime Function()? now,
  })  : _store = store,
        _auth = auth,
        _catalog = catalog,
        _calendar = now ?? BakuClock.now,
        _now = now ?? DateTime.now;

  static const dailyDiamonds = 10;
  static const topicDiamonds = 25;
  @override
  int get repairCost => 20;
  @override
  int amount(TopicChest? chest) =>
      chest == null ? dailyDiamonds : topicDiamonds;

  final KeyValueStore _store;
  final AuthRepository _auth;
  final CatalogRepository _catalog;
  final DateTime Function() _calendar;
  final DateTime Function() _now;
  Future<void> _pending = Future.value();

  // Convert local calendar dates to ordinals without daylight-saving offsets.
  int get _today => _ordinal(_calendar());
  int _ordinal(DateTime dt) {
    return DateTime.utc(dt.year, dt.month, dt.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
  }

  String _key(UserProfile user) => 'v3_rewards_${user.accountKey}';

  int _refillRevision(UserProfile user) =>
      _store.read<Map>('v1_energy_${user.accountKey}')?['refillRevision']
          as int? ??
      0;

  // A debit is provisional until the energy record contains a newer receipt.
  // Resolve on the first read, even before the startup check-in persists it.
  _LocalRewards? _read(UserProfile user) {
    final data = _store.read<Map<dynamic, dynamic>>(_key(user));
    if (data == null) return null;
    final pending = data['pendingRefill'];
    if (pending is Map && pending['revision'] == _refillRevision(user)) {
      return _LocalRewards.fromJson({
        ...data,
        'balance': pending['before'],
        if (pending['recorded'] == true)
          'history': (data['history'] as List).skip(1).toList()
      }, goal: user.dailyGoalQuestions);
    }
    return _LocalRewards.fromJson(data, goal: user.dailyGoalQuestions);
  }

  _LocalRewards _current(UserProfile user, _LocalRewards? saved) {
    final today = _today;
    final progress =
        _catalog is MockCatalogRepository ? _catalog.progress : null;
    final days =
        progress is LocalProgressRepository ? progress.practiceDays : <int>{};
    return (saved ??
            _LocalRewards(
                day: today, streak: 0, longestStreak: user.longestStreak))
        .forDay(today, days, user.dailyGoalQuestions);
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

  Future<void> _save(UserProfile user, _LocalRewards next) async {
    await _store.write(_key(user), next.toJson());
    notifyListeners();
  }

  @override
  Future<List<Map<String, dynamic>>> fetchWalletTransactions(
          {int page = 0, int size = 30}) =>
      _serial((user) async =>
          (_read(user)?.history ?? const <Map<String, dynamic>>[])
              .skip(page * size)
              .take(size)
              .toList());

  @override
  Future<void> refreshDiamonds() async {
    // State is read from local storage on each access.
    await _pending;
    notifyListeners();
  }

  @override
  Future<void> checkIn() => _serial((user) async {
        // Reconcile closed-app timeouts before evaluating streak protection.
        final stored = _read(user);
        final book = ExamLedger.read(stored?.exams);
        final run = book.active;
        final now = examTime;
        if (run != null && run.expired(now)) {
          final done = run.update(
              finish: run.deadline, day: _examDay(run.deadline, now));
          await _store.write(_key(user),
              stored!._update(delta: 0, ledger: book.replace(done)).toJson());
        }
        await _syncExams(user);
        final saved = _read(user);
        final next = _current(user, saved);
        if (saved == null ||
            _store.read<Map>(_key(user))?['pendingRefill'] != null ||
            _store.read<Map>(_key(user))?['goal'] == null ||
            saved.freezeCount != next.freezeCount ||
            saved.freezeArmedDay != next.freezeArmedDay ||
            !setEquals(saved.frozenDays, next.frozenDays) ||
            saved.day != next.day ||
            saved.longestStreak != next.longestStreak) {
          await _save(user, next);
        } else {
          notifyListeners();
        }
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
        await _save(
            user,
            current._update(
                delta: amount(chest),
                at: _now(),
                reason: chest == null ? 'DAILY_CHEST' : 'TOPIC_CHEST',
                chest: chest,
                daily: chest == null));
        return amount(chest);
      });

  @override
  Future<int> claimGoal(
          {required int day, required int Function() dailySolved}) =>
      _serial((user) async {
        final current = _current(user, _read(user));
        if (current.goalClaimed) return 0;
        if (day != current.day ||
            dailySolved() <
                current.goalFor(user.dailyGoalQuestions).clamp(1, 200)) {
          throw StateError('Daily goal not reached');
        }
        await _save(
            user,
            current._update(
                delta: dailyDiamonds,
                at: _now(),
                reason: 'GOAL_CHEST',
                boostUntil: current._extendBoost(_now()),
                goal: current.goalFor(user.dailyGoalQuestions)));
        return dailyDiamonds;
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
            current._update(
                delta: -repairCost,
                at: _now(),
                reason: 'STREAK_REPAIR',
                repair: true));
        return true;
      });

  int remaining(DemoCredit credit) {
    final current = state;
    if (current is! _LocalRewards) return 0;
    return switch (credit) {
      DemoCredit.ad => 3 - current.ads,
      DemoCredit.invite => current.invited ? 0 : 1,
      _ => 1,
    };
  }

  Future<int> simulateCredit(DemoCredit credit) => _serial((user) async {
        if (remaining(credit) <= 0) return 0;
        final current = _current(user, _read(user));
        await _save(
            user,
            current._update(
                delta: credit.amount,
                at: _now(),
                reason: switch (credit) {
                  DemoCredit.ad => 'AD_REWARD',
                  DemoCredit.invite => 'REFERRAL',
                  _ => 'DEMO_PURCHASE',
                },
                credit: credit));
        return credit.amount;
      });

  @override
  int priceFor(Outfit outfit) => outfit.localPrice;
  @override
  bool owns(Outfit outfit) {
    final wallet = state;
    return wallet is _LocalRewards && wallet.outfits.contains(outfit.code);
  }

  @override
  Future<bool> unlock(Outfit outfit, int price) => _serial((user) async {
        final current = _current(user, _read(user));
        if (current.outfits.contains(outfit.code)) return true;
        if (price != priceFor(outfit) || current.balance < price) return false;
        await _save(
            user,
            current._update(
                delta: -price,
                at: _now(),
                reason: outfit.furniture ? 'SHOP_ROOM' : 'SHOP_OUTFIT',
                outfit: outfit));
        return true;
      });

  @override
  int itemCost(ShopItem item) => switch (item) {
        ShopItem.streakFreeze => 30,
        ShopItem.xpBoost => 25,
        ShopItem.hint => 10,
      };

  @override
  Future<bool> purchase(ShopItem item) => _serial((user) async {
        final current = _current(user, _read(user));
        final cost = itemCost(item);
        if (current.balance < cost) return false;
        final next = switch (item) {
          ShopItem.streakFreeze => current._update(
              delta: -cost, at: _now(), reason: 'SHOP_FREEZE', buyFreeze: true),
          ShopItem.xpBoost => current._update(
              delta: -cost,
              at: _now(),
              reason: 'SHOP_XP_BOOST',
              boostUntil: current._extendBoost(_now())),
          ShopItem.hint => current._update(
              delta: -cost,
              at: _now(),
              reason: 'SHOP_HINT',
              hints: current.hintCount + 1),
        };
        await _save(user, next);
        return true;
      });

  @override
  Future<bool> consumeHint() => _serial((user) async {
        final current = _current(user, _read(user));
        if (current.hintCount < 1) return false;
        await _save(
            user, current._update(delta: 0, hints: current.hintCount - 1));
        return true;
      });

  ExamLedger get exams {
    final wallet = state;
    return ExamLedger.read(wallet is _LocalRewards ? wallet.exams : null);
  }

  DateTime get examTime => _now().toUtc();

  int _examDay(DateTime end, DateTime now) =>
      _ordinal(_calendar().subtract(now.difference(end)));

  Future<ExamRun?> startExam(ExamPlan plan, {required int price}) =>
      _serial((user) async {
        final subject = plan.subjectId;
        final topics = await _catalog.getTopics(subject);
        if (_auth.currentUser?.accountKey != user.accountKey ||
            topics.isEmpty ||
            !topics.every((topic) => topic.isCompleted)) {
          return null;
        }
        final current = _current(user, _read(user));
        final book = ExamLedger.read(current.exams);
        if (book.active != null) {
          return book.active!.plan.key == plan.key ? book.active : null;
        }
        final cost = book.price(subject);
        if (book.offer(subject)?.key != plan.key ||
            price != cost ||
            current.balance < cost) {
          return null;
        }
        final run =
            ExamRun(plan, book.history.length + 1, examTime, charged: cost);
        await _save(
            user,
            current._update(
                delta: -cost,
                at: _now(),
                reason: 'EXAM_PURCHASE',
                ledger: book.replace(run)));
        return run;
      });

  Future<ExamRun> saveExam(int id,
          {int? position,
          int? question,
          String? answer,
          int? toggleFlag,
          bool finish = false}) =>
      _serial((user) async {
        final current = _current(user, _read(user));
        final book = ExamLedger.read(current.exams);
        final run = book.active;
        if (run == null || run.id != id) {
          final done = book.history.firstWhere((r) => r.id == id);
          await _syncExams(user);
          return done;
        }
        final now = examTime;
        final expired = run.expired(now);
        final answers = {...run.answers};
        final flags = {...run.flags};
        final items = run.plan.items;
        if (position != null) RangeError.checkValidIndex(position, items);
        if (!expired && question != null) {
          final item = items[question];
          final value = answer?.trim() ?? '';
          if (value.isEmpty) {
            answers.remove(question);
          } else {
            if (!item.open &&
                !item.question.options.any((o) => o.id == value)) {
              throw ArgumentError.value(value);
            }
            answers[question] = value;
          }
        }
        if (toggleFlag != null && !expired) {
          RangeError.checkValidIndex(toggleFlag, items);
          if (!flags.add(toggleFlag)) flags.remove(toggleFlag);
        }
        final end = expired ? run.deadline : (finish ? now : null);
        // A restored attempt belongs to the calendar day it actually ended.
        final next = run.update(
            position: position,
            answers: answers,
            flags: flags,
            finish: end,
            day: end == null ? null : _examDay(end, now));
        final wallet = current._update(delta: 0, ledger: book.replace(next));
        if (next.end == null) {
          await _store.write(_key(user), wallet.toJson());
        } else {
          await _save(user, wallet);
          await _syncExams(user);
        }
        return next;
      });

  Future<void> _syncExams(UserProfile user) async {
    if (_auth.currentUser?.accountKey != user.accountKey) return;
    final catalog = _catalog;
    if (catalog is! MockCatalogRepository ||
        catalog.progress is! LocalProgressRepository) {
      return;
    }
    final progress = catalog.progress as LocalProgressRepository;
    for (final result in exams.history.reversed) {
      if (user.accountKey != _auth.currentUser?.accountKey) return;
      if (result.answers.isNotEmpty && !progress.hasExam(result.id)) {
        await progress.recordExam(
            result.id, result.day!, result.correct, result.answers.length);
      }
    }
  }

  @override
  int get energyRefillCost => 60;

  @override
  Future<bool> spendForEnergyRefill(
          {required bool Function() canRefill,
          required Future<void> Function() refill}) =>
      _serial((user) async {
        final current = _current(user, _read(user));
        if (current.balance < energyRefillCost || !canRefill()) return false;
        final revision = _refillRevision(user);
        final charged = current._update(
            delta: -energyRefillCost, at: _now(), reason: 'ENERGY_REFILL');
        await _store.write(_key(user), {
          ...charged.toJson(),
          'pendingRefill': {
            'recorded': true,
            'revision': revision,
            'before': current.balance
          },
        });
        try {
          if (user.accountKey != _auth.currentUser?.accountKey ||
              !canRefill()) {
            await _save(user, current);
            return false;
          }
          await refill();
        } catch (_) {
          if (_refillRevision(user) == revision) {
            await _save(user, current);
            rethrow;
          }
          // The energy write committed before reporting an error.
        }
        try {
          await _save(user, charged);
        } catch (_) {
          // A durable receipt already commits the purchase. The next check-in
          // can remove the provisional marker without charging again.
          if (_refillRevision(user) == revision) rethrow;
          notifyListeners();
        }
        return true;
      });
}
