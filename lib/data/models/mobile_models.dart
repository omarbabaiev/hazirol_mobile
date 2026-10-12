import 'package:hazirol_mobile/data/models/entitlement_models.dart';
import 'package:hazirol_mobile/data/models/json_read.dart';

/// `BannerView`.
class AppBanner {
  final String id;

  /// HOME_TOP | HOME_FEED | RESULT | PAYWALL
  final String placement;
  final String title;
  final String? body;
  final String? imageUrl;
  final String? deepLink;
  final String? campaign;

  const AppBanner({
    required this.id,
    required this.placement,
    required this.title,
    this.body,
    this.imageUrl,
    this.deepLink,
    this.campaign,
  });

  factory AppBanner.fromJson(Map<String, dynamic> json) => AppBanner(
        id: jStr(json['id']) ?? '',
        placement: jStr(json['placement']) ?? '',
        title: jStr(json['title']) ?? '',
        body: jStr(json['body']),
        imageUrl: jStr(json['imageUrl']),
        deepLink: jStr(json['deepLink']),
        campaign: jStr(json['campaign']),
      );
}

/// `ContinueCard`.
class HomeContinueCard {
  /// IN_PROGRESS | NEXT_TOPIC
  final String kind;
  final String? attemptId;
  final String? quizId;
  final String? format;
  final String title;
  final String? subjectId;
  final String? topicId;
  final int questionCount;
  final int answeredCount;
  final DateTime? expiresAt;

  const HomeContinueCard({
    required this.kind,
    this.attemptId,
    this.quizId,
    this.format,
    required this.title,
    this.subjectId,
    this.topicId,
    this.questionCount = 0,
    this.answeredCount = 0,
    this.expiresAt,
  });

  factory HomeContinueCard.fromJson(Map<String, dynamic> json) =>
      HomeContinueCard(
        kind: jStr(json['kind']) ?? 'NEXT_TOPIC',
        attemptId: jStr(json['attemptId']),
        quizId: jStr(json['quizId']),
        format: jStr(json['format']),
        title: jStr(json['title']) ?? '',
        subjectId: jStr(json['subjectId']),
        topicId: jStr(json['topicId']),
        questionCount: jInt(json['questionCount']),
        answeredCount: jInt(json['answeredCount']),
        expiresAt: jDate(json['expiresAt']),
      );

  bool get isInProgress => kind == 'IN_PROGRESS';
}

/// Active direction on `/mobile/home` (`Track`).
class HomeTrack {
  final String trackId;
  final String code;
  final String name;

  const HomeTrack({
    required this.trackId,
    required this.code,
    required this.name,
  });

  factory HomeTrack.fromJson(Map<String, dynamic> json) => HomeTrack(
        trackId: jStr(json['trackId']) ?? '',
        code: jStr(json['code']) ?? '',
        name: jStr(json['name']) ?? '',
      );
}

/// `HomeView` from `/mobile/home`.
class MobileHome {
  final HomeTrack? track;
  final PlanTier planTier;
  final String? planSubjectId;
  final DateTime? planExpiresAt;
  final HomeContinueCard? continueCard;
  final int totalTopics;
  final int completedTopics;
  final int answeredCount;
  final double accuracyPct;
  final int streakCurrent;
  final int streakLongest;
  final bool activeToday;
  final int? nextMilestone;
  final int xpTotal;
  final String? rankLabel;
  final int? nextXpThreshold;
  final int? lastXpGain;
  final DateTime? examDate;
  final int? daysUntilExam;
  final int? targetScorePct;
  final int mistakesNotFixed;
  final int mistakesDue;
  final bool adsEnabled;
  final List<AppBanner> banners;

  const MobileHome({
    this.track,
    this.planTier = PlanTier.free,
    this.planSubjectId,
    this.planExpiresAt,
    this.continueCard,
    this.totalTopics = 0,
    this.completedTopics = 0,
    this.answeredCount = 0,
    this.accuracyPct = 0,
    this.streakCurrent = 0,
    this.streakLongest = 0,
    this.activeToday = false,
    this.nextMilestone,
    this.xpTotal = 0,
    this.rankLabel,
    this.nextXpThreshold,
    this.lastXpGain,
    this.examDate,
    this.daysUntilExam,
    this.targetScorePct,
    this.mistakesNotFixed = 0,
    this.mistakesDue = 0,
    this.adsEnabled = false,
    this.banners = const [],
  });

  factory MobileHome.fromJson(Map<String, dynamic> json) {
    final plan = jMap(json['plan']);
    final progress = jMap(json['progress']);
    final streak = jMap(json['streak']);
    final xp = jMap(json['xp']);
    final exam = jMap(json['exam']);
    final mistakes = jMap(json['mistakes']);
    final card = jMap(json['continueCard']);
    final track = jMap(json['track']);
    return MobileHome(
      track: track == null ? null : HomeTrack.fromJson(track),
      planTier: PlanTier.fromApi(plan?['tier']),
      planSubjectId: jStr(plan?['subjectId']),
      planExpiresAt: jDate(plan?['expiresAt']),
      continueCard: card == null ? null : HomeContinueCard.fromJson(card),
      totalTopics: jInt(progress?['totalTopics']),
      completedTopics: jInt(progress?['completedTopics']),
      answeredCount: jInt(progress?['answeredCount']),
      accuracyPct: jDouble(progress?['accuracyPct']),
      streakCurrent: jInt(streak?['current']),
      streakLongest: jInt(streak?['longest']),
      activeToday: jBool(streak?['activeToday']),
      nextMilestone: jIntOrNull(streak?['nextMilestone']),
      xpTotal: jInt(xp?['total']),
      rankLabel: jStr(xp?['rankLabel']),
      nextXpThreshold: jIntOrNull(xp?['nextThreshold']),
      lastXpGain: jIntOrNull(xp?['lastGain']),
      examDate: jDate(exam?['examDate']),
      daysUntilExam: jIntOrNull(exam?['daysUntilExam']),
      targetScorePct: jIntOrNull(exam?['targetScorePct']),
      mistakesNotFixed: jInt(mistakes?['notFixed']),
      mistakesDue: jInt(mistakes?['dueReviews']),
      adsEnabled: jBool(json['adsEnabled']),
      banners: jList(json['banners'], AppBanner.fromJson),
    );
  }
}
