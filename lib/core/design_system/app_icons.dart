import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Asset paths for Duolingo-inspired multi-tone SVG icons under `assets/icons/`.
abstract final class AppIconAssets {
  static const _dir = 'assets/icons';

  // Bottom navigation
  static const navHome = '$_dir/nav_home.svg';
  static const navChest = '$_dir/nav_chest.svg';
  static const navSubjects = '$_dir/nav_subjects.svg';
  static const navSubjectsActive = '$_dir/nav_subjects_active.svg';
  static const navLeaderboard = '$_dir/nav_leaderboard.svg';
  static const navLeaderboardActive = '$_dir/nav_leaderboard_active.svg';
  static const feedBell = '$_dir/feed_bell.svg';
  static const navFeed = '$_dir/nav_feed.svg';
  static const navMore = '$_dir/nav_more.svg';
  static const navProfile = '$_dir/nav_profile.svg';
  static const navProfileActive = '$_dir/nav_profile_active.svg';

  // Subjects & tracks
  static const subjectLogic = '$_dir/subject_logic.svg';
  static const subjectInformatics = '$_dir/subject_informatics.svg';
  static const subjectAzerbaijani = '$_dir/subject_azerbaijani.svg';
  static const subjectEnglish = '$_dir/subject_english.svg';
  static const subjectGeneral = '$_dir/subject_general.svg';

  // Topic learning path & notes
  static const nodeStar = '$_dir/node_star.svg';
  static const nodeCheck = '$_dir/node_check.svg';
  static const nodeBook = '$_dir/node_book.svg';
  static const nodeLock = '$_dir/node_lock.svg';
  static const quizTopic = '$_dir/quiz_topic.svg';
  static const unitNotes = '$_dir/unit_notes.svg';

  // Gamification & status
  static const iziStreakFox = '$_dir/izi_streak_fox.svg';
  static const iziGoalChest = '$_dir/izi_goal_chest.svg';
  static const iziGoal = '$_dir/izi_goal.svg';
  static const iziDailyChest = '$_dir/izi_daily_chest.svg';
  static const starFilled = '$_dir/star_filled.svg';
  static const starEmpty = '$_dir/star_empty.svg';
  static const crown = '$_dir/crown.svg';
  static const podium = '$_dir/podium.svg';
  static const streakFlame = '$_dir/streak_flame.svg';
  static const diamond = '$_dir/diamond.svg';
  static const xpBolt = '$_dir/xp_bolt.svg';
  static const hintBulb = '$_dir/hint_bulb.svg';
  static const statusCorrect = '$_dir/status_correct.svg';
  static const statusWrong = '$_dir/status_wrong.svg';
  static const statusBlank = '$_dir/status_blank.svg';
  static const shieldVerify = '$_dir/shield_verify.svg';

  // Onboarding
  static const onboardingLevelChart = '$_dir/onboarding_level_chart.svg';
  static const onboardingGoalSun = '$_dir/onboarding_goal_sun.svg';

  // Achievements
  static const _achDir = '$_dir/achievements';
  static const achQuiz = '$_achDir/ach_quiz.svg';
  static const achPerfect = '$_achDir/ach_perfect.svg';
  static const achStars = '$_achDir/ach_stars.svg';
  static const achTopics = '$_achDir/ach_topics.svg';
  static const achLeague = '$_achDir/ach_league.svg';
  static const achGoal = '$_achDir/ach_goal.svg';
  static const achFix = '$_achDir/ach_fix.svg';
  static const achChest = '$_achDir/ach_chest.svg';
}

/// Renders a crisp multi-tone vector SVG icon from [AppIconAssets].
class AppSvgIcon extends StatelessWidget {
  const AppSvgIcon(
    this.asset, {
    super.key,
    this.size = 24,
    this.color,
    this.blendMode = BlendMode.modulate,
    this.semanticLabel,
  });

  final String asset;
  final double size;
  final Color? color;
  final BlendMode blendMode;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final svg = SvgPicture.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      colorFilter: color != null ? ColorFilter.mode(color!, blendMode) : null,
      semanticsLabel: semanticLabel,
    );
    if (semanticLabel == null) {
      return ExcludeSemantics(child: svg);
    }
    return svg;
  }
}
