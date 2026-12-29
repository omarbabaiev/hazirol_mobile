import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';

enum StudyOption {
  checkpoints,
  combos,
  results,
  rankings,
  courseProgress,
  streak
}

/// Presentation preferences synced locally and (when wired) with
/// `GET/PUT /api/v1/users/me/preferences`.
class StudyPreferences extends ChangeNotifier {
  StudyPreferences(
    this._store,
    this._auth, {
    this.fetchRemote,
    this.saveRemote,
  });

  final KeyValueStore _store;
  final AuthRepository _auth;
  final Future<Map<String, dynamic>?> Function()? fetchRemote;
  final Future<void> Function(Map<String, dynamic> patch)? saveRemote;
  final pathChanges = ChangeNotifier();

  static String key(String userId) => 'study_preferences_$userId';
  Map<String, dynamic> _read(UserProfile user) => Map<String, dynamic>.from(
        _store.read<Map>(key(user.id)) ?? const {},
      );

  bool enabled(StudyOption option) {
    final user = _auth.currentUser;
    return user == null || _read(user)[option.name] != false;
  }

  // A single writer per account avoids out-of-order server updates. A newer
  // version retains the entire pending patch until that version is confirmed.
  final _writes = <String, Future<void>>{};
  final _loads = <String, int>{};
  static final reminderTimeVersion = ValueNotifier<int>(0);
  static bool validTime(Object? value) =>
      value is String &&
      RegExp(r'^([01][0-9]|2[0-3]):[0-5][0-9]$').hasMatch(value);

  Future<void> setRemindersEnabled(bool value) =>
      _update({'remindersEnabled': value});

  Future<void> setReminderTime(String time) {
    if (!validTime(time)) throw ArgumentError.value(time, 'time');
    return _update({'reminderTime': time});
  }

  Future<void> flushPending() async {
    final saver = saveRemote;
    final user = _auth.currentUser;
    if (saver == null || user == null) return;
    final previous = _writes[user.id];
    final task = (previous ?? Future<void>.value()).then((_) async {
      if (_auth.currentUser?.id != user.id) return;
      final current = _read(user);
      final rawDirty = current['dirty'];
      if (rawDirty is! Map || rawDirty.isEmpty) return;
      try {
        final patch = Map<String, dynamic>.from(rawDirty);
        // Older builds could retain a failed patch after a newer save succeeded.
        // Replay the latest persisted values for those pre-revision queues.
        if (!current.containsKey('revision')) {
          for (final option in StudyOption.values) {
            if (patch.containsKey(option.name) &&
                current[option.name] is bool) {
              patch[option.name] = current[option.name];
            }
          }
          final tracks = patch['hiddenSubjectIdsByTrack'];
          if (tracks is Map) {
            patch['hiddenSubjectIdsByTrack'] = {
              for (final id in tracks.keys)
                id.toString(): current['hidden_$id'] ?? tracks[id],
            };
          }
        }
        await saver(patch);
        if (_auth.currentUser?.id != user.id) return;
        final latest = _read(user);
        if (latest['revision'] != current['revision']) return;
        latest.remove('dirty');
        await _store.write(key(user.id), latest);
      } catch (_) {
        // The patch was persisted before sending. Retry on the next sync.
      }
    });
    _writes[user.id] = task;
    try {
      await task;
    } finally {
      if (identical(task, _writes[user.id])) _writes.remove(user.id);
    }
  }

