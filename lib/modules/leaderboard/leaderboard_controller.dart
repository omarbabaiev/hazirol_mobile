import 'dart:async';

import 'package:get/get.dart';
import 'package:hazirol_mobile/data/models/gamification_models.dart';
import 'package:hazirol_mobile/data/models/leaderboard_models.dart';
import 'package:hazirol_mobile/data/repositories/gamification_repository.dart';
import 'package:hazirol_mobile/modules/leaderboard/leaderboard_period.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/avatar_service.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

enum _PeriodLoad { idle, loading, ready, error }

class LeaderboardController extends GetxController {
  final AuthService _auth = Get.find<AuthService>();
  final GamificationRepository _gamification =
      Get.find<GamificationRepository>();

  final selectedPeriod = LeaderboardRange.week.obs;

  static const _prefetchDelay = Duration(milliseconds: 350);

  final _dataByPeriod = <LeaderboardRange, LeaderboardData>{}.obs;
  final _status = <LeaderboardRange, _PeriodLoad>{}.obs;
  final _inflight = <LeaderboardRange, Future<void>>{};

  Timer? _prefetchTimer;

  static const _bgMinInterval = Duration(seconds: 12);
  DateTime? _lastBgRefresh;
  bool _bgRefreshing = false;

  int get _userXp {
    if (!Get.isRegistered<UserProgressService>()) return 0;
    return Get.find<UserProgressService>().energyPoints;
  }

  AvatarService? get _avatar =>
      Get.isRegistered<AvatarService>() ? Get.find<AvatarService>() : null;

  String? get _myPhotoFileId => _avatar?.myPhotoFileId;

  /// Ad + soyad from auth; skips Keycloak username-only values.
  String? get _myPublicName {
    final claims = _auth.claims;
    final given = claims?.givenName?.trim() ?? '';
    final family = claims?.familyName?.trim() ?? '';
    if (given.isNotEmpty && family.isNotEmpty) return '$given $family';

    final full = (claims?.fullName ?? _auth.currentUser?.name)?.trim() ?? '';
    final username = (_auth.username ?? '').trim();
    if (full.isNotEmpty &&
        (username.isEmpty || full.toLowerCase() != username.toLowerCase())) {
      return full;
    }
    if (given.isNotEmpty) return given;
    if (family.isNotEmpty) return family;
    return null;
  }

  /// Leaderboard label: ad + soyad for self; API displayName for others.
  String _publicLabel({required bool isMe, required String apiDisplayName}) {
    if (isMe) {
      final mine = _myPublicName;
      if (mine != null && mine.isNotEmpty) return mine;
    }
    if (apiDisplayName.isNotEmpty) return apiDisplayName;
    return 'İstifadəçi';
  }

  LeaderboardData _emptyData() {
    final meName = _publicLabel(isMe: true, apiDisplayName: '');
    return LeaderboardData(
      entries: const [],
      currentUser: LeaderboardEntry(
        rank: 0,
        name: meName,
        displayName: meName,
        points: 0,
        xp: _userXp,
        isCurrentUser: true,
        photoFileId: _myPhotoFileId,
      ),
    );
  }

  @override
  void onInit() {
    super.onInit();
    for (final period in LeaderboardRange.values) {
      _dataByPeriod[period] = _emptyData();
      _status[period] = _PeriodLoad.idle;
    }
    if (!_auth.hasAccount) {
      for (final period in LeaderboardRange.values) {
        _status[period] = _PeriodLoad.ready;
      }
      return;
    }
    _schedule(selectedPeriod.value);
  }

  @override
  void onClose() {
    _prefetchTimer?.cancel();
    super.onClose();
  }

  bool showSkeletonFor(LeaderboardRange period) {
    final status = _status[period];
    return dataFor(period).entries.isEmpty &&
        (status == null ||
            status == _PeriodLoad.idle ||
            status == _PeriodLoad.loading);
  }

  bool showErrorFor(LeaderboardRange period) {
    return _status[period] == _PeriodLoad.error &&
        dataFor(period).entries.isEmpty;
  }

  Future<void> refreshPeriod(LeaderboardRange period) =>
      loadPeriod(period, force: true);

  /// Tab became visible — keep podium/list, refresh current period in background.
  Future<void> onTabVisible() async {
    if (!_auth.hasAccount || _bgRefreshing) return;
    final period = selectedPeriod.value;
    // First open: onInit/_schedule already fetching — don't double-hit.
    if (_inflight.containsKey(period) ||
        _status[period] == _PeriodLoad.loading ||
        _status[period] == _PeriodLoad.idle) {
      return;
    }
    final last = _lastBgRefresh;
    if (last != null && DateTime.now().difference(last) < _bgMinInterval) {
      return;
    }
    _bgRefreshing = true;
    try {
      await loadPeriod(period, force: true);
      _lastBgRefresh = DateTime.now();
    } finally {
      _bgRefreshing = false;
    }
  }

  Future<void> loadPeriod(LeaderboardRange period, {bool force = false}) {
    if (!_auth.hasAccount) {
      _status[period] = _PeriodLoad.ready;
      return Future.value();
    }
    if (!force && _status[period] == _PeriodLoad.ready) {
      return Future.value();
    }
    if (!force) {
      final pending = _inflight[period];
      if (pending != null) return pending;
    }

    final future = _fetch(period);
    _inflight[period] = future;
    return future.whenComplete(() {
      if (identical(_inflight[period], future)) _inflight.remove(period);
    });
  }

