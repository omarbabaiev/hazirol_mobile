import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_quiz_repository.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/features/quiz/quiz_screen.dart';

class ResumeAttemptCard extends StatefulWidget {
  const ResumeAttemptCard(
      {super.key,
      required this.attempt,
      this.subject,
      this.title,
      this.topicTitle,
      this.replace = false,
      this.onAbandoned});
  final ActiveAttempt attempt;
  final Subject? subject;
  final String? title;
  final String? topicTitle;
  final bool replace;
  final VoidCallback? onAbandoned;

  @override
  State<ResumeAttemptCard> createState() => _ResumeAttemptCardState();
}

class _ResumeAttemptCardState extends State<ResumeAttemptCard> {
  bool _abandoning = false;

  Future<void> _abandon(ApiQuizRepository repo) async {
    if (_abandoning) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yarımçıq cəhdi ləğv et'),
        content: const Text(
          'Yarımçıq test bağlanacaq və yeni testə başlaya biləcəksən. Davam edilsin?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Xeyr'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ləğv et'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() => _abandoning = true);
    try {
      await repo.abandonAttempt(widget.attempt.id);
      if (mounted) widget.onAbandoned?.call();
    } on ApiException catch (e) {
      if (mounted) showIziNotice(context, e.message);
    } catch (_) {
      if (mounted) {
        showIziNotice(context, 'Cəhd ləğv edilmədi. Yenidən cəhd et.');
      }
    } finally {
      if (mounted) setState(() => _abandoning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final attempt = widget.attempt;
    final subject = widget.subject;
    final repo = AppScope.of(context).quizRepository;
    if (repo is! ApiQuizRepository) return const SizedBox.shrink();
    final name = widget.title ??
        switch (attempt.format) {
          'MISTAKE_REVIEW' => 'Səhv təkrarı',
          'WEAK_TOPIC_REVIEW' => 'Zəif mövzuların təkrarı',
          'GENERAL_MOCK' => 'Ümumi sınaq',
          'SUBJECT_MOCK' => 'Fənn sınağı',
          'TOPIC_MOCK' => 'Mövzu sınağı',
          'CUSTOM_PRACTICE' => 'Fərdi məşq',
          'DIAGNOSTIC' => 'Diaqnostik test',
          _ => 'Test',
        };
    final label = [if (subject != null) subject.name, name].join(' · ');
    final count = attempt.total > 0
        ? '${attempt.answered}/${attempt.total}'
        : '${attempt.answered}';
    return ResumeCard(
        label: label,
        count: count,
        onAbandon: widget.onAbandoned == null || _abandoning
            ? null
            : () => _abandon(repo),
        onPressed: () {
          if (ModalRoute.isCurrentOf(context) != true) return;
          final route = MaterialPageRoute<void>(
              builder: (_) => QuizScreen(
                    subject: subject ??
                        Subject(
                            id: attempt.subjectId,
                            code: '',
                            name: name,
                            description: '',
                            accentKey: 'general',
                            iconKey: 'general',
                            ordinal: 0,
                            topicCount: 0),
                    quizId: attempt.quizId,
                    topicId: attempt.topicId,
                    topicTitle: widget.topicTitle,
                    quizTitle: name,
                    isSpacedReview: attempt.format.endsWith('_REVIEW') ||
                        attempt.quizId.isEmpty,
                    sessionLoader: () => repo.resume(attempt),
                  ));
          if (widget.replace) {
            Navigator.of(context).pushReplacement(route);
          } else {
            Navigator.of(context).push(route);
          }
        });
  }
}

class ResumeCard extends StatelessWidget {
  const ResumeCard(
      {super.key,
      required this.label,
      required this.count,
      required this.onPressed,
      this.onAbandon});
  final String label, count;
  final VoidCallback onPressed;
  final VoidCallback? onAbandon;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.primary, width: 2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Qaldığın yerdən davam et', style: text.titleLarge),
        const SizedBox(height: 6),
        Text('$label · $count sual cavablandırılıb',
            style: text.bodyMedium?.copyWith(color: p.muted)),
        const SizedBox(height: 12),
        TactileButton(label: 'Davam et', height: 48, onPressed: onPressed),
        if (onAbandon != null) ...[
          const SizedBox(height: 6),
          TextButton(
            onPressed: onAbandon,
            child: const Text('Yarımçıq cəhdi ləğv et'),
          ),
        ],
      ]),
    );
  }
}
