import 'dart:async';

import 'package:flutter/material.dart';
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

  static const _pageSwitchDuration = Duration(milliseconds: 300);
  static const _prefetchDelay = Duration(milliseconds: 350);

  late final PageController pageController;

  final _dataByPeriod = <LeaderboardRange, LeaderboardData>{}.obs;
  final _status = <LeaderboardRange, _PeriodLoad>{}.obs;
  final _inflight = <LeaderboardRange, Future<void>>{};

  Timer? _prefetchTimer;

  int get _userXp {
    if (!Get.isRegistered<UserProgressService>()) return 0;
    return Get.find<UserProgressService>().energyPoints;
  }

  AvatarService? get _avatar =>
      Get.isRegistered<AvatarService>() ? Get.find<AvatarService>() : null;

  String? get _myPhotoFileId => _avatar?.myPhotoFileId;

  LeaderboardData _emptyData() => LeaderboardData(
        entries: const [],
        currentUser: LeaderboardEntry(
          rank: 0,
          name: 'İstifadəçi',
          displayName: 'İstifadəçi',
          points: 0,
          xp: _userXp,
          isCurrentUser: true,
          photoFileId: _myPhotoFileId,
        ),
      );

  @override
  void onInit() {
    super.onInit();
    pageController = PageController(
      initialPage: LeaderboardRange.values.indexOf(selectedPeriod.value),
    );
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
    pageController.dispose();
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
    _status[period] = _PeriodLoad.loading;
    try {
      final board = switch (period) {
        LeaderboardRange.week => await _gamification.getWeeklyLeaderboard(),
        LeaderboardRange.month => await _gamification.getMonthlyLeaderboard(),
        LeaderboardRange.allTime => await _gamification.getAllTimeLeaderboard(),
      };
      if (isClosed) return;
      _apply(period, board);
      _status[period] = _PeriodLoad.ready;
    } catch (_) {
      _status[period] = _PeriodLoad.error;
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
      final shown = public.isEmpty ? 'İstifadəçi' : public;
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
      name: 'İstifadəçi',
      displayName: 'İstifadəçi',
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

  void onPageChanged(int index) {
    final period = LeaderboardRange.values[index];
    selectedPeriod.value = period;
    _schedule(period);
  }

  void setPeriod(LeaderboardRange period) {
    final index = LeaderboardRange.values.indexOf(period);
    if (selectedPeriod.value == period &&
        pageController.hasClients &&
        pageController.page?.round() == index) {
      return;
    }

    selectedPeriod.value = period;
    _schedule(period);
    if (!pageController.hasClients) return;

    pageController.animateToPage(
      index,
      duration: _pageSwitchDuration,
      curve: Curves.easeOutCubic,
    );
  }

  String initialFor(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    return trimmed[0].toUpperCase();
  }
}
