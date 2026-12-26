import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/data/models/daily_records.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/progress_repository.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/achievements/achievement_definitions.dart';

/// Persists event-driven achievement counters (daily goals reached,
/// mistakes fixed / retakes improved, chests opened, and cached topic count)
/// scoped cleanly per [UserProfile.accountKey].
class AchievementStore extends ChangeNotifier {
  AchievementStore(this._store);

  final KeyValueStore _store;

  static String _key(String accountKey) => 'achievements_v1_$accountKey';

  Map<String, dynamic> _readRaw(String accountKey) {
    final raw = _store.read<Map<dynamic, dynamic>>(_key(accountKey));
    if (raw == null) return <String, dynamic>{};
    return Map<String, dynamic>.from(raw);
  }

  Set<String> medals(String accountKey) {
    final ids = _readRaw(accountKey)['medals'];
    return ids is List ? ids.whereType<String>().toSet() : const {};
  }

  Future<void> awardMedals(String accountKey, Iterable<String> ids) =>
      _serialize(() async {
        if (accountKey.isEmpty) return;
        final saved = medals(accountKey).toSet();
        final count = saved.length;
        saved.addAll(ids);
        if (saved.length == count) return;
        final data = _readRaw(accountKey)..['medals'] = saved.toList();
        await _store.write(_key(accountKey), data);
        notifyListeners();
      });

  Set<int> goalDays(String accountKey) {
    final raw = _readRaw(accountKey)['goalDays'];
    if (raw is! List) return const {};
    return {
      for (final item in raw)
        if (item is num) item.toInt(),
    };
  }

  int mistakesFixed(String accountKey) =>
      (_readRaw(accountKey)['mistakesFixed'] as num?)?.toInt() ?? 0;

  Set<String> chestsOpened(String accountKey) {
    final raw = _readRaw(accountKey)['chests'];
    if (raw is! List) return const {};
    return {
      for (final item in raw)
        if (item is String && item.isNotEmpty) item,
    };
  }

  int cachedCompletedTopics(String accountKey) =>
      (_readRaw(accountKey)['completedTopics'] as num?)?.toInt() ?? 0;

  Future<void> _pending = Future.value();

