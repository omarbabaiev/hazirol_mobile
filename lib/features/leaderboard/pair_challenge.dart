import 'dart:async';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/api/api_energy_controller.dart';
import 'package:hazirol_mobile/data/api/api_pair_challenge.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/features/energy/energy_art.dart';
import 'package:hazirol_mobile/features/energy/energy_screen.dart';
import 'package:hazirol_mobile/features/energy/challenge_energy_sheet.dart';

const _red = Color(0xFFFF4545);
const _practiceRewards = [60, 75, 90, 105, 120, 135, 150, 165, 180];

class PairChallengeButton extends StatelessWidget {
  const PairChallengeButton(
      {super.key,
      this.animateEntrance = true,
      this.board,
      this.onBoardRefresh});
  final LeaderboardBoardData? board;
  final Future<void> Function()? onBoardRefresh;
  final bool animateEntrance;
  bool get local => board?.isMock ?? true;
  List<int> get rewards =>
      local ? _practiceRewards : board!.pairChallengeLevelXp;
  int get maximum => local
      ? _practiceRewards.reduce((a, b) => a + b)
      : board!.pairChallengeMaxXp;
  int get cost => local ? 15 : board!.pairChallengeEnergyCost;

  @override
  Widget build(BuildContext context) {
    final live = AppScope.maybeOf(context)?.authRepository is ApiAuthRepository;
    if (live && local ||
        board?.pairChallengeEnabled == false ||
        rewards.isEmpty ||
        cost < 0 ||
        maximum < 0 ||
        rewards.any((n) => n < 0)) {
      return const SizedBox.shrink();
    }
    // AppShell keeps inactive tabs mounted in an IndexedStack.
    final tab = AppShellScope.maybeOf(context)?.selectedIndex;
    if (tab != null && tab != 2) return const SizedBox.shrink();
    if (!animateEntrance || MediaQuery.disableAnimationsOf(context)) {
      return _button(context);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      child: _button(context),
      builder: (_, t, child) {
        final progress = Curves.easeOutBack.transform(t);
        return Transform.translate(
          offset: const Offset(58, 86) * (1 - progress),
          child: Transform.scale(
            scale: 0.65 + 0.35 * progress,
            child: Opacity(
              opacity: const Interval(0, 0.42).transform(t),
              child: child,
            ),
          ),
        );
      },
    );
  }

  Widget _button(BuildContext context) => Semantics(
      button: true,
      label: 'Cütünü tap, +$maximum XP',
      child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            AppScope.of(context).energy.sync();
            Navigator.of(context).push(MaterialPageRoute<void>(
                fullscreenDialog: true, builder: (_) => _Challenge(this)));
          },
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const _Cards(width: 72),
            Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                    color: _red,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(color: Color(0xffb12830), offset: Offset(0, 3))
                    ]),
                child: Text('+$maximum XP',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w900))),
          ])));
}

class _Cards extends StatelessWidget {
  const _Cards({required this.width});
  final double width;
  @override
  Widget build(BuildContext context) => SizedBox(
      width: width,
      height: width * .69,
      child: Stack(alignment: Alignment.center, children: [
        for (final side in [1, -1])
          Transform.translate(
              offset: Offset(side * width * .21, 0),
              child: Transform.rotate(
                  angle: side * .24,
                  child: Container(
                      width: width * .42,
                      height: width * .59,
                      decoration: BoxDecoration(
                          color: Color.lerp(Colors.white, _red, .09),
                          borderRadius: BorderRadius.circular(width * .07),
                          border: Border.all(color: _red, width: width * .018),
                          boxShadow: const [
                            BoxShadow(
                                color: Colors.black26, offset: Offset(0, 3))
                          ]),
                      child: Icon(Icons.bolt_rounded,
                          color: _red, size: width * .32))))
      ]));
}

class _Challenge extends StatefulWidget {
  const _Challenge(this.config);
  final PairChallengeButton config;
  @override
  State<_Challenge> createState() => _ChallengeState();
}

class _ChallengeState extends State<_Challenge> {
  int level = 1;
  bool playing = false;
  bool busy = false;
  bool blocked = false;
  PairRound? round;
  String? localId;
  late final AppDependencies deps = AppScope.of(context);
  late final String scope = _scope;
  String get _scope {
    final user = deps.authRepository.currentUser;
    return '${user?.id}|${user?.activeTrackId}';
  }

