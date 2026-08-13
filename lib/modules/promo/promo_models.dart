enum PromoRewardType { discountPercent, trialDays, yearlyDiscount }

enum PromoStatus { active, expired }

class PromoCode {
  final String id;
  final String code;
  final PromoRewardType rewardType;
  final int rewardValue;
  final DateTime appliedAt;
  final PromoStatus status;

  const PromoCode({
    required this.id,
    required this.code,
    required this.rewardType,
    required this.rewardValue,
    required this.appliedAt,
    required this.status,
  });

  String get rewardLabel {
    switch (rewardType) {
      case PromoRewardType.discountPercent:
        return '−$rewardValue% endirim';
      case PromoRewardType.trialDays:
        return '$rewardValue gün pulsuz Tam Plan';
      case PromoRewardType.yearlyDiscount:
        return 'İllik plana −$rewardValue%';
    }
  }

  String get formattedDate {
    final d = appliedAt.day.toString().padLeft(2, '0');
    final m = appliedAt.month.toString().padLeft(2, '0');
    return '$d.$m.${appliedAt.year}';
  }
}

abstract class PromoCatalog {
  static const known = <String, ({PromoRewardType type, int value})>{
    'WELCOME20': (type: PromoRewardType.discountPercent, value: 20),
    'TRIAL7': (type: PromoRewardType.trialDays, value: 7),
    'SEZON15': (type: PromoRewardType.discountPercent, value: 15),
    'ILLIK25': (type: PromoRewardType.yearlyDiscount, value: 25),
    'SINAQ25': (type: PromoRewardType.discountPercent, value: 25),
  };
}

abstract class PromoMockData {
  static List<PromoCode> items = [
    PromoCode(
      id: '1',
      code: 'WELCOME20',
      rewardType: PromoRewardType.discountPercent,
      rewardValue: 20,
      appliedAt: DateTime(2024, 5, 20),
      status: PromoStatus.active,
    ),
    PromoCode(
      id: '2',
      code: 'TRIAL7',
      rewardType: PromoRewardType.trialDays,
      rewardValue: 7,
      appliedAt: DateTime(2024, 5, 18),
      status: PromoStatus.active,
    ),
    PromoCode(
      id: '3',
      code: 'SEZON15',
      rewardType: PromoRewardType.discountPercent,
      rewardValue: 15,
      appliedAt: DateTime(2024, 5, 10),
      status: PromoStatus.expired,
    ),
  ];
}
