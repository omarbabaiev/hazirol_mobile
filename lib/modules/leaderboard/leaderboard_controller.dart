import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/data/models/leaderboard_models.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

class LeaderboardController extends GetxController {
  final AuthService _auth = Get.find<AuthService>();

  final isLoading = true.obs;
  final selectedPeriod = LeaderboardPeriod.week.obs;

  static const _pageSwitchDuration = Duration(milliseconds: 300);

  late final PageController pageController;

  String get currentUserName => _auth.currentUser?.name ?? 'İstifadəçi';

  int get _userXp {
    if (!Get.isRegistered<UserProgressService>()) return 400;
    return Get.find<UserProgressService>().energyPoints;
  }

  late final Map<LeaderboardPeriod, LeaderboardData> _dataByPeriod;

  @override
  void onInit() {
    super.onInit();
    pageController = PageController(
      initialPage: LeaderboardPeriod.values.indexOf(selectedPeriod.value),
    );
    _dataByPeriod = {
      LeaderboardPeriod.today: _buildTodayData(),
      LeaderboardPeriod.week: _buildWeekData(),
      LeaderboardPeriod.overall: _buildOverallData(),
    };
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
      await Future<void>.delayed(const Duration(milliseconds: 900));
      // TODO: API-dən lider lövhəsini yüklə
    } finally {
      isLoading.value = false;
    }
  }

  LeaderboardData dataFor(LeaderboardPeriod period) => _dataByPeriod[period]!;

  List<LeaderboardEntry> topThreeFor(LeaderboardPeriod period) =>
      dataFor(period).entries.take(3).toList();

  List<LeaderboardEntry> restFor(LeaderboardPeriod period) =>
      dataFor(period).entries.skip(3).toList();

  LeaderboardEntry currentUserEntryFor(LeaderboardPeriod period) =>
      dataFor(period).currentUser;

  String subtitleKeyFor(LeaderboardPeriod period) {
    switch (period) {
      case LeaderboardPeriod.today:
        return 'leaderboard_subtitle_today';
      case LeaderboardPeriod.week:
        return 'leaderboard_subtitle_week';
      case LeaderboardPeriod.overall:
        return 'leaderboard_subtitle_overall';
    }
  }

  String get subtitleKey => subtitleKeyFor(selectedPeriod.value);

  void onPageChanged(int index) {
    selectedPeriod.value = LeaderboardPeriod.values[index];
  }

  void setPeriod(LeaderboardPeriod period) {
    final index = LeaderboardPeriod.values.indexOf(period);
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

  LeaderboardData _buildTodayData() {
    final userXp = _userXp;
    return LeaderboardData(
      entries: const [
        LeaderboardEntry(rank: 1, name: 'Aysel V.', points: 420, xp: 5200),
        LeaderboardEntry(rank: 2, name: 'Tural H.', points: 385, xp: 4100),
        LeaderboardEntry(rank: 3, name: 'Leyla M.', points: 360, xp: 4800),
        LeaderboardEntry(rank: 4, name: 'Rəşad K.', points: 310, xp: 6100),
        LeaderboardEntry(rank: 5, name: 'Nərgiz A.', points: 290, xp: 3900),
        LeaderboardEntry(rank: 6, name: 'Elvin Q.', points: 255, xp: 2800),
        LeaderboardEntry(rank: 7, name: 'Günay S.', points: 220, xp: 2500),
        LeaderboardEntry(rank: 8, name: 'Orxan D.', points: 195, xp: 2100),
      ],
      currentUser: LeaderboardEntry(
        rank: 9,
        name: currentUserName,
        points: 140,
        xp: userXp,
        isCurrentUser: true,
      ),
    );
  }

  LeaderboardData _buildWeekData() {
    final userXp = _userXp;
    return LeaderboardData(
      entries: const [
        LeaderboardEntry(rank: 1, name: 'Leyla M.', points: 2840, xp: 4800),
        LeaderboardEntry(rank: 2, name: 'Rəşad K.', points: 2610, xp: 6100),
        LeaderboardEntry(rank: 3, name: 'Nərgiz A.', points: 2455, xp: 3900),
        LeaderboardEntry(rank: 4, name: 'Tural H.', points: 2280, xp: 4100),
        LeaderboardEntry(rank: 5, name: 'Aysel V.', points: 2150, xp: 5200),
        LeaderboardEntry(rank: 6, name: 'Elvin Q.', points: 1980, xp: 2800),
        LeaderboardEntry(rank: 7, name: 'Günay S.', points: 1840, xp: 2500),
        LeaderboardEntry(rank: 8, name: 'Orxan D.', points: 1720, xp: 2100),
      ],
      currentUser: LeaderboardEntry(
        rank: 12,
        name: currentUserName,
        points: 1240,
        xp: userXp,
        isCurrentUser: true,
      ),
    );
  }

  LeaderboardData _buildOverallData() {
    final userXp = _userXp;
    return LeaderboardData(
      entries: const [
        LeaderboardEntry(rank: 1, name: 'Rəşad K.', points: 18420, xp: 18420),
        LeaderboardEntry(rank: 2, name: 'Leyla M.', points: 17680, xp: 17680),
        LeaderboardEntry(rank: 3, name: 'Nərgiz A.', points: 16940, xp: 16940),
        LeaderboardEntry(rank: 4, name: 'Tural H.', points: 15210, xp: 15210),
        LeaderboardEntry(rank: 5, name: 'Aysel V.', points: 14850, xp: 14850),
        LeaderboardEntry(rank: 6, name: 'Günay S.', points: 13120, xp: 13120),
        LeaderboardEntry(rank: 7, name: 'Elvin Q.', points: 12780, xp: 12780),
        LeaderboardEntry(rank: 8, name: 'Orxan D.', points: 11940, xp: 11940),
      ],
      currentUser: LeaderboardEntry(
        rank: 24,
        name: currentUserName,
        points: userXp,
        xp: userXp,
        isCurrentUser: true,
      ),
    );
  }
}