  String get _localKey => 'local_pairs:$scope';
  int get _levels => widget.config.rewards.length;
  int _score(int level) => widget.config.rewards[level - 1];
  int get _minimum => widget.config.cost;
  int get _result => round?.earned ?? widget.config.maximum;
  ApiPairChallenge? api;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = deps.authRepository;
    if (auth is ApiAuthRepository) {
      api ??= ApiPairChallenge(auth.client, deps.profileStore, scope, _levels,
          () => _scope == scope);
    } else if (localId == null) {
      final saved = deps.profileStore.read<Map>(_localKey);
      if (saved != null &&
          saved['attempt'] is String &&
          saved['level'] is int) {
        localId = saved['attempt'];
        level = saved['level'];
      }
    }
  }

  Future<void> _syncEnergy() async {
    final energy = deps.energy;
    if (energy is ApiEnergyController) await energy.refreshRemote(force: true);
  }

  Future<void> _play() async {
    if (busy || blocked || _scope != scope) return;
    if (level > _levels) {
      Navigator.pop(context);
      return;
    }
    setState(() => busy = true);
    try {
      if (api != null) {
        if (round == null) {
          final next = await api!.start(_minimum);
          if (scope != _scope) return;
          round = next;
          level = next.level;
          unawaited(_syncEnergy());
        }
      } else if (localId == null) {
        final energy = deps.energy;
        energy.sync();
        if (!energy.state.unlimited && energy.state.current < _minimum) {
          await showChallengeEnergySheet(context, minimum: _minimum);
          return;
        }
        if (!energy.state.unlimited && !await energy.consume(_minimum)) return;
        if (scope != _scope) return;
        localId = newIdempotencyKey();
        await deps.profileStore
            .write(_localKey, {'attempt': localId, 'level': level});
      }
      if (mounted && scope == _scope) setState(() => playing = true);
    } on ApiException catch (e) {
      if (!mounted || scope != _scope) return;
      if (e.code == 'INSUFFICIENT_ENERGY') {
        await _syncEnergy();
        if (mounted) await showChallengeEnergySheet(context, minimum: _minimum);
      } else {
        if (e.status == 403 || e.status == 409) {
          blocked = true;
          unawaited(widget.config.onBoardRefresh?.call());
        }
        _notice(e.code == 'PRICE_CHANGED'
            ? 'Qiymət dəyişib. Reytinqə qayıt.'
            : e.message);
      }
    } catch (_) {
      _notice('Oyun açılmadı. Yenidən cəhd et.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _notice(String message) {
    if (mounted && _scope == scope) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _win(List<PairSelection> pairs) async {
    if (busy || scope != _scope) return;
    setState(() => busy = true);
    try {
      if (api != null) {
        final next = await api!.complete(round!, pairs);
        if (_scope != scope) return;
        round = next;
        level = next.level;
        unawaited((deps.authRepository as ApiAuthRepository)
            .refreshGamificationSnapshot());
      } else {
        final progress = deps.progressRepository as LocalProgressRepository;
        await progress.awardPairLevel(localId!, level, _score(level));
        if (scope != _scope) return;
        if (level == _levels) {
          await deps.profileStore.remove(_localKey);
        } else {
          await deps.profileStore
              .write(_localKey, {'attempt': localId, 'level': level + 1});
        }
        level++;
      }
      if (!mounted || scope != _scope) return;
      setState(() => playing = false);
      unawaited(widget.config.onBoardRefresh?.call());
    } catch (_) {
      if (mounted) setState(() => playing = false);
      _notice('Nəticə təsdiqlənmədi. Yenidən cəhd et.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final energy = AppScope.of(context).energy;
    final finished = level > _levels;
    return Scaffold(
        backgroundColor: _red,
        appBar: AppBar(
            backgroundColor: _red,
            foregroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            leading: CloseButton(onPressed: () => Navigator.pop(context)),
            title: const FittedBox(
                fit: BoxFit.scaleDown,
                child:
                    Text('Cütünü tap', style: TextStyle(color: Colors.white))),
            centerTitle: true,
            actions: [
              Center(
                child: ListenableBuilder(
                  listenable: energy,
                  builder: (context, _) {
                    final state = energy.state;
                    return EnergyTopBarBadge(
                      buttonKey: const Key('pair_challenge_energy'),
                      current: state.current,
                      max: state.max,
                      showDot: false,
                      countColor: Colors.white,
                      onTap: () => showEnergyScreen(context),
                    );
                  },
                ),
              ),
              const SizedBox(width: 8)
            ]),
        body: SafeArea(
            child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                child: playing
                    ? _Round(
                        key: ValueKey(level),
                        level: level,
                        round: round,
                        onWin: _win)
                    : Column(children: [
                        Expanded(
                            child: Center(
                                child: SingleChildScrollView(
                                    child: Column(children: [
                          const _Cards(width: 200),
                          const SizedBox(height: 32),
                          Text.rich(
                              TextSpan(children: [
                                TextSpan(
                                    text: finished
                                        ? 'Təbriklər!\n'
                                        : 'Cütləri tap, '),
                                TextSpan(
                                    text: finished
                                        ? '$_result XP'
                                        : '${widget.config.maximum} XP-yə qədər',
                                    style: const TextStyle(
                                        color: Color(0xffffeb89))),
                                TextSpan(
                                    text: finished ? ' topladın!' : ' qazan!'),
                              ]),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 25,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white)),
                          const SizedBox(height: 24),
                          Container(
                              height: 78,
                              decoration: BoxDecoration(
                                  border:
                                      Border.all(color: Colors.white, width: 3),
                                  borderRadius: BorderRadius.circular(16)),
                              child: Row(children: [
                                _stat('SƏVİYYƏ',
                                    '${finished ? _levels : level} / $_levels'),
                                const VerticalDivider(
                                    color: Colors.white70, thickness: 2),
                                _stat(finished ? 'CƏMİ' : 'MÜKAFAT',
                                    '${finished ? _result : _score(level)} XP')
                              ])),
                        ])))),
                        TactileButton(
                            label: finished || blocked
                                ? 'Reytinqə qayıt'
                                : level == 1
                                    ? 'Başla'
                                    : 'Davam et  ·  +${_score(level)} XP',
                            trailing: level == 1 && localId == null && !blocked
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                        const EnergyBatteryIcon(
                                          fraction: 1,
                                          width: 24,
                                          height: 16,
                                          fillColor: _red,
                                        ),
                                        const SizedBox(width: 5),
                                        Text('$_minimum',
                                            semanticsLabel: '$_minimum enerji',
                                            style: const TextStyle(
                                                color: Color(0xffd82c36),
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800)),
                                      ])
                                : null,
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xffd82c36),
                            shadowColor: const Color(0xffffbcbc),
                            fontSize: 14,
                            onPressed:
                                blocked ? () => Navigator.pop(context) : _play)
                      ]))));
  }

  Widget _stat(String name, String value) => Expanded(
      child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(children: [
            Text(name,
                style: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w800,
                    fontSize: 13)),
            Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 19))
          ])));
}

