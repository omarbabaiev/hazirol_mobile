import 'package:hazirol_mobile/core/design_system/widgets/reward_reveal.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/data/models/topic.dart';
import 'package:hazirol_mobile/features/topics/widgets/duo_path_decor.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_back_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_panel_skeletons.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_option_card.dart';
import 'package:hazirol_mobile/data/api/api_catalog_repository.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/data/mock/exam_bank.dart';
import 'package:hazirol_mobile/data/mock/exam_ledger.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/features/quiz/quiz_screen.dart';
import 'package:hazirol_mobile/features/shop/diamond_sheet.dart';

part 'exam_session.dart';
part 'exam_result.dart';

LocalRewardRepository _wallet(BuildContext context) =>
    AppScope.of(context).rewards as LocalRewardRepository;

String _date(DateTime instant) {
  final d = BakuClock.calendar(instant);
  String two(int i) => i.toString().padLeft(2, '0');
  return '${two(d.day)}.${two(d.month)}.${d.year} · ${two(d.hour)}:${two(d.minute)}';
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 12),
      child: Semantics(
          header: true,
          child: Text(text, style: Theme.of(context).textTheme.titleLarge)));
}

Future<bool> _confirm(BuildContext context, String title, String detail,
        String action) async =>
    await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                title: Text(title),
                scrollable: true,
                content: Text(detail),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('İmtina et')),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: Text(action))
                ])) ??
    false;

String cupLabel(int count) => switch (count) {
      25 => 'Taclı qızıl kubok',
      >= 20 => 'Qızıl kubok',
      >= 18 => 'Gümüş kubok',
      >= 15 => 'Bürünc kubok',
      _ => 'Kubok üçün ən azı 15 düzgün cavab'
    };

class _ApiSubjectMockCup extends StatelessWidget {
  const _ApiSubjectMockCup({
    required this.subjectId,
    required this.trophy,
  });

  final String subjectId;
  final DuoPathTrophyNode trophy;

  @override
  Widget build(BuildContext context) {
    return DuoPathTrophyNode(
      key: ValueKey('api_cup/$subjectId'),
      unitNumber: trophy.unitNumber,
      completed: trophy.completed,
      accent: trophy.accent,
      label: 'Fənn sınaqları',
      onTap: () => _openMocks(context),
    );
  }

