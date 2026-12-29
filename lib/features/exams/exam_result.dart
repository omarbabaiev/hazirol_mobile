part of 'exams_screen.dart';

typedef _Score = ({int correct, int count});

Map<String, _Score> _scores(ExamRun run, {bool subjects = false}) {
  final scores = <String, _Score>{};
  for (final (index, item) in run.plan.items.indexed) {
    final key = subjects ? item.subject : item.topic;
    final current = scores[key] ?? (correct: 0, count: 0);
    scores[key] = (
      correct: current.correct + (item.correct(run.answers[index]) ? 1 : 0),
      count: current.count + 1
    );
  }
  return scores;
}

class _ExamResult extends StatelessWidget {
  const _ExamResult(this.run);
  final ExamRun run;
  @override
  Widget build(BuildContext context) {
    final plan = run.plan;
    final text = Theme.of(context).textTheme;

    final count = plan.items.length;
    final missed = count - run.correct;
    final topics = _scores(run).entries.toList()
      ..sort((a, b) => (a.value.correct * b.value.count)
          .compareTo(b.value.correct * a.value.count));
    return Scaffold(
        appBar:
            AppBar(leading: const IziBackButton(), title: const Text('Nəticə')),
        body: SafeArea(
            child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                children: [
              Center(
                  child: HazirolMascot(
                      mood: run.correct * 2 >= count
                          ? MascotMood.clapping
                          : MascotMood.encouraging,
                      size: 86)),
              RewardEntrance(
                  order: 0,
                  child: Text(plan.title,
                      style: text.titleLarge, textAlign: TextAlign.center)),
              RewardEntrance(
                  order: 1,
                  child: Text('${run.correct}/$count',
                      style: text.headlineLarge, textAlign: TextAlign.center)),
              RewardEntrance(
                  order: 2,
                  child: Text(
                      '${missed - run.blanks} səhv · ${run.blanks} boş · ${_duration(run.end!.difference(run.start))}',
                      textAlign: TextAlign.center)),
              RewardEntrance(
                  order: 3,
                  child: Text('${cupLabel(run.correct)} · ${run.charged} almaz',
                      style: text.titleMedium, textAlign: TextAlign.center)),
              if (run.expired(run.end!))
                const Text('Vaxt bitdi. Sınaq avtomatik təhvil verildi.',
                    textAlign: TextAlign.center),
              const SizedBox(height: 16),
              if (missed > 0) ...[
                TactileButton(
                    label: '$missed sualı təkrar et',
                    onPressed: () => _review(context, true)),
                const SizedBox(height: 8)
              ],
              TactileButton(
                  label: 'İzahlara bax',
                  variant: TactileButtonVariant.neutral,
                  onPressed: () => _review(context, false)),
              const _Heading('Mövzular'),
              if (missed > 0 && topics.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                      'Əvvəlcə «${ExamBank.topics[topics.first.key]}» mövzusunu təkrarla.',
                      style: text.titleMedium),
                ),
              for (final e in topics)
                Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                        '${ExamBank.topics[e.key]} · ${e.value.correct}/${e.value.count}')),
              const SizedBox(height: 10),
              TactileButton(
                  label: 'Bağla',
                  variant: TactileButtonVariant.ghost,
                  onPressed: () => Navigator.pop(context)),
            ])));
  }

  void _review(BuildContext context, bool retry) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => _Review(run, retry)));
  }
}

class _Explanation extends StatelessWidget {
  const _Explanation(this.item, this.answer);
  final ExamItem item;
  final String? answer;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ok = item.correct(answer);
    return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            color: ok ? p.successTint : p.errorTint),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(ok ? 'Düzdür!' : 'Düzgün cavab · ${item.answer}',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(item.question.explanation),
        ]));
  }
}

class _Review extends StatefulWidget {
  const _Review(this.run, this.retry);
  final ExamRun run;
  final bool retry;
  @override
  State<_Review> createState() => _ReviewState();
}

class _ReviewState extends State<_Review> {
  final checked = <int, String>{};
  @override
  Widget build(BuildContext context) {
    final run = widget.run;
    final rows = run.plan.items.indexed
        .where((r) => !widget.retry || !r.$2.correct(run.answers[r.$1]))
        .toList();
    return Scaffold(
        appBar: AppBar(
            leading: const IziBackButton(),
            title: Text(widget.retry ? 'Pulsuz təkrar' : 'Cavabların izahı')),
        body: SafeArea(
            child: ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: rows.length,
                itemBuilder: (context, k) {
                  final (i, item) = rows[k];
                  final q = item.question;
                  final original = run.answers[i];
                  final reveal = !widget.retry || checked.containsKey(i);
                  return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Heading('${i + 1}. ${q.prompt}'),
                        if (!widget.retry)
                          Text(
                              'Cavabın · ${original == null ? "Boş" : item.open ? original : q.options.firstWhere((o) => o.id == original).text}'),
                        if (!reveal)
                          for (final o in q.options)
                            Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: TactileOptionCard(
                                    labelId: o.id,
                                    text: o.text,
                                    state: OptionCardState.idle,
                                    onTap: () =>
                                        setState(() => checked[i] = o.id))),
                        if (reveal)
                          _Explanation(
                              item, widget.retry ? checked[i] : original),
                        const SizedBox(height: 16),
                        const Divider()
                      ]);
                })));
  }
}