  Future<void> syncFromRemote() async {
    final loader = fetchRemote;
    final user = _auth.currentUser;
    if (loader == null || user == null) return;
    final loadId = _loads.update(user.id, (v) => v + 1, ifAbsent: () => 1);
    await flushPending();
    if (_auth.currentUser?.id != user.id || _loads[user.id] != loadId) return;
    final revision = _read(user)['revision'];
    try {
      final remote = await loader();
      if (remote == null || _auth.currentUser?.id != user.id) return;
      final merged = _read(user);
      if (_loads[user.id] != loadId || merged['revision'] != revision) return;
      final dirty = merged['dirty'] is Map
          ? Map<String, dynamic>.from(merged['dirty'] as Map)
          : const <String, dynamic>{};
      final dirtyHidden = dirty['hiddenSubjectIdsByTrack'] is Map
          ? Map<String, dynamic>.from(dirty['hiddenSubjectIdsByTrack'] as Map)
          : const <String, dynamic>{};
      final time = remote['reminderTime'];
      final timeChanged = !dirty.containsKey('reminderTime') &&
          validTime(time) &&
          time != merged['reminderTime'];
      if (timeChanged) merged['reminderTime'] = time;
      for (final opt in StudyOption.values) {
        if (dirty.containsKey(opt.name)) continue;
        final v = remote[opt.name];
        if (v is bool) merged[opt.name] = v;
      }
      final hiddenByTrack = remote['hiddenSubjectIdsByTrack'];
      if (hiddenByTrack is Map) {
        for (final entry in hiddenByTrack.entries) {
          final trackId = entry.key.toString();
          if (dirtyHidden.containsKey(trackId)) continue;
          final ids = entry.value;
          if (ids is List) {
            merged['hidden_$trackId'] =
                ids.whereType<String>().toList(growable: false);
          }
        }
      }
      await _store.write(key(user.id), merged);
      if (_auth.currentUser?.id != user.id) return;
      if (timeChanged) reminderTimeVersion.value++;
      notifyListeners();
      pathChanges.notifyListeners();
    } catch (_) {}
  }

  Future<void> _update(Map<String, dynamic> patch,
      {String? hiddenTrack}) async {
    final user = _auth.currentUser;
    if (user == null) return;
    final latest = _read(user);
    if (hiddenTrack != null) {
      latest['hidden_$hiddenTrack'] =
          patch['hiddenSubjectIdsByTrack'][hiddenTrack];
    } else {
      latest.addAll(patch);
    }
    latest['revision'] = (latest['revision'] as int? ?? 0) + 1;
    if (saveRemote != null && hiddenTrack != '') {
      final dirty =
          Map<String, dynamic>.from(latest['dirty'] as Map? ?? const {});
      if (hiddenTrack != null) {
        dirty['hiddenSubjectIdsByTrack'] = <String, dynamic>{
          ...?dirty['hiddenSubjectIdsByTrack'] as Map?,
          hiddenTrack: latest['hidden_$hiddenTrack'],
        };
      } else {
        dirty.addAll(patch);
      }
      latest['dirty'] = dirty;
    }
    await _store.write(key(user.id), latest);
    if (_auth.currentUser?.id != user.id) return;
    if (patch.containsKey('reminderTime')) reminderTimeVersion.value++;
    if (hiddenTrack != null) {
      pathChanges.notifyListeners();
    } else {
      notifyListeners();
    }
    unawaited(flushPending());
  }

  static const notificationOptions = [
    StudyOption.rankings,
    StudyOption.streak,
    StudyOption.courseProgress,
  ];

  Future<void> setNotifications(bool value) => _update({
        for (final option in notificationOptions) option.name: value,
        if (value) StudyOption.results.name: true,
      });

  Future<void> setEnabled(StudyOption option, bool value) =>
      _update({option.name: value});

  Set<String> hiddenSubjects(UserProfile user) =>
      (_read(user)['hidden_${user.activeTrackId}'] as List? ?? const [])
          .whereType<String>()
          .toSet();

  Future<void> setHidden(
      UserProfile user, String subjectId, bool hidden) async {
    final current = _auth.currentUser;
    if (current?.id != user.id ||
        current?.activeTrackId != user.activeTrackId) {
      return;
    }
    final ids = hiddenSubjects(user);
    if (hidden) {
      ids.add(subjectId);
    } else {
      ids.remove(subjectId);
    }
    await _update({
      'hiddenSubjectIdsByTrack': {user.activeTrackId: ids.toList()},
    }, hiddenTrack: user.activeTrackId);
  }

  @override
  void dispose() {
    pathChanges.dispose();
    super.dispose();
  }
}
