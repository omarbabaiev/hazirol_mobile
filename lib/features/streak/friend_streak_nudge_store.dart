import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';

/// Persists friend-streak nudge timestamps per account and Baku day so the
/// "Xatırladıldı" state survives tab changes and app restarts.
class FriendStreakNudgeStore {
  const FriendStreakNudgeStore._();

  static String _key(String userId) => 'streak.nudged.$userId';

  static int todayOrdinal([DateTime? now]) {
    final baku = BakuClock.calendar(now ?? DateTime.now());
    return DateTime.utc(baku.year, baku.month, baku.day)
            .millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
  }

  static Set<String> readToday(
    KeyValueStore? store,
    String? userId, {
    int? dayOrdinal,
  }) {
    if (store == null || userId == null || userId.isEmpty) return {};
    final raw = store.read<Map>(_key(userId));
    final today = dayOrdinal ?? todayOrdinal();
    if (raw == null || raw['day'] != today) return {};
    final ids = raw['ids'];
    if (ids is! List) return {};
    return ids.whereType<String>().where((id) => id.isNotEmpty).toSet();
  }

  static Future<Set<String>> markNudged(
    KeyValueStore? store,
    String? userId,
    String streakId, {
    int? dayOrdinal,
  }) async {
    final today = dayOrdinal ?? todayOrdinal();
    final ids = readToday(store, userId, dayOrdinal: today)..add(streakId);
    if (store != null && userId != null && userId.isNotEmpty) {
      await store.write(_key(userId), {
        'day': today,
        'ids': ids.toList(growable: false),
      });
    }
    return ids;
  }
}