class _Round extends StatefulWidget {
  const _Round(
      {super.key, required this.level, this.round, required this.onWin});
  final int level;
  final PairRound? round;
  final ValueChanged<List<PairSelection>> onWin;
  @override
  State<_Round> createState() => _RoundState();
}

class _RoundState extends State<_Round> {
  late final problems = List.generate(5, (i) => i + 2)..shuffle();
  late final answers = List.of(problems)..shuffle();
  final solved = <int>{};
  // Assign each distinct face one multiplication example and its answer.
  // The two buttons retain the corresponding server IDs.
  late final faces =
      widget.round?.cards.map((card) => card.face).toSet().toList();
  final selections = <PairSelection>[];
  PairCard _card(int n, bool problem) {
    final cards =
        widget.round!.cards.where((card) => card.face == faces![n - 2]);
    return problem ? cards.first : cards.last;
  }

  int? selected;
  int? wrong;
  @override
  Widget build(BuildContext context) => Center(
          child: SingleChildScrollView(
              child: Column(children: [
        Text('Səviyyə ${widget.level}  ·  ${solved.length}/5',
            style: const TextStyle(
                color: Colors.white70, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        const Text('Misalı və cavabını seç',
            style: TextStyle(
                fontSize: 21,
                color: Colors.white,
                fontWeight: FontWeight.w800)),
        const SizedBox(height: 18),
        for (var i = 0; i < problems.length; i++)
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(children: [
                _tile(problems[i], true),
                const SizedBox(width: 16),
                _tile(answers[i], false)
              ])),
        Text(wrong == null ? '' : 'Bir də yoxla',
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold))
      ])));
  Widget _tile(int n, bool problem) {
    final factor = widget.level + 1;
    final done = solved.contains(n);
    return Expanded(
        child: Opacity(
            opacity: done ? 0.25 : 1,
            child: TactileButton(
                label: problem ? '$factor × $n' : '${factor * n}',
                backgroundColor: problem && selected == n
                    ? AppColors.xp
                    : !problem && wrong == n
                        ? const Color(0xffffbcbc)
                        : Colors.white,
                foregroundColor: AppColors.lightText,
                shadowColor: const Color(0xffbd3030),
                onPressed: done
                    ? null
                    : () {
                        setState(() {
                          wrong = null;
                          if (problem) {
                            selected = n;
                          } else if (selected == n) {
                            if (widget.round != null) {
                              selections.add((
                                firstId: _card(selected!, true).id,
                                secondId: _card(n, false).id
                              ));
                            }
                            solved.add(n);
                            selected = null;
                          } else {
                            wrong = n;
                          }
                        });
                        if (solved.length == problems.length) {
                          widget.onWin(selections);
                        }
                      })));
  }
}
