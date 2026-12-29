import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:hazirol_mobile/core/app_logger.dart';
import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';

enum StreakIcon {
  classic('IziClassic'),
  wink('IziWink'),
  star('IziStar'),
  cool('IziCool'),
  sad('IziSad'),
  angry('IziAngry'),
  spooky('IziSpooky');

  const StreakIcon(this.nativeName);
  final String nativeName;

  static StreakIcon forDays(int days) => switch (days) {
        >= 30 => cool,
        >= 7 => star,
        >= 2 => wink,
        _ => classic,
      };

  static const after = {
    sad: Duration(days: 2),
    angry: Duration(days: 4),
    spooky: Duration(days: 7),
  };

  static StreakIcon? forAbsence(Duration elapsed) {
    StreakIcon? mood;
    for (final entry in after.entries) {
      if (elapsed >= entry.value) mood = entry.key;
    }
    return mood;
  }
}

class StreakIconController {
  StreakIconController(this._store, this._userId, this._rewards,
      {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  static const _channel = MethodChannel('izi/app_icon');
  final KeyValueStore _store;
  final String? Function() _userId;
  final RewardState Function() _rewards;
  final DateTime Function() _now;

  bool _busy = false;
  StreakIcon? _applied;
  String? _scheduledFor;
  String? _visitor;
  StreakIcon? _returnMood;
  int? _returnDay;

  int _day(DateTime time) =>
      BakuClock.calendar(time).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;

  Future<void> _markSeen(String id, DateTime now) async {
    try {
      await _store.write('icon.lastSeen.$id', now.millisecondsSinceEpoch);
    } catch (error) {
      logIgnoredError('streak_icon.last_seen', error);
    }
  }

  StreakIcon _target() {
    final id = _userId();
    if (_visitor != id) {
      _visitor = id;
      _returnMood = null;
      // UIKit only switches while active. Show the missed expression on
      // the first visit back, until practice or the end of this visit.
      if (id != null && defaultTargetPlatform == TargetPlatform.iOS) {
        final now = _now();
        final last = _store.read<int>('icon.lastSeen.$id');
        if (last != null) {
          _returnMood = StreakIcon.forAbsence(
              Duration(milliseconds: now.millisecondsSinceEpoch - last));
          _returnDay = _day(now);
        }
        unawaited(_markSeen(id, now));
      }
    }
    if (id == null) return StreakIcon.classic;
    final wallet = _rewards();
    if (_returnMood != null &&
        (_returnDay != _day(_now()) ||
            wallet.practiceDays.contains(_returnDay))) {
      _returnMood = null;
    }
    return _returnMood ?? StreakIcon.forDays(wallet.streak);
  }

  Future<void> pause() async {
    final id = _userId();
    final now = _now();
    _visitor = null;
    _scheduledFor = id;
    // The launcher may change while Flutter is suspended. Recheck the
    // native state on return even if the streak tier is unchanged.
    _applied = null;
    if (id != null && defaultTargetPlatform == TargetPlatform.iOS) {
      unawaited(_markSeen(id, now));
    }
    await _schedule(id == null ? null : now);
  }

  Future<void> _schedule(DateTime? departure) async {
    try {
      await _channel.invokeMethod<void>('scheduleIcons', <String, int>{
        if (departure != null)
          for (final entry in StreakIcon.after.entries)
            entry.key.nativeName:
                departure.add(entry.value).millisecondsSinceEpoch,
      });
    } on Exception catch (error) {
      logIgnoredError('streak_icon.schedule', error);
    }
  }

  Future<void> sync() async {
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      // A pending account refresh can sign the user out in the background.
      if (_scheduledFor != null && _scheduledFor != _userId()) {
        _scheduledFor = null;
        await _schedule(null);
      }
      return;
    }
    if (_busy) return;
    _busy = true;
    try {
      while (
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        final next = _target();
        if (_applied == next) break;
        // pause() must be able to invalidate this request while it is in flight.
        _scheduledFor = null;
        _applied = next;
        await _channel.invokeMethod<void>('setIcon', next.nativeName);
      }
    } on Exception catch (error) {
      _applied = null;
      logIgnoredError('streak_icon.sync', error);
    } finally {
      _busy = false;
    }
  }
}
