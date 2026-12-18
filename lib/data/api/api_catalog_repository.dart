import 'dart:math' as math;

import 'package:hazirol_mobile/core/design_system/subject_visuals.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/network/json_read.dart';
import 'package:hazirol_mobile/data/api/api_progress_repository.dart';
import 'package:hazirol_mobile/data/models/exam_track.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/data/models/topic.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/catalog_repository.dart';

class ApiCatalogRepository implements CatalogRepository {
  ApiCatalogRepository({
    required ApiClient client,
    required AuthRepository auth,
    required ApiProgressRepository progressRepository,
  })  : _client = client,
        _auth = auth,
        _progress = progressRepository {
    _cachedSessionScope = _currentScope;
    _auth.changes.addListener(_onAuthChanged);
  }

  final ApiClient _client;
  final AuthRepository _auth;
  final ApiProgressRepository _progress;

  List<ExamTrack> _tracks = const [];
  final Map<String, List<Topic>> _topicsByTrackAndSubject = {};
  String? _cachedSessionScope;
  Future<List<Subject>>? _subjectsInFlight;
  String? _subjectsInFlightScope;
  final Map<String, ({String scope, Future<List<Topic>> future})>
      _topicsInFlight = {};

  String? get _currentScope {
    final user = _auth.currentUser;
    if (user == null) return null;
    return '${user.id}:${user.activeTrackId}';
  }

  void _onAuthChanged() {
    final nextScope = _currentScope;
    if (nextScope == _cachedSessionScope) return;
    _cachedSessionScope = nextScope;
    _topicsByTrackAndSubject.clear();
    _topicsInFlight.clear();
    _subjectsInFlight = null;
    _subjectsInFlightScope = null;
    if (nextScope == null) {
      _tracks = const [];
    }
  }

  void dispose() {
    _auth.changes.removeListener(_onAuthChanged);
  }

  @override
  List<ExamTrack> get cachedTracks => _tracks;

  @override
  ExamTrack? trackById(String trackId) {
    if (trackId.isEmpty) return null;
    for (final t in _tracks) {
      if (t.id == trackId) return t;
    }
    return null;
  }

  @override
  Future<List<ExamTrack>> getTracks() async {
    if (!_auth.isAuthenticated) return _tracks;
    final list = await _client.getList(ApiConstants.catalogTracks, auth: true);
    final rawTracks = jList(list, _CatalogTrackDto.fromJson)
      ..sort((a, b) => a.ordinal.compareTo(b.ordinal));

    _tracks = [
      for (final t in rawTracks)
        _mapTrack(t),
    ];
    return _tracks;
  }

  @override
  Future<List<Subject>> getSubjects() {
    final scope = _currentScope;
    final existing = _subjectsInFlight;
    if (existing != null && _subjectsInFlightScope == scope) {
      return existing;
    }
    final future = _fetchSubjects(scope);
    _subjectsInFlight = future;
    _subjectsInFlightScope = scope;
    return future.whenComplete(() {
      if (identical(_subjectsInFlight, future)) {
        _subjectsInFlight = null;
        _subjectsInFlightScope = null;
      }
    });
  }

  Future<List<Subject>> _fetchSubjects(String? expectedScope) async {
    if (!_auth.isAuthenticated || expectedScope == null) return const [];
    if (_cachedSessionScope != expectedScope) {
      _cachedSessionScope = expectedScope;
      _topicsByTrackAndSubject.clear();
    }

    final results = await Future.wait<dynamic>([
      _client.getList(ApiConstants.subjects, auth: true),
      _progress.ensureOverviewSynced(),
      if (_tracks.isEmpty)
        getTracks().catchError((Object _) => const <ExamTrack>[])
      else
        Future.value(_tracks),
    ]);
    if (_currentScope != expectedScope) return const [];

    final subjectList = jList(results[0], _SubjectDto.fromJson)
      ..sort((a, b) => a.ordinal.compareTo(b.ordinal));

    await Future.wait([
      for (final s in subjectList)
        if (_progress.cachedTopicsForSubject(s.id) == null)
          _progress.loadSubjectTopics(s.id, expectedKey: expectedScope),
    ]);
    if (_currentScope != expectedScope) return const [];

    return [
      for (final dto in subjectList) _mapSubject(dto),
    ];
  }

