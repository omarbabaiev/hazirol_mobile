import 'package:hazirol_mobile/core/constants/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/data/models/json_read.dart';
import 'package:hazirol_mobile/data/models/progress_api_models.dart';

class ProgressRepository {
  ProgressRepository(this._client);

  final ApiClient _client;

  Future<ProgressOverview> getOverview() async {
    final json = await _client.get(ApiConstants.progressOverview, auth: true);
    return json == null
        ? const ProgressOverview()
        : ProgressOverview.fromJson(json);
  }

  Future<List<TopicProgressApi>> getSubjectTopics(String subjectId) async {
    final list = await _client.getList(
      ApiConstants.progressSubjectTopics(subjectId),
      auth: true,
    );
    return jList(list, TopicProgressApi.fromJson)
      ..sort((a, b) => a.ordinal.compareTo(b.ordinal));
  }

  Future<ProgressStatistics> getStatistics({
    String? subjectId,
    int? days,
  }) async {
    final json = await _client.get(
      ApiConstants.progressStatistics,
      auth: true,
      query: {
        if (subjectId != null) 'subjectId': subjectId,
        if (days != null) 'days': '$days',
      },
    );
    return json == null
        ? const ProgressStatistics()
        : ProgressStatistics.fromJson(json);
  }

  Future<ProgressAnalytics> getAnalytics() async {
    final json = await _client.get(ApiConstants.progressAnalytics, auth: true);
    return json == null
        ? const ProgressAnalytics()
        : ProgressAnalytics.fromJson(json);
  }

  Future<ScorePrediction> getPrediction() async {
    final json = await _client.get(ApiConstants.progressPrediction, auth: true);
    return json == null
        ? const ScorePrediction()
        : ScorePrediction.fromJson(json);
  }

  Future<DailyPlan> getDailyPlan() async {
    final json = await _client.get(ApiConstants.progressDailyPlan, auth: true);
    return json == null ? const DailyPlan() : DailyPlan.fromJson(json);
  }

  Future<ExamPrep> getExamPrep() async {
    final json = await _client.get(ApiConstants.progressExamPrep, auth: true);
    return json == null ? const ExamPrep() : ExamPrep.fromJson(json);
  }

  Future<ExamGoal> getGoal() async {
    final json = await _client.get(ApiConstants.progressGoal, auth: true);
    return json == null ? const ExamGoal() : ExamGoal.fromJson(json);
  }

  Future<ExamGoal> updateGoal({int? targetScorePct, DateTime? examDate}) async {
    final json = await _client.put(
      ApiConstants.progressGoal,
      auth: true,
      body: {
        if (targetScorePct != null) 'targetScorePct': targetScorePct,
        if (examDate != null) 'examDate': formatApiDate(examDate),
      },
    );
    return json == null ? const ExamGoal() : ExamGoal.fromJson(json);
  }
}
