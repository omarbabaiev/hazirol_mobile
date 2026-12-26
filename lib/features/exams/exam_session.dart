part of 'exams_screen.dart';

class ExamSession extends StatefulWidget {
  const ExamSession(this.initial, {super.key});
  final ExamRun initial;
  @override
  State<ExamSession> createState() => _ExamSessionState();
}

String _duration(Duration duration) {
  final seconds = (duration.inMilliseconds / 1000).ceil().clamp(0, 999999);
  String two(int i) => i.toString().padLeft(2, '0');
  return '${two(seconds ~/ 3600)}:${two(seconds ~/ 60 % 60)}:${two(seconds % 60)}';
}

class _ExamSessionState extends State<ExamSession> with WidgetsBindingObserver {
  late ExamRun run = widget.initial;
  late final LocalRewardRepository wallet;
  String? account;
  bool saving = false;
  bool asking = false;
  Timer? clock;
  ExamPlan get plan => run.plan;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (account != null) return;
    wallet = _wallet(context);
    account = AppScope.of(context).authRepository.currentUser?.accountKey;
    if (run.end == null) {
      clock = Timer.periodic(const Duration(seconds: 1), (_) => tick());
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) tick();
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      tick();
    }
  }

  void tick() {
    if (!mounted || run.end != null || saving) return;
    if (run.expired(wallet.examTime)) {
      _save(finish: true);
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    clock?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _save(
      {int? move,
      String? value,
      bool flag = false,
      bool finish = false}) async {
    if (!mounted ||
        saving ||
        run.end != null ||
        AppScope.of(context).authRepository.currentUser?.accountKey !=
            account) {
      return;
    }
    final at = run.position;
    setState(() => saving = true);
    try {
      final updated = await wallet.saveExam(run.id,
          position: move,
          question: value == null ? null : at,
          answer: value,
          toggleFlag: flag ? at : null,
          finish: finish);
      if (!mounted) return;
      if (updated.end != null) {
        clock?.cancel();
        if (asking && ModalRoute.of(context)?.isCurrent == false) {
          Navigator.of(context).pop();
        }
      }
      setState(() => run = updated);
    } catch (_) {
      if (mounted) {
        showIziNotice(context, 'Yadda saxlamaq alınmadı. Yenidən yoxla.');
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _submit() async {
    if (saving || asking) return;
    asking = true;
    final confirmed = await _confirm(
        context,
        'Sınağı bitir?',
        '${run.answers.length} cavab · ${run.blanks} boş · ${run.flags.length} işarələnib. Təhvil verdikdən sonra cavabları dəyişmək olmayacaq.',
        'Təhvil ver');
    asking = false;
    if (!confirmed) return;
    await _save(finish: true);
  }

  Future<void> _leave() async {
    if (saving || asking) return;
    asking = true;
    final yes = await _confirm(
        context,
        'İndi çıxırsan?',
        'Cavabların saxlanılır. Vaxt davam edir. Xəritədəki kubokdan pulsuz davam edə bilərsən.',
        'Çıx');
    asking = false;
    if (mounted && yes) Navigator.pop(context);
  }

  Future<void> _grid() async {
    if (saving || asking) return;
    asking = true;
    final index = await showModalBottomSheet<int>(
        context: context,
        useSafeArea: true,
        builder: (c) => SafeArea(
                child: ListView(padding: const EdgeInsets.all(20), children: [
              _Heading('Suallar · ${run.answers.length}/${plan.items.length}'),
              const Text('✓ Cavablandırılıb    ⚑ İşarələnib'),
              const SizedBox(height: 12),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (int i = 0; i < plan.items.length; i++)
                  OutlinedButton(
                      onPressed: () => Navigator.pop(c, i),
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size(50, 48),
                          foregroundColor: c.palette.ink,
                          backgroundColor: run.answers.containsKey(i)
                              ? c.palette.successTint
                              : c.palette.canvas,
                          padding: const EdgeInsets.symmetric(horizontal: 8)),
                      child: Text(
                          '${i + 1}${run.answers.containsKey(i) ? " ✓" : ""}${run.flags.contains(i) ? " ⚑" : ""}'))
              ])
            ])));
    asking = false;
    if (index != null) await _save(move: index);
  }

  @override
  Widget build(BuildContext context) {
    if (run.end != null) return _ExamResult(run);
    final i = run.position;
    final item = plan.items[i];
    final q = item.question;
    final answer = run.answers[i];
    final last = i == plan.items.length - 1;
    final text = Theme.of(context).textTheme;
    final p = context.palette;
    final flagged = run.flags.contains(i);
    final blocked = saving || run.expired(wallet.examTime);
    return PopScope(
        canPop: false,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) _leave();
        },
        child: Scaffold(
            appBar: AppBar(
                leading: IconButton(
                    tooltip: 'Çıx',
                    onPressed: _leave,
                    icon: const Icon(Icons.close_rounded)),
                title: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                        _duration(run.deadline.difference(wallet.examTime)),
                        style: text.titleMedium?.copyWith(fontFeatures: const [
                          FontFeature.tabularFigures()
                        ]))),
                actions: [
                  IconButton(
                      tooltip: flagged ? 'İşarəni sil' : 'İşarələ',
                      onPressed: blocked ? null : () => _save(flag: true),
                      icon: Icon(flagged
                          ? Icons.flag_rounded
                          : Icons.outlined_flag_rounded)),
                  IconButton(
                      tooltip: 'Bütün suallar',
                      onPressed: blocked ? null : _grid,
                      icon: const Icon(Icons.grid_view_rounded))
                ]),
            body: SafeArea(
                child: Column(children: [
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ChunkyProgressBar(value: (i + 1) / plan.items.length)),
              Expanded(
                  child: SingleChildScrollView(
                      key: ValueKey(i),
                      child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                    '${i + 1}/${plan.items.length} · ${item.subject} · ${item.title}',
                                    style: text.labelLarge
                                        ?.copyWith(color: p.muted)),
                                const SizedBox(height: 14),
                                Text(q.prompt, style: text.titleLarge),
                                const SizedBox(height: 20),
                                for (final o in q.options)
                                  Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 10),
                                      child: TactileOptionCard(
                                          labelId: o.id,
                                          text: o.text,
                                          selected: answer == o.id,
                                          state: answer == o.id
                                              ? OptionCardState.selected
                                              : OptionCardState.idle,
                                          onTap: blocked
                                              ? null
                                              : () => _save(
                                                  value: answer == o.id
                                                      ? ''
                                                      : o.id))),
                              ])))),
              Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Row(children: [
                    if (i > 0)
                      IconButton(
                          tooltip: 'Əvvəlki sual',
                          onPressed: blocked ? null : () => _save(move: i - 1),
                          icon: const Icon(Icons.arrow_back_rounded)),
                    Expanded(
                        child: TactileButton(
                            label: last
                                ? 'Təhvil ver'
                                : answer == null
                                    ? 'Ötür'
                                    : 'Davam et',
                            onPressed: blocked
                                ? null
                                : last
                                    ? _submit
                                    : () => _save(move: i + 1))),
                    if (!last)
                      IconButton(
                          tooltip: 'Sınağı bitir',
                          onPressed: blocked ? null : _submit,
                          icon: const Icon(Icons.task_alt_rounded))
                  ]))
            ]))));
  }
}