  @override
  Future<List<Topic>> getTopics(String subjectId) {
    final scope = _currentScope;
    final existing = _topicsInFlight[subjectId];
    if (existing != null && existing.scope == scope) {
      return existing.future;
    }
    final future = _fetchTopics(subjectId, scope);
    _topicsInFlight[subjectId] = (scope: scope ?? '', future: future);
    return future.whenComplete(() {
      if (identical(_topicsInFlight[subjectId]?.future, future)) {
        _topicsInFlight.remove(subjectId);
      }
    });
  }

  Future<List<Topic>> _fetchTopics(
    String subjectId,
    String? expectedScope,
  ) async {
    if (!_auth.isAuthenticated || expectedScope == null) return const [];
    if (_cachedSessionScope != expectedScope) {
      _cachedSessionScope = expectedScope;
      _topicsByTrackAndSubject.clear();
    }

    final results = await Future.wait<dynamic>([
      _client.getList(ApiConstants.subjectTopics(subjectId), auth: true),
      _progress.loadSubjectTopics(subjectId, expectedKey: expectedScope),
      _progress.ensureOverviewSynced(),
    ]);
    if (_currentScope != expectedScope) return const [];

    final topicDtos = jList(results[0], _TopicDto.fromJson)
      ..sort((a, b) => a.ordinal.compareTo(b.ordinal));
    final topicProgressList = results[1] as List<TopicProgressData>;
    final progressByTopicId = {
      for (final tp in topicProgressList) tp.topicId: tp,
    };

    final quizLists = await Future.wait([
      for (final t in topicDtos)
        t.accessible
            ? _safeGetQuizzes(t.id)
            : Future.value(const <_QuizDto>[]),
    ]);
    if (_currentScope != expectedScope) return const [];

    final mapped = <Topic>[
      for (var i = 0; i < topicDtos.length; i++)
        _mapTopic(
          topicDtos[i],
          progressByTopicId[topicDtos[i].id],
          quizLists[i],
        ),
    ];

    if (_currentScope == expectedScope) {
      _topicsByTrackAndSubject[subjectId] = mapped;
    }
    return mapped;
  }

  @override
  Future<RecommendedStudy?> getRecommendedStudy() async {
    if (!_auth.isAuthenticated) return null;
    final subjects = await getSubjects();
    if (subjects.isEmpty) return null;

    final card = _progress.continueCard ?? await _progress.fetchHome();
    if (card?.subjectId != null) {
      final matchingSubject = subjects.cast<Subject?>().firstWhere(
            (s) => s?.id == card!.subjectId,
            orElse: () => null,
          );
      if (matchingSubject != null) {
        final topics = await getTopics(matchingSubject.id);
        if (card?.topicId != null) {
          final matchingTopic = topics.cast<Topic?>().firstWhere(
                (t) => t?.id == card!.topicId,
                orElse: () => null,
              );
          if (matchingTopic != null &&
              matchingTopic.status != TopicStatus.locked) {
            return RecommendedStudy(
              subject: matchingSubject,
              topic: matchingTopic,
            );
          }
        } else {
          final openInCardSubject = topics.cast<Topic?>().firstWhere(
                (t) =>
                    t != null &&
                    !t.isCompleted &&
                    t.status != TopicStatus.locked,
                orElse: () => null,
              );
          if (openInCardSubject != null) {
            return RecommendedStudy(
              subject: matchingSubject,
              topic: openInCardSubject,
            );
          }
        }
      }
    }

    final lastSubjectId = _progress.getLastSubjectId();
    if (lastSubjectId != null) {
      final lastSubject = subjects.cast<Subject?>().firstWhere(
            (s) => s?.id == lastSubjectId,
            orElse: () => null,
          );
      if (lastSubject != null) {
        final topics = await getTopics(lastSubject.id);
        final nextInSubject = topics.cast<Topic?>().firstWhere(
              (t) =>
                  t != null &&
                  !t.isCompleted &&
                  t.status != TopicStatus.locked,
              orElse: () => null,
            );
        if (nextInSubject != null) {
          return RecommendedStudy(subject: lastSubject, topic: nextInSubject);
        }
      }
    }

    for (final subject in subjects) {
      final topics = await getTopics(subject.id);
      final openTopic = topics.cast<Topic?>().firstWhere(
            (t) =>
                t != null &&
                !t.isCompleted &&
                t.status != TopicStatus.locked,
            orElse: () => null,
          );
      if (openTopic != null) {
        return RecommendedStudy(subject: subject, topic: openTopic);
      }
    }

    final firstSubject = subjects.first;
    final firstTopics = await getTopics(firstSubject.id);
    final firstUnlocked = firstTopics.cast<Topic?>().firstWhere(
          (t) => t != null && t.status != TopicStatus.locked,
          orElse: () => null,
        );
    if (firstUnlocked == null) return null;
    return RecommendedStudy(subject: firstSubject, topic: firstUnlocked);
  }

