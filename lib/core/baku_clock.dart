/// UTC-backed calendar fields for Azerbaijan. Keep real timestamps for durations.
abstract final class BakuClock {
  static DateTime calendar(DateTime instant) =>
      instant.toUtc().add(const Duration(hours: 4));

  static DateTime now() => calendar(DateTime.now());

  static DateTime monday(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day - date.weekday + 1);
}