  Future<void> _openMocks(BuildContext context) async {
    final deps = AppScope.of(context);
    final catalog = deps.catalogRepository;
    if (catalog is! ApiCatalogRepository) return;
    late final mocksFuture = catalog.getSubjectMocks(subjectId);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheet) => FutureBuilder<List<QuizSummary>>(
        future: mocksFuture,
        builder: (ctx, snap) {
          final text = Theme.of(ctx).textTheme;
          final palette = ctx.palette;
          if (snap.hasError) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const HazirolMascot(mood: MascotMood.offline, size: 84),
                    const SizedBox(height: 12),
                    Text('Sınaqlar yüklənmədi.', style: text.titleMedium),
                    const SizedBox(height: 16),
                    TactileButton(
                      label: 'Bağla',
                      variant: TactileButtonVariant.neutral,
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
            );
          }
          final mocks = snap.data ?? const <QuizSummary>[];
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const HazirolMascot(mood: MascotMood.examReady, size: 80),
                  const SizedBox(height: 8),
                  Text('Fənn sınaqları',
                      style: text.headlineSmall, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  if (snap.connectionState == ConnectionState.waiting)
                    const IziExamListSkeleton()
                  else if (mocks.isEmpty)
                    Text(
                      'Bu fənn üzrə hazırda aktiv sınaq mövcud deyil.',
                      textAlign: TextAlign.center,
                      style: text.bodyMedium?.copyWith(color: palette.muted),
                    )
                  else
                    for (final mock in mocks) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: palette.border, width: 1.5),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(mock.title, style: text.titleMedium),
                            const SizedBox(height: 4),
                            Text(
                              '${mock.questionCount} sual · ${mock.estimatedMinutes} dəq'
                              '${mock.bestScorePercent != null ? ' · Ən yaxşı: ${mock.bestScorePercent}%' : ''}',
                              style: text.bodySmall
                                  ?.copyWith(color: palette.muted),
                            ),
                            const SizedBox(height: 10),
                            TactileButton(
                              label: mock.isAccessible ? 'Başla' : 'Bağlıdır',
                              height: 48,
                              variant: mock.isAccessible
                                  ? TactileButtonVariant.primary
                                  : TactileButtonVariant.neutral,
                              onPressed: mock.isAccessible
                                  ? () {
                                      Navigator.pop(ctx);
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => QuizScreen(
                                            quizId: mock.id,
                                            topicId: mock.topicId,
                                            subject: Subject(
                                              id: subjectId,
                                              code: subjectId,
                                              name: 'Sınaq',
                                              description: '',
                                              accentKey: 'general',
                                              iconKey: 'general',
                                              ordinal: 0,
                                              topicCount: 0,
                                              completedTopics: 0,
                                              earnedStars: 0,
                                              maxStars: 0,
                                            ),
                                            quizTitle: mock.title,
                                          ),
                                        ),
                                      );
                                    }
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class PathExamCup extends StatelessWidget {
  const PathExamCup(
      {super.key,
      required this.subject,
      required this.topics,
      required this.trophy});
  final String subject;
  final List<Topic> topics;
  final DuoPathTrophyNode trophy;
  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final wallet = deps.rewards;
    if (wallet is! LocalRewardRepository ||
        !ExamBank.units.containsKey(subject)) {
      if (deps.catalogRepository is ApiCatalogRepository) {
        return _ApiSubjectMockCup(
          subjectId: subject,
          trophy: trophy,
        );
      }
      return trophy;
    }
    return ListenableBuilder(
        listenable: wallet,
        builder: (context, _) {
          final ledger = wallet.exams;
          final records = ledger.results(subject);
          final best = ledger.best(subject);
          final resume = ledger.active?.plan.subjectId == subject;
          final label = resume
              ? 'Davam et'
              : records.isEmpty
                  ? 'Mövzu sınağı'
                  : 'Mövzu sınağı · ${best * 4}%';
          final gold = best >= 20;
          final color = gold
              ? const Color(0xFFFFB51B)
              : best >= 18
                  ? const Color(0xFF91A9BB)
                  : best >= 15
                      ? const Color(0xFFCD8045)
                      : null;
          return Column(children: [
            DuoPathTrophyNode(
                key: ValueKey('cup/$subject'),
                unitNumber: trophy.unitNumber,
                completed: topics.every((t) => t.isCompleted) &&
                    (records.isEmpty || color != null),
                accent: color == null
                    ? trophy.accent
                    : SubjectAccent(
                        primary: color,
                        shadow: Color.lerp(color, Colors.black, .25)!,
                        tintLight: color,
                        tintDark: color),
                label: '${ExamBank.units[subject]} · $label',
                crowned: best == 25,
                onTap: () => _show(context, wallet)),
            Text(label, style: Theme.of(context).textTheme.labelLarge)
          ]);
        });
  }