  Future<void> _serialize(Future<void> Function() action) {
    final result = _pending.then((_) => action());
    _pending = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  /// Retry the same snapshot inside the queue. A write may have committed
  /// before reporting failure, so never increment the counter on retry.
  Future<void> recordLocalQuiz(String accountKey,
          {int? goalDay, required int fixes}) =>
      _serialize(() async {
        if (accountKey.isEmpty) return;
        final data = _readRaw(accountKey);
        final days = goalDays(accountKey).toSet();
        if (goalDay != null && goalDay > 0 && days.add(goalDay)) {
          data['goalDays'] = days.toList()..sort();
        } else if (fixes <= 0) {
          return;
        }
        if (fixes > 0) {
          data['mistakesFixed'] =
              ((data['mistakesFixed'] as num?)?.toInt() ?? 0) + fixes;
        }
        try {
          await _store.write(_key(accountKey), data);
        } catch (_) {
          await _store.write(_key(accountKey), data);
        }
        notifyListeners();
      });

  Future<void> recordDailyGoalReached(String accountKey, int dayOrdinal) =>
      _serialize(() async {
        if (accountKey.isEmpty || dayOrdinal <= 0) return;
        final data = _readRaw(accountKey);
        final days = goalDays(accountKey).toSet();
        if (!days.add(dayOrdinal)) return;
        data['goalDays'] = days.toList()..sort();
        await _store.write(_key(accountKey), data);
        notifyListeners();
      });

  Future<void> recordMistakeFixed(String accountKey, int count) =>
      _serialize(() async {
        if (accountKey.isEmpty || count <= 0) return;
        final data = _readRaw(accountKey);
        final current = (data['mistakesFixed'] as num?)?.toInt() ?? 0;
        data['mistakesFixed'] = current + count;
        await _store.write(_key(accountKey), data);
        notifyListeners();
      });

  Future<void> recordChestOpened(String accountKey, String chestKey) =>
      _serialize(() async {
        if (accountKey.isEmpty || chestKey.isEmpty) return;
        final data = _readRaw(accountKey);
        final chests = chestsOpened(accountKey).toSet();
        if (!chests.add(chestKey)) return;
        data['chests'] = chests.toList()..sort();
        await _store.write(_key(accountKey), data);
        notifyListeners();
      });

  Future<void> cacheCompletedTopics(String accountKey, int count) =>
      _serialize(() async {
        if (accountKey.isEmpty || count < 0) return;
        final data = _readRaw(accountKey);
        final prev = (data['completedTopics'] as num?)?.toInt() ?? -1;
        if (prev == count) return;
        data['completedTopics'] = count;
        await _store.write(_key(accountKey), data);
        notifyListeners();
      });

  Future<void> syncFromLiveState({
    required String accountKey,
    required RewardState? wallet,
    required int dailySolved,
    required int dailyGoal,
  }) =>
      _serialize(() async {
        if (accountKey.isEmpty) return;
        final data = _readRaw(accountKey);
        var changed = false;

        if (wallet != null) {
          final chests = chestsOpened(accountKey).toSet();
          for (final t in wallet.topicClaims) {
            if (chests.add('topic_$t')) changed = true;
          }
          if (wallet.dailyClaimed && chests.add('daily_${wallet.day}')) {
            changed = true;
          }
          if (wallet.goalClaimed && chests.add('goal_${wallet.day}')) {
            changed = true;
          }
          if (changed) {
            data['chests'] = chests.toList()..sort();
          }
          if ((dailyGoal > 0 && dailySolved >= dailyGoal) ||
              wallet.goalClaimed) {
            final days = goalDays(accountKey).toSet();
            if (wallet.day > 0 && days.add(wallet.day)) {
              data['goalDays'] = days.toList()..sort();
              changed = true;
            }
          }
        }

        if (changed) {
          await _store.write(_key(accountKey), data);
          notifyListeners();
        }
      });
}

@immutable
class AchievementProgress {
  const AchievementProgress({
    required this.spec,
    required this.value,
  });

  final AchievementSpec spec;
  final int value;

  int get tier {
    var earned = 0;
    for (final t in spec.tiers) {
      if (value >= t.target) earned = t.level;
    }
    return earned;
  }

  int get maxTier => spec.tiers.length;
  bool get isUnlocked => tier > 0;
  bool get isMaxed => tier >= maxTier;

  AchievementTierSpec? get currentTierSpec =>
      tier > 0 ? spec.tiers[tier - 1] : null;

  AchievementTierSpec get activeOrFinalTier =>
      isMaxed ? spec.tiers.last : spec.tiers[tier];

  AchievementTierSpec? get nextTierSpec => isMaxed ? null : spec.tiers[tier];

  int get currentTarget => activeOrFinalTier.target;

  String get displayTitle {
    if (spec.id == AchievementId.quizExplorer && tier >= 2) {
      return currentTierSpec!.title;
    }
    return spec.title;
  }

  String get tierLabel => switch (tier) {
        0 => 'Kilidli',
        1 => 'Səviyyə 1 · Bürünc',
        2 => 'Səviyyə 2 · Gümüş',
        _ => 'Səviyyə 3 · İzi Ustası',
      };

  double get progressToNext {
    if (isMaxed) return 1.0;
    final target = currentTarget;
    if (target <= 0) return 0.0;
    return (value / target).clamp(0.0, 1.0);
  }

  String get progressText {
    final target = currentTarget;
    final clamped = math.min(value, target);
    return '$clamped / $target ${spec.unit}';
  }

  String get compactProgressText {
    final target = currentTarget;
    final clamped = math.min(value, target);
    return '$clamped/$target';
  }
}

@immutable
class UnlockedAchievement {
  const UnlockedAchievement({
    required this.progress,
    required this.previousTier,
    required this.newTier,
  });

  final AchievementProgress progress;
  final int previousTier;
  final int newTier;

  bool get isFirstUnlock => previousTier == 0 && newTier > 0;
  AchievementTierSpec get unlockedTierSpec => progress.spec.tiers[newTier - 1];
}

@immutable
class AchievementReport {
  const AchievementReport({
    required this.items,
    required this.completedTests,
    required this.passedTests,
    required this.perfectTests,
    required this.totalStars,
    required this.completedTopics,
    required this.bestStreak,
    required this.xp,
  });

