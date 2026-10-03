import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/data/models/gamification_models.dart';
import 'package:hazirol_mobile/data/models/leaderboard_models.dart';
import 'package:hazirol_mobile/data/repositories/gamification_repository.dart';
import 'package:hazirol_mobile/modules/leaderboard/leaderboard_period.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/avatar_service.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

class LeaderboardController extends GetxController {
  final AuthService _auth = Get.find<AuthService>();
  final GamificationRepository _gamification =
      Get.find<GamificationRepository>();

  final isLoading = true.obs;
  final selectedPeriod = LeaderboardRange.week.obs;

  static const _pageSwitchDuration = Duration(milliseconds: 300);

  late final PageController pageController;

  final _dataByPeriod = <LeaderboardRange, LeaderboardData>{}.obs;

  /// Whether the "you" row should be pinned below the list, per period.
  final _pinMe = <LeaderboardRange, bool>{};

  String get currentUserName => _auth.currentUser?.name ?? 'İstifadəçi';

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
          name: currentUserName,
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
      _pinMe[period] = false;
    }
    loadLeaderboard();
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }

  Future<void> loadLeaderboard() async {
    isLoading.value = true;
    try {
      if (!_auth.hasAccount) return;

      await Future.wait(
        LeaderboardRange.values.map((period) async {
          try {
            final board = switch (period) {
              LeaderboardRange.week =>
                await _gamification.getWeeklyLeaderboard(),
              LeaderboardRange.year =>
                await _gamification.getYearlyLeaderboard(),
            };
            _apply(period, board);
          } catch (_) {
            // Keep empty data for this period.
          }
        }),
      );
    } finally {
      isLoading.value = false;
    }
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
      final entry = LeaderboardEntry(
        rank: e.position,
        name: isMe
            ? currentUserName
            : (e.displayName.trim().isEmpty ? 'İstifadəçi' : e.displayName),
        points: e.xp,
        xp: isMe && _userXp > 0 ? _userXp : e.xp,
        isCurrentUser: isMe,
        photoFileId: isMe ? (e.photoFileId ?? _myPhotoFileId) : e.photoFileId,
      );
      entries.add(entry);
      if (isMe) current = entry;
    }

    final pin =
        current == null && me != null && me.eligible && me.position != null;
    _pinMe[period] = pin;

    current ??= LeaderboardEntry(
      rank: me?.position ?? 0,
      name: currentUserName,
      points: me?.xp ?? 0,
      xp: _userXp > 0 ? _userXp : (me?.xp ?? 0),
      isCurrentUser: true,
      photoFileId: _myPhotoFileId,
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

  /// Sticky "Sən" row — only when the user isn't already listed and the
  /// backend reports an eligible position.
  bool shouldPinCurrentUser(LeaderboardRange period) {
    _dataByPeriod[period];
    return _pinMe[period] ?? false;
  }

  LeaderboardData dataFor(LeaderboardRange period) =>
      _dataByPeriod[period] ?? _emptyData();

  /// Podium needs three entries; smaller boards render as a plain list.
  List<LeaderboardEntry> topThreeFor(LeaderboardRange period) {
    final entries = dataFor(period).entries;
    if (entries.length < 3) return const [];
    return entries.take(3).toList();
  }

  List<LeaderboardEntry> restFor(LeaderboardRange period) {
    final entries = dataFor(period).entries;
    if (entries.length < 3) return entries;
    return entries.skip(3).toList();
  }

  LeaderboardEntry currentUserEntryFor(LeaderboardRange period) =>
      dataFor(period).currentUser;

  String subtitleKeyFor(LeaderboardRange period) {
    switch (period) {
      case LeaderboardRange.week:
        return 'leaderboard_subtitle_week';
      case LeaderboardRange.year:
        return 'leaderboard_subtitle_year';
    }
  }

  String get subtitleKey => subtitleKeyFor(selectedPeriod.value);

  void onPageChanged(int index) {
    selectedPeriod.value = LeaderboardRange.values[index];
  }

  void setPeriod(LeaderboardRange period) {
    final index = LeaderboardRange.values.indexOf(period);
    if (selectedPeriod.value == period &&
        pageController.hasClients &&
        pageController.page?.round() == index) {
      return;
    }

    selectedPeriod.value = period;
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
