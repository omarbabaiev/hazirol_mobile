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

  Future<void> flushPending() async {
    final saver = saveRemote;
    final user = _auth.currentUser;
    if (saver == null || user == null) return;
    final current = _read(user);
    final rawDirty = current['dirty'];
    if (rawDirty is! Map || rawDirty.isEmpty) return;
    final patch = Map<String, dynamic>.from(rawDirty);
    try {
      await saver(patch);
      if (_auth.currentUser?.id != user.id) return;
      final latest = _read(user);
      latest.remove('dirty');
      await _store.write(key(user.id), latest);
    } catch (_) {}
  }

  Future<void> syncFromRemote() async {
    final loader = fetchRemote;
    final user = _auth.currentUser;
    if (loader == null || user == null) return;
    await flushPending();
    try {
      final remote = await loader();
      if (remote == null || _auth.currentUser?.id != user.id) return;
      final merged = _read(user);
      final dirty = merged['dirty'] is Map
          ? Map<String, dynamic>.from(merged['dirty'] as Map)
          : const <String, dynamic>{};
      final dirtyHidden = dirty['hiddenSubjectIdsByTrack'] is Map
          ? Map<String, dynamic>.from(dirty['hiddenSubjectIdsByTrack'] as Map)
          : const <String, dynamic>{};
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
      notifyListeners();
      pathChanges.notifyListeners();
    } catch (_) {}
  }

  Future<void> _saveOrQueue(
    UserProfile user,
    Map<String, dynamic> patch,
  ) async {
    final saver = saveRemote;
    if (saver == null) return;
    try {
      await saver(patch);
    } catch (_) {
      if (_auth.currentUser?.id != user.id) return;
      final latest = _read(user);
      final dirty = latest['dirty'] is Map
          ? Map<String, dynamic>.from(latest['dirty'] as Map)
          : <String, dynamic>{};
      final patchHidden = patch['hiddenSubjectIdsByTrack'];
      if (patchHidden is Map) {
        final nextHidden = dirty['hiddenSubjectIdsByTrack'] is Map
            ? Map<String, dynamic>.from(dirty['hiddenSubjectIdsByTrack'] as Map)
            : <String, dynamic>{};
        for (final entry in patchHidden.entries) {
          nextHidden[entry.key.toString()] = entry.value;
        }
        dirty['hiddenSubjectIdsByTrack'] = nextHidden;
      }
      for (final entry in patch.entries) {
        if (entry.key == 'hiddenSubjectIdsByTrack') continue;
        dirty[entry.key] = entry.value;
      }
      latest['dirty'] = dirty;
      await _store.write(key(user.id), latest);
    }
  }

  Future<void> setEnabled(StudyOption option, bool value) async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _store.write(key(user.id), {..._read(user), option.name: value});
    notifyListeners();
    if (saveRemote != null) {
      unawaited(_saveOrQueue(user, {option.name: value}));
    }
  }

  Set<String> hiddenSubjects(UserProfile user) =>
      (_read(user)['hidden_${user.activeTrackId}'] as List? ?? const [])
          .whereType<String>()
          .toSet();

  Future<void> setHidden(
      UserProfile user, String subjectId, bool hidden) async {
    final current = _auth.currentUser;
    if (current?.id != user.id || current?.activeTrackId != user.activeTrackId) {
      return;
    }
    final ids = hiddenSubjects(user);
    if (hidden) {
      ids.add(subjectId);
    } else {
      ids.remove(subjectId);
    }
    final list = ids.toList();
    await _store.write(key(user.id), {
      ..._read(user),
      'hidden_${user.activeTrackId}': list,
    });
    pathChanges.notifyListeners();
    if (saveRemote != null && user.activeTrackId.isNotEmpty) {
      unawaited(
        _saveOrQueue(user, {
          'hiddenSubjectIdsByTrack': {user.activeTrackId: list},
        }),
      );
    }
  }

  @override
  void dispose() {
    pathChanges.dispose();
    super.dispose();
  }
}