  final List<AchievementProgress> items;
  final int completedTests;
  final int passedTests;
  final int perfectTests;
  final int totalStars;
  final int completedTopics;
  final int bestStreak;
  final int xp;

  int get unlockedCount => items.where((i) => i.isUnlocked).length;
  int get earnedTiers => items.fold<int>(0, (sum, i) => sum + i.tier);
  int get totalTiers => items.fold<int>(0, (sum, i) => sum + i.maxTier);
  double get overallProgress =>
      totalTiers == 0 ? 0.0 : (earnedTiers / totalTiers).clamp(0.0, 1.0);

  AchievementProgress byId(AchievementId id) =>
      items.firstWhere((item) => item.spec.id == id);

  /// Picks the 4 most meaningful badges for the Profile summary strip:
  /// unlocked badges first (highest tier & progress), then closest-to-next-tier.
  List<AchievementProgress> previewSelection([int count = 4]) {
    final unlocked = items.where((i) => i.isUnlocked).toList()
      ..sort((a, b) {
        final tierCmp = b.tier.compareTo(a.tier);
        if (tierCmp != 0) return tierCmp;
        return b.progressToNext.compareTo(a.progressToNext);
      });
    final locked = items.where((i) => !i.isUnlocked).toList()
      ..sort((a, b) => b.progressToNext.compareTo(a.progressToNext));
    return [...unlocked, ...locked].take(count).toList();
  }
}

abstract final class AchievementEvaluator {
  static AchievementReport evaluate({
    UserProfile? user,
    ProgressRepository? progress,
    RewardState? wallet,
    AchievementStore? store,
    int? completedTopicsCount,
    int? fallbackTests,
    int? fallbackXp,
    int? fallbackStreak,
  }) {
    final records = progress?.allQuizProgress.toList() ?? const [];
    final completedTests = progress != null
        ? math.max(progress.getCompletedQuizzesCount(), records.length)
        : (fallbackTests ?? 0);
    final passedTests = records.isNotEmpty
        ? records.where((r) => r.earnedStars >= 1).length
        : (fallbackTests ?? 0);
    final perfectTests = records.where((r) => r.bestScorePercent == 100).length;
    final totalStars = records.fold<int>(0, (sum, r) => sum + r.earnedStars);

    final xp = user?.xpPoints ?? fallbackXp ?? 0;
    final bestStreak = [
      user?.longestStreak ?? 0,
      wallet?.longestStreak ?? 0,
      wallet?.streak ?? 0,
      fallbackStreak ?? 0,
    ].reduce(math.max);

    final accountKey = user?.accountKey ?? '';
    final completedTopics = completedTopicsCount ??
        (accountKey.isNotEmpty
            ? store?.cachedCompletedTopics(accountKey) ?? 0
            : 0);

    final dailySolved = progress?.getDailySolvedCount() ?? 0;
    final dailyGoal = wallet?.goalFor(user?.dailyGoalQuestions ?? 10) ??
        user?.dailyGoalQuestions ??
        10;
    final storedGoalDays = accountKey.isNotEmpty
        ? store?.goalDays(accountKey) ?? const <int>{}
        : const <int>{};
    final reachedToday = (dailyGoal > 0 && dailySolved >= dailyGoal) ||
        (wallet?.goalClaimed ?? false);
    final goalDays = {...storedGoalDays};
    if (reachedToday && wallet != null && wallet.day > 0) {
      goalDays.add(wallet.day);
    }
    var goalRun = 0;
    for (final start in goalDays) {
      if (goalDays.contains(start - 1)) continue;
      var end = start;
      while (goalDays.contains(end + 1)) {
        end++;
      }
      goalRun = math.max(goalRun, end - start + 1);
    }
    final daily = switch (progress) {
      DailyRecordSource source => source.dailyRecords,
      _ => DailyRecords(),
    };
    final goalDaysCount = goalDays.length;
    final mistakesFixedCount =
        accountKey.isNotEmpty ? store?.mistakesFixed(accountKey) ?? 0 : 0;

    final storedChests = accountKey.isNotEmpty
        ? store?.chestsOpened(accountKey) ?? const <String>{}
        : const <String>{};
    final effectiveChests = <String>{
      ...storedChests,
      if (wallet != null) ...{
        for (final t in wallet.topicClaims) 'topic_$t',
        if (wallet.dailyClaimed) 'daily_${wallet.day}',
        if (wallet.goalClaimed) 'goal_${wallet.day}',
      },
    };

    // Tier 1 of `quizExplorer` ("İlk test") unlocks on any completed quiz,
    // while Tiers 2–3 track distinct quizzes passed with >= 50%.
    final quizExplorerValue =
        passedTests > 0 ? passedTests : (completedTests > 0 ? 1 : 0);

    final values = <AchievementId, int>{
      AchievementId.quizExplorer: quizExplorerValue,
      AchievementId.perfectionist: perfectTests,
      AchievementId.starCollector: totalStars,
      AchievementId.topicConqueror: completedTopics,
      AchievementId.streakKeeper: bestStreak,
      AchievementId.leagueClimber: xp,
      AchievementId.dailyDisciplined: goalDaysCount,
      AchievementId.mistakeFixer: mistakesFixedCount,
      AchievementId.chestHunter: effectiveChests.length,
      AchievementId.answered: daily.best(DailyMetric.answered).value,
      AchievementId.correct: daily.best(DailyMetric.correct).value,
      AchievementId.goalRun: goalRun,
      AchievementId.topics: daily.best(DailyMetric.topics).value,
      AchievementId.variety: daily.best(DailyMetric.variety).value,
      AchievementId.triple: daily.best(DailyMetric.triple).value,
      AchievementId.flawless: daily.best(DailyMetric.flawless).value,
      AchievementId.mastery: records.where((r) => r.earnedStars == 3).length,
      AchievementId.comeback:
          records.where((r) => r.attemptsCount > 1 && r.earnedStars > 0).length,
      AchievementId.days: daily.activeDays,
      AchievementId.wisdom: daily.totalCorrect,
      AchievementId.weekCorrect: daily.weekly.best(WeeklyMetric.correct).value,
      AchievementId.weekStars: daily.weekly.best(WeeklyMetric.stars).value,
      AchievementId.weekPerfect: daily.weekly.best(WeeklyMetric.perfect).value,
      AchievementId.weekDays: daily.weekly.best(WeeklyMetric.days).value,
      AchievementId.weekTopics: daily.weekly.best(WeeklyMetric.topics).value,
      AchievementId.weekImproved:
          daily.weekly.best(WeeklyMetric.improved).value,
      AchievementId.recoveries: daily.weekly.recoveries,
      AchievementId.steadyWeeks: daily.weekly.steadyWeeks,
      AchievementId.strongDays: daily.weekly.strongDays,
      AchievementId.doubleChest: effectiveChests
          .where((key) =>
              key.startsWith('daily_') &&
              effectiveChests.contains('goal_${key.substring(6)}'))
          .length,
    };

    final items = [
      for (final spec in AchievementCatalog.all)
        AchievementProgress(spec: spec, value: values[spec.id] ?? 0),
    ];

    return AchievementReport(
      items: items,
      completedTests: completedTests,
      passedTests: math.max(passedTests, quizExplorerValue),
      perfectTests: perfectTests,
      totalStars: totalStars,
      completedTopics: completedTopics,
      bestStreak: bestStreak,
      xp: xp,
    );
  }

  static List<UnlockedAchievement> diffUnlocked(
    AchievementReport before,
    AchievementReport after,
  ) {
    final beforeById = {for (final item in before.items) item.spec.id: item};
    final unlocked = <UnlockedAchievement>[];
    for (final next in after.items) {
      final prev = beforeById[next.spec.id];
      final prevTier = prev?.tier ?? 0;
      if (next.tier > prevTier) {
        unlocked.add(
          UnlockedAchievement(
            progress: next,
            previousTier: prevTier,
            newTier: next.tier,
          ),
        );
      }
    }
    return unlocked;
  }
}
