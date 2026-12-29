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

enum Outfit {
  glasses('IZI_GLASSES', 'Eynək', 15),
  cap('IZI_CAP', 'Kepka', 20),
  student('IZI_STUDENT', 'Tələbə', 30),
  graduate('IZI_GRADUATE', 'Məzun', 50),
  chef('IZI_CHEF', 'Aşpaz', 25, art: 'assets/icons/izi_chef.svg'),
  pirate('IZI_PIRATE', 'Pirat', 35, art: 'assets/icons/izi_pirate.svg'),
  wizard('IZI_WIZARD', 'Sehrbaz', 45, art: 'assets/icons/izi_wizard.svg'),
  king('IZI_KING', 'Kral', 60, art: 'assets/icons/izi_king.svg'),
  desk('ROOM_DESK', 'Yazı masası', 20),
  plant('ROOM_PLANT', 'Dibçək', 10),
  lamp('ROOM_LAMP', 'Lampa', 15),
  shelf('ROOM_SHELF', 'Kitab rəfi', 25);

  bool get furniture => code.startsWith('ROOM_');

  const Outfit(this.code, this.label, this.localPrice, {this.art});
  final String? art;
  final String code, label;
  final int localPrice;
}

abstract interface class OutfitShop {
  int? priceFor(Outfit outfit);
  bool owns(Outfit outfit);
  Future<bool> unlock(Outfit outfit, int price);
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

abstract interface class WalletHistoryRepository implements RewardRepository {
  Future<List<Map<String, dynamic>>> fetchWalletTransactions(
      {int page = 0, int size = 30});
}
