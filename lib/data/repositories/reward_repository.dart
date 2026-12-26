import 'package:flutter/foundation.dart';

typedef TopicChest = ({String subjectId, String topicId});

@immutable
class RewardState {
  const RewardState({
    required this.day,
    required this.streak,
    this.balance = 0,
    this.dailyClaimed = false,
    this.goalClaimed = false,
    this.topicClaims = const {},
    this.repairedStreak = 0,
    this.longestStreak = 0,
    this.practiceDays = const {},
    this.repairs = const {},
    this.claimedGoal,
    this.xpBoostUntil,
    this.freezeCount = 0,
    this.hintCount = 0,
    this.frozenDays = const {},
  });

  final int day;
  final int streak;
  final int balance;
  final bool dailyClaimed;
  final bool goalClaimed;
  final Set<String> topicClaims;
  final int repairedStreak;
  final int longestStreak;
  final Set<int> practiceDays;
  final Set<int> repairs;
  final int? claimedGoal;
  final DateTime? xpBoostUntil;
  final int freezeCount;
  final int hintCount;
  final Set<int> frozenDays;

  bool isXpBoostActive(DateTime now) => xpBoostUntil?.isAfter(now) ?? false;

  Duration xpBoostRemaining(DateTime now) =>
      isXpBoostActive(now) ? xpBoostUntil!.difference(now) : Duration.zero;

  int goalFor(int configured) => claimedGoal ?? configured;

  bool get canRepair => repairedStreak > 0;

  bool claimed(TopicChest? chest) => chest == null
      ? dailyClaimed
      : topicClaims.contains('${chest.subjectId}/${chest.topicId}');
}

/// Implementations publish the confirmed wallet after each successful mutation.
/// A null chest identifies today's reward. Claiming it again returns zero.
abstract interface class RewardRepository implements Listenable {
  RewardState get state;
  int get repairCost;
  int amount(TopicChest? chest);
  Future<void> refreshDiamonds();
  Future<void> checkIn();
  Future<int> claim(TopicChest? chest);
  Future<bool> repair({required int day});
}

/// Wallets that support a separate reward for the daily question target.
abstract interface class GoalRewardRepository implements RewardRepository {
  Future<int> claimGoal(
      {required int day, required int Function() dailySolved});
}

enum ShopItem { streakFreeze, xpBoost, hint }

abstract interface class ShopRewardRepository implements RewardRepository {
  int itemCost(ShopItem item);
  Future<bool> purchase(ShopItem item);
  Future<bool> consumeHint();
}

/// Wallets that support spending diamonds to refill energy.
abstract interface class EnergyRewardRepository implements RewardRepository {
  int get energyRefillCost;
  Future<bool> spendForEnergyRefill(
      {required bool Function() canRefill,
      required Future<void> Function() refill});
}
