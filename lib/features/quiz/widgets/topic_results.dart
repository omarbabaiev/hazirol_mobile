import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/models/topic.dart';

class TopicResults extends StatelessWidget {
  const TopicResults(
      {super.key, required this.result, this.topic, this.onReview});
  final QuizAttemptResult result;
  final Topic? topic;
  final VoidCallback? onReview;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final scores = result.topicScores.isNotEmpty
        ? result.topicScores
        : [
            if (topic != null &&
                topic!.id == result.topicId &&
                result.totalCount > 0)
              TopicScore(
                  topicId: result.topicId,
                  title: topic!.title,
                  correct: result.correctCount,
                  total: result.totalCount,
                  percent: result.scorePercent),
          ];
    final titles = {
      if (topic != null) topic!.id: topic!.title,
      for (final score in scores)
        if (score.topicId.isNotEmpty && score.title.isNotEmpty)
          score.topicId: score.title,
    };
    final tips = <String>[];
    for (final priority in [true, false]) {
      for (final tip
          in result.recommendations.where((r) => r.highPriority == priority)) {
        final message = [
          if (titles[tip.topicId] != null) titles[tip.topicId]!,
          if (tip.reason.isNotEmpty) tip.reason,
          if (tip.questionCount > 0) '${tip.questionCount} sual həll et',
        ].join(' · ');
        if (message.isNotEmpty && !tips.contains(message)) tips.add(message);
      }
    }
    if (tips.isEmpty && scores.isNotEmpty && scores.first.percent < 100) {
      final title = titles[scores.first.topicId] ?? scores.first.title;
      if (title.isNotEmpty) {
        tips.add(
            'Əvvəlcə «$title» mövzusunu təkrarla, sonra sualları yenidən həll et.');
      }
    }
    if (scores.isEmpty && tips.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: p.border, width: 1.5)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (scores.isNotEmpty)
          Text('Mövzular üzrə nəticə', style: text.titleLarge),
        for (final score in scores) ...[
          const SizedBox(height: 12),
          Text(
              titles[score.topicId] ??
                  (score.title.isEmpty ? 'Mövzu' : score.title),
              style: text.titleMedium),
          const SizedBox(height: 6),
          LinearProgressIndicator(
              value: score.percent / 100,
              color: p.primary,
              backgroundColor: p.border,
              minHeight: 7,
              borderRadius: BorderRadius.circular(6)),
          const SizedBox(height: 4),
          Text(
              [
                if (score.total > 0) '${score.correct}/${score.total} düzgün',
                '${score.percent}%'
              ].join(' · '),
              style: text.labelLarge?.copyWith(color: p.muted)),
        ],
        if (tips.isNotEmpty) ...[
          if (scores.isNotEmpty) const Divider(height: 28),
          Text('Sənə tövsiyə', style: text.titleLarge),
          for (final tip in tips)
            Padding(padding: const EdgeInsets.only(top: 8), child: Text(tip)),
          if (onReview != null) ...[
            const SizedBox(height: 12),
            TactileButton(
                label: 'Zəif mövzuları təkrarla', onPressed: onReview),
          ],
        ],
      ]),
    );
  }
}
