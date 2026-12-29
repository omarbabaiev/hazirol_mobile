part of 'api_social_repository.dart';

// Keep muted preferences scoped to the device/account; blocked users are
// synchronized with the server via /social/blocks and /social/users/{id}/block.
final _preferences = Expando<_SocialPreferences>();

class _SocialPreferences {
  final revision = ValueNotifier<int>(0);
  KeyValueStore? store;
  String? key;
  Map<String, String> blocked = {};
  Map<String, String> muted = {};
  bool saving = false;
  bool syncingBlocks = false;
  final unfollowed = <String>{};
}

extension SocialPreferences on ApiSocialRepository {
  _SocialPreferences get _prefs => _preferences[this] ??= _SocialPreferences();
  ValueNotifier<int> get socialRevision => _prefs.revision;
  void notifySocialChanged({String? userId, bool? following}) {
    if (userId != null && following != null) {
      if (following) {
        _prefs.unfollowed.remove(userId);
      } else {
        _prefs.unfollowed.add(userId);
      }
    }
    socialRevision.value++;
  }

  void bindViewer(KeyValueStore store, String userId) {
    final key = 'social.visibility.$userId';
    if (_prefs.key == key && identical(_prefs.store, store)) return;
    final data = store.read<Map>(key);
    Map<String, String> names(String list) => (jMap(data?[list]) ?? {})
        .map((id, name) => MapEntry(id, name.toString()));
    _preferences[this] = _SocialPreferences()
      ..key = key
      ..store = store
      ..blocked = names('blocked')
      ..muted = names('muted');
  }

  Set<String> get blockedIds => _prefs.blocked.keys.toSet();
  Map<String, String> get blockedPeople => Map.unmodifiable(_prefs.blocked);
  Map<String, String> get mutedPeople => Map.unmodifiable(_prefs.muted);
  bool hidesPosts(String id) =>
      _prefs.blocked.containsKey(id) ||
      _prefs.muted.containsKey(id) ||
      _prefs.unfollowed.contains(id);

  Future<void> syncBlockedUsers() async {
    final prefs = _prefs;
    if (prefs.syncingBlocks) return;
    prefs.syncingBlocks = true;
    try {
      final serverBlocked = await getBlockedUsers();
      final mapped = <String, String>{
        for (final user in serverBlocked)
          if (user.userId.isNotEmpty) user.userId: user.displayName,
      };
      prefs.blocked = mapped;
      if (prefs.store != null && prefs.key != null) {
        await prefs.store!.write(
          prefs.key!,
          {'blocked': mapped, 'muted': prefs.muted},
        );
      }
      prefs.revision.value++;
    } catch (_) {
      // Keep cached list when offline.
    } finally {
      prefs.syncingBlocks = false;
    }
  }

  void setBlockedFlagLocally(SocialPerson person, bool blocked) {
    if (person.userId.isEmpty) return;
    final prefs = _prefs;
    final next = {...prefs.blocked};
    if (blocked) {
      next[person.userId] = person.displayName;
    } else {
      next.remove(person.userId);
    }
    prefs.blocked = next;
  }

  Future<void> syncMutedUsers() async {
    final prefs = _prefs;
    try {
      final serverMuted = await getMutedUsers();
      final mapped = <String, String>{
        for (final user in serverMuted)
          if (user.userId.isNotEmpty) user.userId: user.displayName,
      };
      prefs.muted = mapped;
      if (prefs.store != null && prefs.key != null) {
        await prefs.store!.write(
          prefs.key!,
          {'blocked': prefs.blocked, 'muted': mapped},
        );
      }
      prefs.revision.value++;
    } catch (_) {
      // Keep cached list when offline.
    }
  }

  Future<void> setVisibility(SocialPerson person,
      {required bool block, required bool enabled}) async {
    final prefs = _prefs;
    if (prefs.saving || person.userId.isEmpty) {
      throw StateError('Cannot update social preferences');
    }
    prefs.saving = true;
    try {
      if (block) {
        if (enabled) {
          await blockUser(person.userId);
        } else {
          await unblockUser(person.userId);
        }
      } else {
        if (enabled) {
          await muteUser(person.userId);
        } else {
          await unmuteUser(person.userId);
        }
      }
      final blocked = {...prefs.blocked};
      final muted = {...prefs.muted};
      final target = block ? blocked : muted;
      if (enabled) {
        target[person.userId] = person.displayName;
        if (block) {
          muted.remove(person.userId);
          prefs.unfollowed.add(person.userId);
        }
      } else {
        target.remove(person.userId);
      }
      if (prefs.store != null && prefs.key != null) {
        await prefs.store!
            .write(prefs.key!, {'blocked': blocked, 'muted': muted});
      }
      prefs.blocked = blocked;
      prefs.muted = muted;
      prefs.revision.value++;
    } finally {
      prefs.saving = false;
    }
  }
}