  Future<List<_QuizDto>> _safeGetQuizzes(String topicId) async {
    try {
      final list = await _client.getList(
        ApiConstants.topicQuizzes(topicId),
        auth: true,
      );
      return jList(list, _QuizDto.fromJson)
        ..sort((a, b) {
          final byOrdinal = a.ordinal.compareTo(b.ordinal);
          return byOrdinal != 0
              ? byOrdinal
              : a.variantOrdinal.compareTo(b.variantOrdinal);
        });
    } on ApiException catch (e) {
      if (e.status == 403 || e.status == 404) return const [];
      rethrow;
    }
  }

  ExamTrack _mapTrack(_CatalogTrackDto dto) {
    final visuals = CatalogVisuals.resolveTrack(
      code: dto.code,
      name: dto.name,
      ordinal: dto.ordinal,
    );
    return ExamTrack(
      id: dto.id,
      code: dto.code,
      name: dto.name,
      subtitle: visuals.subtitle,
      accentKey: visuals.accentKey,
      iconKey: visuals.iconKey,
      ordinal: dto.ordinal,
    );
  }

  Subject _mapSubject(_SubjectDto dto) {
    final visuals = CatalogVisuals.resolveSubject(
      code: dto.code,
      name: dto.name,
      ordinal: dto.ordinal,
    );
    final overview = _progress.overviewForSubject(dto.id);
    final topicProgress = _progress.cachedTopicsForSubject(dto.id) ?? const [];
    final cachedTopics = _topicsByTrackAndSubject[dto.id];

    final topicCount = math.max(
      overview?.totalTopics ?? 0,
      math.max(topicProgress.length, cachedTopics?.length ?? 0),
    );
    final completedTopics = overview != null
        ? overview.completedTopics
        : topicProgress.where((t) => t.completed).length;

    var earnedStars = 0;
    if (topicProgress.isNotEmpty) {
      for (final tp in topicProgress) {
        final best = tp.bestQuizScorePct;
        if (best != null) {
          earnedStars += QuizAttemptResult.starsForScore(best.round());
        }
      }
    } else if (cachedTopics != null) {
      earnedStars = cachedTopics.fold<int>(0, (sum, t) => sum + t.earnedStars);
    }

    return Subject(
      id: dto.id,
      code: dto.code,
      name: dto.name,
      description: visuals.description,
      accentKey: visuals.accentKey,
      iconKey: visuals.iconKey,
      ordinal: dto.ordinal,
      topicCount: topicCount,
      completedTopics: completedTopics,
      earnedStars: earnedStars,
      maxStars: topicCount * 3,
    );
  }

