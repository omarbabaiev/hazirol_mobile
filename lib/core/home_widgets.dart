import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:hazirol_mobile/data/api/api_extras_repository.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/progress_repository.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';

/// Bit zero is the displayed day. Project the next week without writing to
/// the wallet, so a widget can cross midnight while the app is suspended.
Map<String, int> widgetCalendar(RewardState wallet) {
  int mask(Set<int> days) {
    var bits = 0;
    for (var i = 0; i < 7; i++) {
      if (days.contains(wallet.day - i)) bits |= 1 << i;
    }
    return bits;
  }

  final week = mask(wallet.practiceDays) | mask(wallet.repairs);
  final frozen = mask(wallet.frozenDays);
  final todayCovered = (week | frozen).isOdd;
  final result = <String, int>{
    'day': wallet.day,
    'week': week,
    'streak': wallet.streak,
    'frozen': frozen,
  };
  for (var age = 1; age <= 7; age++) {
    final missed = age - (todayCovered ? 1 : 0);
    // Protection bridges a gap only if it covers every missed day.
    final bridged = wallet.streak > 0 && missed <= wallet.freezeCount;
    result['streak$age'] = bridged ? wallet.streak + missed : 0;
    final protection = bridged ? ((1 << missed) - 1) << 1 : 0;
    result['frozen$age'] = ((frozen << age) | protection) & 127;
  }
  return result;
}

/// Lives alongside the app-wide repositories. Never send account identifiers.
void bindHomeWidgets(
  AuthRepository auth,
  ProgressRepository progress,
  RewardRepository rewards, {
  ApiExtrasRepository? extras,
}) {
  const channel = MethodChannel('com.hazirol.mobile/widgets');
  Map<String, int>? previous;
  Future<void> sync() async {
    final user = auth.currentUser;
    final wallet = rewards.state;
    var data = <String, int>{
      if (user != null) ...{
        ...widgetCalendar(wallet),
        'solved': progress.getDailySolvedCount(),
        'goal': wallet.goalFor(user.dailyGoalQuestions).clamp(1, 200),
        'nextGoal': user.dailyGoalQuestions.clamp(1, 200),
      },
    };
    if (user != null && extras != null) {
      try {
        final snap = await extras.fetchWidgetSnapshot();
        if (snap != null && auth.currentUser?.id == user.id) {
          final todayCovered = ((snap.weekMask | snap.frozenMask) & 1) == 1;
          data = {
            'day': snap.dayOrdinal,
            'week': snap.weekMask,
            'streak': snap.streak,
            'frozen': snap.frozenMask,
            'solved': snap.solvedToday,
            'goal': snap.goalToday.clamp(1, 200),
            'nextGoal': snap.nextGoal.clamp(1, 200),
          };
          for (var age = 1; age <= 7; age++) {
            final missed = age - (todayCovered ? 1 : 0);
            final bridged = snap.streak > 0 && missed <= snap.freezeCount;
            data['streak$age'] = bridged ? snap.streak + missed : 0;
            final protection = bridged ? ((1 << missed) - 1) << 1 : 0;
            data['frozen$age'] = ((snap.frozenMask << age) | protection) & 127;
          }
        }
      } catch (_) {}
    }
    if (mapEquals(previous, data)) return;
    previous = data;
    try {
      await channel.invokeMethod<void>('refresh', data);
    } on Exception catch (error) {
      if (identical(previous, data)) previous = null;
      debugPrint('Widget refresh failed: $error');
    }
  }

  Listenable.merge([auth.changes, progress.changes, rewards]).addListener(sync);
  AppLifecycleListener(onResume: sync);
  sync();
}
