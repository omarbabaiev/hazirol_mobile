import 'package:get/get.dart';

abstract class RelativeTime {
  static String _two(int v) => v.toString().padLeft(2, '0');

  static String date(DateTime value) {
    final d = value.toLocal();
    return '${_two(d.day)}.${_two(d.month)}.${d.year}';
  }

  static String dateTime(DateTime value) {
    final d = value.toLocal();
    return '${date(d)} ${_two(d.hour)}:${_two(d.minute)}';
  }

  /// "indicə", "5 dəq əvvəl", "dünən 14:05", else `dd.MM.yyyy HH:mm`.
  static String format(DateTime value, {DateTime? now}) {
    final local = value.toLocal();
    final current = now ?? DateTime.now();
    final diff = current.difference(local);
    if (diff.isNegative || diff.inMinutes < 1) return 'time_just_now'.tr;
    if (diff.inMinutes < 60) {
      return 'time_minutes_ago'.trParams({'count': '${diff.inMinutes}'});
    }
    final today = DateTime(current.year, current.month, current.day);
    final day = DateTime(local.year, local.month, local.day);
    final clock = '${_two(local.hour)}:${_two(local.minute)}';
    if (day == today) {
      return 'time_hours_ago'.trParams({'count': '${diff.inHours}'});
    }
    if (today.difference(day).inDays == 1) {
      return 'time_yesterday'.trParams({'time': clock});
    }
    return dateTime(local);
  }
}