  Topic _mapTopic(
    _TopicDto dto,
    TopicProgressData? tp,
    List<_QuizDto> quizDtos,
  ) {
    final mappedQuizzes = [
      for (final q in quizDtos)
        () {
          final record = _progress.getQuizProgress(q.id);
          return QuizSummary(
            id: q.id,
            topicId: dto.id,
            title: q.title,
            questionCount: q.questionCount,
            estimatedMinutes: q.durationMinutes ??
                math.max(3, (q.questionCount * 1.2).round()),
            bestScorePercent: record?.bestScorePercent,
            earnedStars: record?.earnedStars ?? 0,
            isAccessible: q.accessible,
            denyReason: q.denyReason,
          );
        }(),
    ];

    final attemptedInQuizzes = mappedQuizzes.any((q) => q.isAttempted);
    final allQuizzesPassed = mappedQuizzes.isNotEmpty &&
        mappedQuizzes.every((q) => (q.bestScorePercent ?? 0) >= 70);

    final status = !dto.accessible
        ? TopicStatus.locked
        : (tp?.completed == true || allQuizzesPassed)
            ? TopicStatus.completed
            : ((tp?.quizAttempts ?? 0) > 0 || attemptedInQuizzes)
                ? TopicStatus.inProgress
                : TopicStatus.open;

    final maxQuizBest = mappedQuizzes
        .map((q) => q.bestScorePercent)
        .whereType<int>()
        .fold<int?>(null, (best, v) => best == null || v > best ? v : best);

    final bestScore = tp?.bestQuizScorePct?.round() ?? maxQuizBest;

    final earnedStars = bestScore != null
        ? QuizAttemptResult.starsForScore(bestScore)
        : (mappedQuizzes.isNotEmpty &&
                mappedQuizzes.any((q) => q.earnedStars > 0)
            ? mappedQuizzes
                .map((q) => q.earnedStars)
                .fold<int>(0, math.max)
            : 0);

    final totalQuestions = mappedQuizzes.fold<int>(
      0,
      (sum, q) => sum + q.questionCount,
    );
    final subtitle = !dto.accessible
        ? 'Bu mövzu hazırkı plana daxil deyil'
        : mappedQuizzes.isNotEmpty
            ? '${mappedQuizzes.length} test variantı • $totalQuestions sual'
            : bestScore != null
                ? 'Ən yaxşı nəticə: $bestScore%'
                : 'Mövzu ${dto.ordinal} üzrə məşq sualları';

    return Topic(
      id: dto.id,
      subjectId: dto.subjectId,
      title: dto.name,
      subtitle: subtitle,
      ordinal: dto.ordinal,
      quizzes: mappedQuizzes,
      status: status,
      bestScorePercent: bestScore,
      earnedStars: earnedStars,
    );
  }
}

class _CatalogTrackDto {
  const _CatalogTrackDto({
    required this.id,
    required this.code,
    required this.name,
    required this.ordinal,
  });

  final String id;
  final String code;
  final String name;
  final int ordinal;

  factory _CatalogTrackDto.fromJson(Map<String, dynamic> json) =>
      _CatalogTrackDto(
        id: jStr(json['id']) ?? '',
        code: jStr(json['code']) ?? '',
        name: jStr(json['name']) ?? '',
        ordinal: jInt(json['ordinal']),
      );
}

class _SubjectDto {
  const _SubjectDto({
    required this.id,
    required this.code,
    required this.name,
    required this.ordinal,
  });

  final String id;
  final String code;
  final String name;
  final int ordinal;

  factory _SubjectDto.fromJson(Map<String, dynamic> json) => _SubjectDto(
        id: jStr(json['id']) ?? '',
        code: jStr(json['code']) ?? '',
        name: jStr(json['name']) ?? '',
        ordinal: jInt(json['ordinal']),
      );
}

class _TopicDto {
  const _TopicDto({
    required this.id,
    required this.subjectId,
    required this.name,
    required this.ordinal,
    required this.accessible,
  });

  final String id;
  final String subjectId;
  final String name;
  final int ordinal;
  final bool accessible;

  factory _TopicDto.fromJson(Map<String, dynamic> json) => _TopicDto(
        id: jStr(json['id']) ?? '',
        subjectId: jStr(json['subjectId']) ?? '',
        name: jStr(json['name']) ?? '',
        ordinal: jInt(json['ordinal']),
        accessible: jBool(json['accessible'], true),
      );
}

class _QuizDto {
  const _QuizDto({
    required this.id,
    required this.title,
    required this.variantOrdinal,
    required this.ordinal,
    required this.questionCount,
    required this.durationMinutes,
    required this.accessible,
    this.denyReason,
  });

  final String id;
  final String title;
  final int variantOrdinal;
  final int ordinal;
  final int questionCount;
  final int? durationMinutes;
  final bool accessible;
  final String? denyReason;

  factory _QuizDto.fromJson(Map<String, dynamic> json) {
    final paywall = jMap(json['paywall']);
    return _QuizDto(
      id: jStr(json['id']) ?? '',
      title: jStr(json['title']) ?? '',
      variantOrdinal: jInt(json['variantOrdinal']),
      ordinal: jInt(json['ordinal']),
      questionCount: jInt(json['questionCount']),
      durationMinutes: jIntOrNull(json['durationMinutes']),
      accessible: jBool(json['accessible'], true),
      denyReason: jStr(paywall?['reason']),
    );
  }
}
