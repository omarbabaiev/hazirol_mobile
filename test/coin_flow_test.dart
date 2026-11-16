import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/data/models/billing_models.dart';
import 'package:hazirol_mobile/data/repositories/exam_repository.dart';

void main() {
  test('coin-funded mock attempt sends payWithCoins to the backend', () async {
    late http.Request request;
    final client = ApiClient(
      tokenProvider: () => 'token',
      httpClient: MockClient((incoming) async {
        request = incoming;
        return http.Response(
          jsonEncode({
            'attemptId': 'attempt-1',
            'quizId': 'quiz-1',
            'questions': [],
          }),
          200,
        );
      }),
    );

    await ExamRepository(client).startAttempt('quiz-1', payWithCoins: true);

    expect(request.method, 'POST');
    expect(jsonDecode(request.body), {
      'quizId': 'quiz-1',
      'payWithCoins': true,
    });
  });

  test('coin wallet keeps the backend cap and transaction direction', () {
    final wallet = CoinWallet.fromJson({
      'balance': 48,
      'walletCap': 60,
      'xpCoinsThisMonth': 8,
      'monthlyXpCoinCap': 10,
    });
    final spend = CoinTransaction.fromJson({
      'id': 'tx-1',
      'source': 'SPEND',
      'amount': -30,
      'balanceAfter': 18,
    });

    expect(wallet.fillRatio, closeTo(0.8, 0.0001));
    expect(wallet.monthlyXpRatio, closeTo(0.8, 0.0001));
    expect(spend.amount, -30);
    expect(spend.balanceAfter, 18);
  });
}
