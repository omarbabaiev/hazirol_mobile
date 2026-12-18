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
  });

  final int day;
  final int streak;
  final int balance;
  final bool dailyClaimed;
  final bool goalClaimed;
  final Set<String> topicClaims;
  final int repairedStreak;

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
  Future<void> refreshCoins();
  Future<void> checkIn();
  Future<int> claim(TopicChest? chest);
  Future<bool> repair({required int day});
}

/// Wallets that support a separate reward for the daily question target.
abstract interface class GoalRewardRepository implements RewardRepository {
  Future<int> claimGoal(
      {required int day, required int Function() dailySolved});
}