  Future<void> _fetch(LeaderboardRange period) async {
    final hadEntries = dataFor(period).entries.isNotEmpty;
    // Keep cached list visible; only mark loading when nothing to show.
    if (!hadEntries) {
      _status[period] = _PeriodLoad.loading;
    }
    try {
      final board = switch (period) {
        LeaderboardRange.week => await _gamification.getWeeklyLeaderboard(),
        LeaderboardRange.month => await _gamification.getMonthlyLeaderboard(),
        LeaderboardRange.allTime => await _gamification.getAllTimeLeaderboard(),
      };
      if (isClosed) return;
      _apply(period, board);
      _status[period] = _PeriodLoad.ready;
      _lastBgRefresh = DateTime.now();
    } catch (_) {
      if (!hadEntries) {
        _status[period] = _PeriodLoad.error;
      }
      // Keep previous ready data on soft refresh failure.
    }
  }

  void _schedule(LeaderboardRange period) {
    loadPeriod(period);
    _prefetchTimer?.cancel();
    _prefetchTimer = Timer(_prefetchDelay, () {
      if (isClosed || selectedPeriod.value != period) return;
      _prefetch(period);
    });
  }

  void _prefetch(LeaderboardRange period) {
    final values = LeaderboardRange.values;
    final index = values.indexOf(period);
    if (index > 0) loadPeriod(values[index - 1]);
    if (index < values.length - 1) loadPeriod(values[index + 1]);
  }

  void _apply(LeaderboardRange period, LeaderboardBoard board) {
    final myId = _auth.currentUser?.id;
    final me = board.me;
    final matchedById = board.entries.any((e) => _sameUserId(e.userId, myId));
    final entries = <LeaderboardEntry>[];
    LeaderboardEntry? current;

    for (final e in board.entries) {
      final isMe = matchedById
          ? _sameUserId(e.userId, myId)
          : me?.position != null && e.position == me!.position;
      if (isMe) _avatar?.rememberMyPhoto(e.photoFileId);
      final label = e.rankLabel?.trim();
      final public = e.displayName.trim();
      final shown = _publicLabel(isMe: isMe, apiDisplayName: public);
      final entry = LeaderboardEntry(
        rank: e.position,
        name: shown,
        displayName: shown,
        points: e.xp,
        xp: isMe && _userXp > 0 ? _userXp : e.xp,
        isCurrentUser: isMe,
        photoFileId: isMe ? (e.photoFileId ?? _myPhotoFileId) : e.photoFileId,
        rankLabel: (label == null || label.isEmpty) ? null : label,
      );
      entries.add(entry);
      if (isMe) current = entry;
    }

    current ??= LeaderboardEntry(
      rank: me?.position ?? 0,
      name: _publicLabel(isMe: true, apiDisplayName: ''),
      displayName: _publicLabel(isMe: true, apiDisplayName: ''),
      points: me?.xp ?? 0,
      xp: _userXp > 0 ? _userXp : (me?.xp ?? 0),
      isCurrentUser: true,
      photoFileId: _myPhotoFileId,
      rankLabel: _profileRankLabel(),
    );

    _dataByPeriod[period] = LeaderboardData(
      entries: entries,
      currentUser: current,
    );
  }

  bool _sameUserId(String? entryId, String? myId) {
    if (entryId == null || myId == null) return false;
    final left = entryId.replaceAll('-', '').trim().toLowerCase();
    final right = myId.replaceAll('-', '').trim().toLowerCase();
    return left.isNotEmpty && left == right;
  }

  LeaderboardData dataFor(LeaderboardRange period) =>
      _dataByPeriod[period] ?? _emptyData();

  /// Up to three leaders. Fewer than three still render on the podium.
  List<LeaderboardEntry> topThreeFor(LeaderboardRange period) {
    final entries = dataFor(period).entries;
    if (entries.isEmpty) return const [];
    return entries.take(3).toList();
  }

  List<LeaderboardEntry> restFor(LeaderboardRange period) {
    final entries = dataFor(period).entries;
    if (entries.length <= 3) return const [];
    return entries.skip(3).toList();
  }

  String subtitleKeyFor(LeaderboardRange period) {
    switch (period) {
      case LeaderboardRange.week:
        return 'leaderboard_subtitle_week';
      case LeaderboardRange.month:
        return 'leaderboard_subtitle_month';
      case LeaderboardRange.allTime:
        return 'leaderboard_subtitle_overall';
    }
  }

  String get subtitleKey => subtitleKeyFor(selectedPeriod.value);

  String? _profileRankLabel() {
    if (!Get.isRegistered<UserProgressService>()) return null;
    final label = Get.find<UserProgressService>().rankLabel.trim();
    return label.isEmpty ? null : label;
  }

  void setPeriod(LeaderboardRange period) {
    if (selectedPeriod.value == period) return;
    selectedPeriod.value = period;
    _schedule(period);
  }

  String initialFor(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    return trimmed[0].toUpperCase();
  }
}
