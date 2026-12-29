/// Only the server can confirm a referral payment and its amount.
({String message, bool rewarded}) referralResult(Map<String, dynamic>? data) {
  final amount = data?['rewardDiamonds'];
  final tests = data?['requiredTests'];
  switch (data?['status']) {
    case 'REWARDED':
      return (
        rewarded: true,
        message: amount is int && amount > 0
            ? 'Dəvət qəbul edildi. Cüzdanınıza $amount almaz əlavə olundu.'
            : 'Dəvət mükafatı təsdiqləndi. Balansı cüzdanda yoxlayın.',
      );
    case 'PENDING':
      return (
        rewarded: false,
        message: tests is int && tests > 0
            ? 'Dəvət gözləmədədir. Mükafat üçün $tests test tamamlamalısınız.'
            : 'Dəvət mükafatının təsdiqi gözlənilir.',
      );
    case 'EXPIRED':
      return (rewarded: false, message: 'Dəvətin müddəti bitib.');
    case 'REJECTED':
      return (rewarded: false, message: 'Dəvət qəbul edilmədi.');
    default:
      return (rewarded: false, message: 'Dəvətin statusu təsdiqlənmədi.');
  }
}
