import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/data/api/api_extras_repository.dart';
import 'package:hazirol_mobile/features/profile/profile_invite.dart';
import 'package:hazirol_mobile/features/profile/referral_result.dart';

void main() {
  test('Only explicit reward confirmation reports a credit', () {
    for (final status in ['PENDING', 'EXPIRED', 'REJECTED', 'UNKNOWN', null]) {
      final result = referralResult({'status': status, 'rewardDiamonds': 50});
      expect(result.rewarded, isFalse);
      expect(result.message, isNot(contains('50')));
    }
    expect(referralResult(null).rewarded, isFalse);
    expect(referralResult({}).rewarded, isFalse);
    expect(referralResult({'status': 'EXPIRED'}).message,
        contains('müddəti bitib'));
    expect(referralResult({'status': 'REJECTED'}).message,
        contains('qəbul edilmədi'));
    for (final amount in [null, 0, -2, 2.5, '20']) {
      expect(
          referralResult({'status': 'REWARDED', 'rewardDiamonds': amount})
              .message,
          isNot(contains('almaz')));
    }
    final confirmed =
        referralResult({'status': 'REWARDED', 'rewardDiamonds': 23});
    expect(confirmed.rewarded, isTrue);
    expect(confirmed.message, contains('23 almaz'));
  });
  test('Exhausted and incomplete offers do not advertise a bonus', () {
    final exhausted = referralDetails(ReferralInfo.fromJson({
      'code': 'X',
      'rewardsRemaining': 0,
      'requiredTests': 2,
      'rewardDiamonds': 50,
    }));
    expect(exhausted, contains('limiti bitib'));
    expect(exhausted, isNot(contains('50')));
    expect(
        referralDetails(
            ReferralInfo.fromJson({'code': 'Y', 'rewardDiamonds': 50})),
        'Kod: Y');
  });
}
