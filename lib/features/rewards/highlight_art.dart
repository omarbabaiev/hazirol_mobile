part of 'highlight_player.dart';

class _HighlightArt extends StatelessWidget {
  const _HighlightArt(this.item, this.t, {super.key});
  final HighlightItem item;
  final double t;
  Highlight get effect => item.effect;
  double window(double start, double end) =>
      ((t - start) / (end - start)).clamp(0.0, 1.0);
  double pop(double start, double end) =>
      Curves.easeOutBack.transform(window(start, end));
  Widget motion(RewardMotion m, double size, {double? value}) =>
      RewardAnimation(m,
          size: size,
          controller: AlwaysStoppedAnimation(value ?? window(.05, .85)));
  Widget label(String text) => DecoratedBox(
      decoration: BoxDecoration(
          color: Colors.black26, borderRadius: BorderRadius.circular(24)),
      child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(text,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: AppFontSize.lg,
                      fontWeight: FontWeight.w500)))));
  Widget stack(List<Widget> children) => Stack(
      alignment: Alignment.center, clipBehavior: Clip.none, children: children);
  Widget move(double x, double y, Widget child, [double scale = 1]) =>
      Transform.translate(
          offset: Offset(x, y),
          child: Transform.scale(scale: scale, child: child));

  @override
  Widget build(BuildContext context) {
    final calm = const {
      Highlight.sad,
      Highlight.wrong,
      Highlight.expired,
      Highlight.encourage,
      Highlight.freeze
    }.contains(effect);
    final counted = item.to > 0 &&
        const {Highlight.jump, Highlight.answers, Highlight.corrected}
            .contains(effect);
    return FittedBox(
        child: SizedBox.square(
            dimension: 340,
            child: stack([
              Positioned.fill(
                  child: CustomPaint(
                      painter: RewardSky(
                          t,
                          window(
                              effect == Highlight.promotion
                                  ? item.unlockAt
                                  : effect == Highlight.badge
                                      ? .29
                                      : .1,
                              .96),
                          active: !calm,
                          tint: counted
                              ? const Color(0xffac82ff)
                              : effect == Highlight.freeze
                                  ? Colors.lightBlueAccent
                                  : const Color(0xffffeda2)))),
              if (counted)
                MediaQuery.withNoTextScaling(child: _answers())
              else
                switch (effect.group) {
                  Collection.leagues => _league(),
                  Collection.standings => _standings(context),
                  Collection.streaks => _streak(),
                  Collection.learning => _learning(),
                  Collection.izi => _reaction(),
                },
            ])));
  }

  Widget _league() {
    final xp = (item.from + (item.to - item.from) * window(.08, .56)).round();
    final previous = item.previousLeague ?? League.forXp(item.from);
    final unlockAt = item.unlockAt;
    final unlocked = t >= unlockAt;
    final jump = math.sin(math.pi * window(unlockAt, unlockAt + .26));
    return stack([
      if (unlocked) ..._leagueEffects(),
      if (previous != item.league && t < .32)
        move(
            -120 * window(.14, .32),
            -20,
            SizedBox(height: 155, child: LeagueCup(previous)),
            1 - window(.14, .32)),
      if (previous == item.league || t >= .18)
        move(
            previous == item.league
                ? 0
                : 140 * (1 - Curves.easeOutCubic.transform(window(.18, .39))),
            -22 - 14 * jump,
            CustomPaint(
                painter: RewardFlare(
                    window(unlockAt, unlockAt + .39), const Color(0xffffcc54)),
                child: SizedBox(
                    height: 185,
                    child: LeagueCup(item.league, locked: !unlocked))),
            (previous == item.league ? pop(0, .38) : pop(.18, .38)) *
                (.8 + .2 * pop(.39, .59))),
      if (unlocked)
        move(
            91,
            47 - 30 * jump,
            const HazirolMascot(size: 112, mood: MascotMood.highFive),
            pop(unlockAt, unlockAt + .25)),
      move(
          0,
          115,
          Transform.scale(
              scale: item.from == item.to
                  ? 1
                  : 1 + .12 * math.sin(math.pi * window(.5, .66)),
              child: label('$xp XP'))),
    ]);
  }

  Iterable<Widget> _leagueEffects() sync* {
    final league = item.league;
    final p = Curves.easeOut.transform(window(item.unlockAt, .94));
    final icon = switch (league) {
      League.emerald ||
      League.diamond ||
      League.amethyst =>
        Icons.diamond_rounded,
      League.ruby => Icons.favorite_rounded,
      League.obsidian => Icons.bolt_rounded,
      League.izi => Icons.pets_rounded,
      League.sapphire => Icons.auto_awesome,
      _ => Icons.star_rounded,
    };
    final light = Color(int.parse('ff${league.light.substring(1)}', radix: 16));
    for (int i = 0; i < 9; i++) {
      final angle = 2 * math.pi * i / 9 + p * .5;
      final radius = 52 + 88 * p;
      yield move(
          math.cos(angle) * radius,
          math.sin(angle) * radius - 12,
          Opacity(
              opacity: 1 - .75 * p,
              child: Transform.rotate(
                  angle: angle * .25,
                  child: Icon(icon,
                      color: light,
                      size: league == League.obsidian ? 40 : 23))),
          math.sin(p * math.pi) * .9 + .42);
    }
  }

  Widget _standings(BuildContext context) {
    if (effect == Highlight.summary) {
      return stack([
        move(0, -68, const SizedBox(height: 122, child: LeagueCup(League.gold)),
            pop(0, .38)),
        for (final (i, text)
            in ['+720 XP', '2-ci yer', '7 günlük seriya'].indexed)
          move(
              0, 22 + i * 45.0, label(text), pop(.18 + i * .13, .44 + i * .13)),
      ]);
    }
    if (effect == Highlight.climb) {
      return MediaQuery.withNoTextScaling(child: _climb(context));
    }
    final place = effect == Highlight.winner ? 1 : item.to;
    return stack([
      const SizedBox.square(dimension: 340),
      for (final (i, n) in [2, 1, 3].indexed)
        Positioned(
            bottom: 48,
            left: 46 + i * 84.0,
            child: Column(children: [
              if (n == place)
                Transform.scale(
                    scale: pop(.52, .8),
                    child: const Icon(PhosphorIconsFill.crown,
                        size: 56, color: Color(0xffffdc56))),
              Container(
                  width: 80,
                  height: 48 +
                      (4 - n) *
                          30 *
                          Curves.easeOut
                              .transform(window(.08 * i, .52 + .08 * i)),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color:
                          n == place ? const Color(0xffffda57) : Colors.white24,
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(15))),
                  child: Text('$n',
                      style: TextStyle(
                          fontSize: AppFontSize.xxl,
                          fontWeight: FontWeight.w500,
                          color: n == place
                              ? const Color(0xff704313)
                              : Colors.white))),
            ])),
      move(0, 133, label('Sən · $place')),
    ]);
  }

  Widget _answers() {
    final fixed = effect == Highlight.corrected;
    final accent = fixed ? const Color(0xff61efbc) : const Color(0xffd49aff);
    final count =
        (item.to * Curves.easeOut.transform(window(.08, .62))).round();
    return stack([
      for (final i in [-2, -1, 1, 2])
        move(
            i * 64.0,
            -115 + i.abs() * 30 + 8 * math.sin(t * 7 + i),
            Transform.rotate(
                angle: i * .29,
                child: Container(
                    width: 48,
                    height: 64,
                    decoration: BoxDecoration(
                        color: Color.lerp(accent, Colors.white, .65),
                        border: Border.all(color: Colors.white, width: 2),
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(color: accent, offset: const Offset(0, 4))
                        ]),
                    child: Icon(
                        fixed ? Icons.check_rounded : Icons.star_rounded,
                        color: fixed ? Colors.teal : const Color(0xff9747d9),
                        size: 32))),
            pop(.03 * i.abs(), .32 + .03 * i.abs())),
      move(0, -30 - 16 * math.sin(math.pi * window(.25, .6)),
          HazirolMascot(mood: effect.mood ?? MascotMood.highFive, size: 202)),
      move(
          0,
          96,
          Text('$count',
              style: TextStyle(
                  color: accent,
                  fontWeight: FontWeight.w700,
                  fontSize: AppFontSize.display,
                  height: 1)),
          pop(0, .31)),
      move(
          0,
          145,
          Text(fixed ? 'düzəldilmiş səhv' : 'düzgün cavab',
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: AppFontSize.lg))),
    ]);
  }

  Widget _climb(BuildContext context) {
    final board = item.board;
    final self = board?.entries.where((e) => e.isCurrentUser).firstOrNull;
    final entries = {
      for (final entry in board?.entries ?? const <LeaderboardEntry>[])
        if (!entry.isCurrentUser && entry.position > 0) entry.position: entry
    };
    final nearby = [
      for (final offset in [-1, 1, 2, -2])
        if (entries[item.to + offset] case final entry?) entry,
    ].take(3).toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    final above = nearby.where((e) => e.position < item.to).length;
    final p = Curves.easeInOut.transform(window(.12, .68));
    final delta = item.from - item.to;
    final current = item.from - (delta * p).round();
    final start = 48.0 - nearby.length * 28;
    double y(int slot) => start + slot * 56;
    Widget row(int rank, String name, int? xp, bool me) {
      final ink = me ? const Color(0xff84f5c3) : Colors.white;
      return Container(
          width: 304,
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
              color: me ? const Color(0xff164d48) : const Color(0xff223244),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: me ? ink : Colors.white12)),
          child: DefaultTextStyle(
              style: Theme.of(context).textTheme.titleMedium!.copyWith(
                  fontSize: AppFontSize.md, color: ink, fontWeight: FontWeight.w700),
              child: Row(children: [
                SizedBox(
                    width: 36,
                    child: FittedBox(
                        fit: BoxFit.scaleDown, child: Text('#$rank'))),
                const SizedBox(width: 8),
                CircleAvatar(
                    radius: 16,
                    backgroundColor: me ? ink : Colors.white12,
                    child: me
                        ? const Icon(Icons.arrow_upward_rounded,
                            color: Color(0xff164d48))
                        : Text(
                            name.isEmpty
                                ? '?'
                                : name.characters.first.toUpperCase(),
                            style: const TextStyle(color: Colors.white))),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(name,
                        maxLines: 1, overflow: TextOverflow.ellipsis)),
                if (xp != null)
                  SizedBox(
                      width: 82,
                      child: FittedBox(
                          alignment: Alignment.centerRight,
                          fit: BoxFit.scaleDown,
                          child: Text('$xp XP'))),
              ])));
    }

    final lower = nearby
        .where((e) => e.position > item.to && e.position <= item.from)
        .length;
    return stack([
      move(
          0,
          -111,
          SizedBox(
              height: 94,
              child: LeagueCup(League.resolve(
                  item.leagueXp ?? self?.xp ?? board?.myXp ?? 0,
                  board?.myRankTier ?? self?.rankTier))),
          pop(0, .28)),
      for (final (i, entry) in nearby.indexed)
        move(
            0,
            y(i) +
                (i < above
                    ? 0
                    : entry.position > item.from
                        ? 56
                        : 56 * p),
            row(entry.position, entry.name, entry.xp, false)),
      move(
          0,
          y(above) + 56 * lower * (1 - p),
          row(current, 'Sən', self?.xp ?? board?.myXp, true),
          1 +
              .04 * math.sin(math.pi * p) +
              .045 * math.sin(math.pi * window(.68, .87))),
    ]);
  }

  Widget _streak() {
    final change = window(.25, .66);
    if (effect == Highlight.freeze || effect == Highlight.restore) {
      final ice = effect == Highlight.freeze ? change : 1 - change;
      return stack([
        Opacity(opacity: 1 - ice, child: motion(RewardMotion.flame, 200)),
        Opacity(opacity: ice, child: motion(RewardMotion.streakFreeze, 205)),
        if (change > 0 && change < 1)
          motion(effect.motion!, 235, value: change),
        if (item.sample || item.to > 0)
          move(0, 125, label('${item.to > 0 ? item.to : 14} gün')),
      ]);
    }
    final days = switch (effect) {
      Highlight.week => 7,
      Highlight.month => 30,
      Highlight.hundred => 100,
      _ => 365
    };
    return stack([
      move(
          0,
          -20,
          CustomPaint(
              painter: RewardFlare(window(.19, .71), const Color(0xffffb641)),
              child: motion(effect.motion!, 220)),
          pop(.02, .39)),
      if (days == 30 && item.sample)
        move(
            76,
            54,
            CustomPaint(
                size: const Size.square(130),
                painter: ChestArt(Chest.legendary)),
            pop(.45, .78)),
      move(
          76,
          46,
          HazirolMascot(
            mood: switch (days) {
              7 => MascotMood.highFive,
              30 => MascotMood.discovery,
              100 => MascotMood.proud,
              _ => MascotMood.journeyComplete,
            },
            size: 144,
            decorative: true,
          ),
          pop(.36, .68)),
      if (t < .64)
        move(
            0,
            117 - 16 * window(.48, .64),
            Opacity(
                opacity: 1 - window(.48, .64),
                child: label('${t < .26 ? days - 1 : days} gün')),
            1 + .2 * math.sin(math.pi * window(.2, .39))),
    ]);
  }

  Widget _learning() {
    final p = Curves.easeInOut.transform(window(.15, .8));
    if (effect == Highlight.tasks) {
      return stack([
        for (final (i, text) in (item.sample
                ? ['10 sual həll et', 'Bir test bitir', '50 XP topla']
                : ['Günlük hədəfə çat', 'Gündəlik sandığı aç'])
            .indexed)
          move(
              0,
              (i - 1) * 72.0,
              Container(
                  width: 260,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14)),
                  child: Row(children: [
                    Icon(
                        t > .2 + i * .21
                            ? Icons.check_circle_rounded
                            : Icons.circle_outlined,
                        color: Colors.teal),
                    const SizedBox(width: 12),
                    Expanded(
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(text,
                                style: const TextStyle(
                                    color: Color(0xff075557),
                                    fontWeight: FontWeight.w500))))
                  ])),
              pop(i * .13, .2 + i * .13))
      ]);
    }
    if (effect == Highlight.warning || effect == Highlight.expired) {
      final expired = effect == Highlight.expired;
      final seconds = expired ? (3 * (1 - p)).ceil() : 60 - (3 * t).floor();
      return stack([
        move(
            0,
            -15,
            Opacity(
                opacity: expired ? 1 - .7 * p : 1,
                child: motion(RewardMotion.xp, 248)),
            1 + .08 * math.sin(t * math.pi * 6)),
        move(
            0,
            100,
            label(seconds == 60
                ? '01:00'
                : '00:${seconds.toString().padLeft(2, "0")}')),
      ]);
    }
    if (effect == Highlight.badge && item.badgeProgress != null) {
      final badge = item.badgeProgress!;
      final previous = AchievementProgress(
          spec: badge.spec,
          value: item.previousTier > 0
              ? badge.spec.tiers[item.previousTier - 1].target
              : 0);
      return stack([
        move(
            0,
            -10,
            CustomPaint(
                painter: RewardFlare(window(.29, .66), const Color(0xffffd84a)),
                child: AwardTurn(
                  progress: window(.15, .43),
                  before: AchievementBadgeArt(progress: previous, size: 170),
                  after: AchievementBadgeArt(progress: badge, size: 170),
                )),
            pop(0, .16)),
        move(94, 54, const HazirolMascot(mood: MascotMood.proud, size: 116),
            pop(.37, .59)),
      ]);
    }
    final art = effect.motion != null
        ? motion(effect.motion!, 213)
        : HazirolMascot(mood: effect.mood!, size: 223);
    return stack([
      if (effect == Highlight.correct)
        Transform.scale(
            scale: .5 + p,
            child: Opacity(
                opacity: 1 - p,
                child: Container(
                    width: 155,
                    height: 155,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: Colors.greenAccent, width: 9))))),
      if (effect == Highlight.topic && t < .44)
        move(
            0,
            0,
            Icon(t < .26 ? Icons.lock : Icons.lock_open_rounded,
                color: Colors.white, size: 92),
            1 - window(.27, .44)),
      move(
          switch (effect) {
            Highlight.wrong => math.sin(p * math.pi * 8) * 14,
            Highlight.ready => math.sin(t * math.pi * 12) * 5,
            _ => 0.0
          },
          effect == Highlight.ready ? -12 * math.sin(math.pi * t * 4) : 0,
          art,
          effect == Highlight.topic ? pop(.4, .66) : pop(0, .35)),
      if (effect.motion != null && effect.mood != null)
        move(85, 44, HazirolMascot(mood: effect.mood!, size: 130),
            pop(.32, .65)),
      if (effect == Highlight.xp) ...[
        move(0, -116, label('${120 + (50 * p).round()} XP')),
        move(58 * math.sin(math.pi * p), 38 - 150 * p,
            const AppSvgIcon(AppIconAssets.xpBolt, size: 46), 1 - p),
      ],
      if (effect == Highlight.record)
        move(
            0,
            117,
            label(
                '${item.from + ((item.to - item.from) * p).round()}${item.recordSuffix}')),
      if (effect == Highlight.spend)
        move(0, 113, label('${120 - (20 * p).round()} almaz')),
      if (effect == Highlight.badge)
        move(
            0,
            115,
            Row(mainAxisSize: MainAxisSize.min, children: [
              for (int i = 0; i < 3; i++)
                Transform.scale(
                    scale: i == 2 ? pop(.48, .83) : 1,
                    child: const Icon(Icons.workspace_premium_rounded,
                        color: Colors.amber, size: 48))
            ])),
    ]);
  }

  Widget _reaction() {
    final p = window(.08, .85);
    final offset = switch (effect) {
      Highlight.jump => -50 * math.sin(math.pi * p * 2).abs(),
      Highlight.sad => 24 * p,
      Highlight.lift => 35.0,
      Highlight.curious => -35.0,
      Highlight.relief => -10 * math.sin(math.pi * p),
      _ => 0.0
    };
    return stack([
      move(
          0,
          offset,
          Transform.rotate(
              angle: effect == Highlight.sad ? -.16 * p : 0,
              child: HazirolMascot(mood: effect.mood!, size: 224)),
          effect == Highlight.relief ? 1 + .09 * math.sin(math.pi * p) : 1),
      if (effect == Highlight.lift)
        move(0, 15 - 121 * Curves.easeOutBack.transform(p),
            const SizedBox(height: 98, child: LeagueCup(League.gold))),
      if (effect == Highlight.curious)
        move(
            0,
            87,
            CustomPaint(
                size: const Size.square(133),
                painter: ChestArt(Chest.epic, open: window(.45, .98)))),
      if (effect == Highlight.crown)
        move(
            0,
            -146 + 60 * pop(.1, .53),
            const Icon(PhosphorIconsFill.crown,
                size: 74, color: Color(0xffffde45)),
            pop(.05, .37)),
      if (effect == Highlight.sad)
        move(
            80,
            -75 + 70 * p,
            Opacity(
                opacity: 1 - p,
                child: const Icon(Icons.water_drop,
                    color: Colors.lightBlueAccent, size: 35))),
    ]);
  }
}
