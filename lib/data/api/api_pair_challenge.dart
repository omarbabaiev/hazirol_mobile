import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';

typedef PairCard = ({String id, int face});
typedef PairSelection = ({String firstId, String secondId});

class PairRound {
  final String attempt;
  final int level;
  final List<PairCard> cards;
  final int? earned;

  const PairRound(this.attempt, this.level, this.cards, this.earned);

  static List<PairCard> _cards(Object? raw) {
    if (raw is! List || raw.length != 10) throw const FormatException();
    final cards = <PairCard>[];
    final ids = <String>{};
    final counts = <int, int>{};
    for (final row in raw) {
      if (row is! Map) throw const FormatException();
      final id = row['id'];
      final face = row['face'];
      if (id is! String || id.isEmpty || !ids.add(id) || face is! int) {
        throw const FormatException();
      }
      counts[face] = (counts[face] ?? 0) + 1;
      cards.add((id: id, face: face));
    }
    if (counts.values.any((n) => n != 2)) throw const FormatException();
    return cards;
  }
}

class ApiPairChallenge {
  ApiPairChallenge(
      this.client, this.store, this.scope, this.levels, this.isCurrent);
  final ApiClient client;
  final KeyValueStore store;
  final String scope;
  final int levels;
  final bool Function() isCurrent;
  String get _key => 'pair_start:$scope';

  void _guard() {
    if (!isCurrent()) throw StateError('Account or course changed');
  }

  Future<PairRound> start(int cost) async {
    _guard();
    final key = store.read<String>(_key) ?? newIdempotencyKey();
    await store.write(_key, key);
    _guard();
    try {
      final data = await client.post(ApiConstants.pairAttempts,
          auth: true,
          headers: {'Idempotency-Key': key},
          body: {'expectedEnergyCost': cost});
      _guard();
      final id = data?['attemptId'];
      final level = data?['level'];
      if (id is! String ||
          id.isEmpty ||
          level is! int ||
          level < 1 ||
          level > levels) {
        throw const FormatException();
      }
      final round =
          PairRound(id, level, PairRound._cards(data?['cards']), null);
      await store.remove(_key);
      return round;
    } on ApiException catch (e) {
      if (isCurrent() && (e.status == 403 || e.status == 409)) {
        await store.remove(_key);
      }
      rethrow;
    }
  }

  Future<PairRound> complete(PairRound round, List<PairSelection> pairs) async {
    _guard();
    final remaining = {for (final card in round.cards) card.id: card.face};
    if (pairs.length != 5 || remaining.length != 10) {
      throw const FormatException();
    }
    for (final pair in pairs) {
      final first = remaining.remove(pair.firstId);
      if (first == null || first != remaining.remove(pair.secondId)) {
        throw const FormatException();
      }
    }
    final data = await client.post(
        ApiConstants.pairComplete(round.attempt, round.level),
        auth: true,
        body: {
          'pairs': [
            for (final pair in pairs)
              {'firstId': pair.firstId, 'secondId': pair.secondId}
          ]
        });
    _guard();
    final earned = data?['attemptXp'];
    final award = data?['awardedXp'];
    final next = data?['nextLevel'];
    if (earned is! int || award is! int || award < 0 || earned < award) {
      throw const FormatException();
    }
    if (round.level == levels &&
        (next == null || next == 0 || next == levels + 1)) {
      return PairRound(round.attempt, levels + 1, const [], earned);
    }
    if (next is! int || next != round.level + 1 || next > levels) {
      throw const FormatException();
    }
    return PairRound(
        round.attempt, next, PairRound._cards(data?['cards']), earned);
  }
}