  Future<void> _show(BuildContext context, LocalRewardRepository wallet) async {
    final auth = AppScope.of(context).authRepository;
    final account = auth.currentUser?.accountKey;
    try {
      await wallet.checkIn();
    } catch (_) {
      if (context.mounted) {
        showIziNotice(context, 'Sınağı açmaq alınmadı. Yenidən yoxla.');
      }
      return;
    }
    if (!context.mounted || account != auth.currentUser?.accountKey) return;
    bool busy = false;
    final run = await showModalBottomSheet<ExamRun>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (sheet) => StatefulBuilder(builder: (sheet, refresh) {
              final book = wallet.exams;
              final active = book.active;
              final past = book.results(subject);
              final next = book.offer(subject);
              final price = book.price(subject);
              final balance = wallet.state.balance;
              final missing = price - balance;
              final passed = topics.where((t) => t.isCompleted).length;
              final ready = passed == topics.length;
              final text = Theme.of(sheet).textTheme;
              return SafeArea(
                  child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Flexible(
                                child: SingleChildScrollView(
                                    child: Column(children: [
                              const HazirolMascot(
                                  mood: MascotMood.examReady, size: 84),
                              Text('Mövzu sınağı', style: text.headlineSmall),
                              Text(ExamBank.units[subject]!,
                                  style: text.titleMedium,
                                  textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              Text(
                                  '$passed/${topics.length} alt mövzu · 25 sual · 35 dəq'),
                              const SizedBox(height: 10),
                              ChunkyProgressBar(
                                  value: passed / topics.length, height: 10),
                              const SizedBox(height: 12),
                              Text(
                                  ready
                                      ? '20 düzgün cavabla qızıl kubok qazan! Enerji sərf olunmur. Çıxsan da vaxt davam edir.'
                                      : 'Əvvəlcə bu bölmədəki bütün mövzuları tamamla.',
                                  textAlign: TextAlign.center),
                              const Text(
                                  'Sınaq könüllüdür. Növbəti bölməyə keçidə təsir etmir.',
                                  textAlign: TextAlign.center),
                              if (past.isNotEmpty) ...[
                                _Heading(
                                    'Ən yaxşı nəticə · ${book.best(subject) * 4}%'),
                                for (final r in past)
                                  ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      leading:
                                          const Icon(Icons.history_rounded),
                                      title: Text(
                                          '${r.correct}/25 · ${_date(r.end!)}'),
                                      subtitle:
                                          const Text('Nəticə və pulsuz təkrar'),
                                      onTap: busy
                                          ? null
                                          : () => Navigator.pop(sheet, r))
                              ],
                              if (trophy.onTap != null)
                                TextButton(
                                    onPressed: busy
                                        ? null
                                        : () {
                                            Navigator.pop(sheet);
                                            trophy.onTap!();
                                          },
                                    child: const Text('Bölmə icmalı')),
                            ]))),
                            if (active != null)
                              TactileButton(
                                  label: 'Davam et · ${active.plan.title}',
                                  onPressed: busy
                                      ? null
                                      : () => Navigator.pop(sheet, active))
                            else if (ready && next != null) ...[
                              Text(
                                  missing > 0
                                      ? 'Qiymət $price almaz · $missing almaz çatmır'
                                      : 'Balans $balance · ${balance - price} almaz qalacaq',
                                  textAlign: TextAlign.center),
                              const SizedBox(height: 8),
                              TactileButton(
                                  svgAsset: AppIconAssets.diamond,
                                  label: missing > 0
                                      ? 'Pulsuz qazan'
                                      : '${past.isEmpty ? "Başla" : "Yeni sınaq"} · $price almaz',
                                  onPressed: busy
                                      ? null
                                      : () async {
                                          if (busy ||
                                              account !=
                                                  auth.currentUser
                                                      ?.accountKey) {
                                            return;
                                          }
                                          refresh(() => busy = true);
                                          try {
                                            if (missing > 0) {
                                              await showDiamondSheet(sheet,
                                                  cost: price);
                                              return;
                                            }
                                            final result = await wallet
                                                .startExam(next, price: price);
                                            if (!sheet.mounted) return;
                                            if (result != null) {
                                              Navigator.pop(sheet, result);
                                            } else {
                                              showIziNotice(
                                                  sheet, 'Seçimi yenilə.');
                                            }
                                          } catch (_) {
                                            if (sheet.mounted) {
                                              showIziNotice(sheet,
                                                  'Sınağı açmaq alınmadı.');
                                            }
                                          } finally {
                                            if (sheet.mounted) {
                                              refresh(() => busy = false);
                                            }
                                          }
                                        })
                            ] else if (ready)
                              const Text('Bütün yeni sualları tamamladın.',
                                  textAlign: TextAlign.center)
                            else
                              TactileButton(
                                  label: 'Xəritəyə qayıt',
                                  onPressed: () => Navigator.pop(sheet))
                          ])));
            }));
    if (run != null &&
        context.mounted &&
        auth.currentUser?.accountKey == account) {
      await Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => ExamSession(run)));
    }
  }
}
