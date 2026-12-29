import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_share.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_style.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';

String podiumSeenKey(String account) => 'podium_seen:$account';
String podiumDay(DateTime baku) => baku.toIso8601String().split('T').first;

class Podium extends StatefulWidget {
  const Podium({super.key, required this.current, required this.previous})
      : assert(current != null || previous != null);

  final Map? current, previous;

  @override
  State<Podium> createState() => _PodiumState();
}

// Milliseconds from the start of podium.wav. Keep cues on one clock so a
// slow frame can skip ahead without delaying the rest of the ceremony.
const _length = 5600;
const _crownHit = 1850;
const _chime = 2920;

extension _Cues on Animation<double> {
  double get ms => value * _length;
  double cue(int start, int end, [Curve curve = Curves.linear]) =>
      curve.transform(((ms - start) / (end - start)).clamp(0.0, 1.0));
}

class _PodiumState extends State<Podium>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _reveal = AnimationController(
      vsync: this, duration: const Duration(milliseconds: _length))
    ..addListener(_impact);
  late bool _past = widget.current == null;
  bool _landed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ModalRoute.isCurrentOf(context) == true) _play();
    });
  }

  Future<void> _play() async {
    final reduced = MediaQuery.disableAnimationsOf(context);
    _landed = reduced;
    _reveal.value = reduced ? 1 : 0;
    await Sfx.podium
        .play()
        .timeout(const Duration(milliseconds: 600), onTimeout: () {});
    if (!mounted || _reveal.isCompleted) return;
    _reveal.forward();
  }

  void _impact() {
    if (!_landed && _reveal.ms >= _crownHit) {
      _landed = true;
      AppHaptics.success();
    }
  }

  void _finish() {
    _landed = true;
    _reveal.value = 1;
    Sfx.podium.stop();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _finish();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _reveal.dispose();
    Sfx.podium.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 680;
    final snapshot = (_past ? widget.previous : widget.current)!;
    final top = (snapshot['top'] as List).cast<Map>();
    final time = DateTime.parse(snapshot['time'] as String);
    final stamp =
        '${time.day}.${time.month} · ${time.hour}:${time.minute.toString().padLeft(2, "0")}';
    final place = snapshot['me'] as int?;
    final title = _past ? 'Ötən həftə' : 'Həftənin podiumu';
    final header = Padding(
      padding: EdgeInsets.fromLTRB(8, compact ? 4 : 14, 8, 0),
      child: Column(children: [
        Row(children: [
          AnimatedBuilder(
            animation: _reveal,
            builder: (_, child) {
              final t = _reveal.cue(_chime, _chime + 200, Curves.easeOutCubic);
              if (t == 0) return const SizedBox(width: 48, height: 48);
              return Opacity(
                opacity: t,
                child: Transform.translate(
                    offset: Offset(0, 12 * (1 - t)), child: child),
              );
            },
            child: IconButton(
                tooltip: 'Bağla',
                onPressed: () => Navigator.pop(context),
                icon:
                    const Icon(Icons.close_rounded, color: Color(0xffc6e8ff))),
          ),
          Expanded(
              child: Text(title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: compact ? 22 : 27,
                      fontWeight: FontWeight.w600,
                      height: 1.15,
                      color: Colors.white))),
          const SizedBox(width: 48),
        ]),
      ]),
    );
    final footer = Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, compact ? 6 : 18),
      child: Column(children: [
        if (place != null && place > 0) ...[
          AnimatedBuilder(
              animation: _reveal,
              builder: (_, child) {
                final t = _reveal.cue(2180, 2650, Curves.easeOutCubic);
                return Opacity(
                    opacity: t,
                    child: Transform.translate(
                        offset: Offset(0, 20 * (1 - t)), child: child));
              },
              child: Container(
                padding: EdgeInsets.symmetric(
                    horizontal: 16, vertical: compact ? 8 : 14),
                decoration: BoxDecoration(
                    color: const Color(0xbb163352),
                    border:
                        Border.all(color: const Color(0xff2e5173), width: 1.5),
                    borderRadius: BorderRadius.circular(18)),
                child: Row(children: [
                  Expanded(
                      child: Text('Sənin yerin · $place',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w600))),
                  if (snapshot['xp'] != null)
                    Flexible(
                        child: Align(
                            alignment: Alignment.centerRight,
                            child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('${snapshot["xp"]} XP',
                                    style: const TextStyle(
                                        fontSize: 18,
                                        color: Color(0xff72ecdb),
                                        fontWeight: FontWeight.w700))))),
                ]),
              )),
          SizedBox(height: compact ? 10 : 18),
        ],
        AnimatedBuilder(
          animation: _reveal,
          builder: (_, child) {
            final t = _reveal.cue(_chime, _chime + 200, Curves.easeOutCubic);
            if (t == 0) return const SizedBox(height: 56);
            return Opacity(
              opacity: t,
              child: Transform.translate(
                  offset: Offset(0, 12 * (1 - t)), child: child),
            );
          },
          child: TactileButton(
            label: 'PAYLAŞ',
            icon: Icons.ios_share_rounded,
            fontWeight: FontWeight.w700,
            onPressed: () {
              if (_reveal.value < 1) _finish();
              final heading =
                  _past ? 'Ötən həftənin liderləri' : 'Həftənin liderləri';
              final date =
                  '${snapshot["mock"] == true ? "Nümunə · " : ""}$stamp';
              final result = place != null && place > 0
                  ? 'Mənim yerim · $place${snapshot["xp"] == null ? "" : " · ${snapshot["xp"]} XP"}'
                  : null;
              showIziShare(
                context,
                heading: 'Podiumu paylaş',
                title: heading,
                subject: 'HazırOl · $heading',
                message: [
                  'HazırOl · $heading',
                  date,
                  if (result != null) result
                ].join('\n'),
                images: const [AssetImage('assets/images/izi_face.png')],
                storyCard: _PodiumCard(
                    top: top,
                    title: heading,
                    date: date,
                    result: result,
                    story: true),
                squareCard: _PodiumCard(
                    top: top, title: heading, date: date, result: result),
              );
            },
          ),
        ),
        if (widget.previous != null && widget.current != null)
          TextButton(
              onPressed: () {
                if (_reveal.value < 1) _finish();
                setState(() => _past = !_past);
              },
              child: Text(_past ? 'Bu həftə' : 'Ötən həftə',
                  style: const TextStyle(color: Color(0xff8cebe2)))),
      ]),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xff091933),
        body: Stack(fit: StackFit.expand, children: [
          RepaintBoundary(child: CustomPaint(painter: _Spotlight(_reveal))),
          SafeArea(
            child: Center(
                child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: LayoutBuilder(builder: (context, bounds) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: bounds.maxHeight),
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          header,
                          Padding(
                              padding: EdgeInsets.fromLTRB(
                                  12, compact ? 8 : 32, 12, compact ? 14 : 26),
                              child: _stage(top, _reveal)),
                          footer,
                        ]),
                  ),
                );
              }),
            )),
          ),
        ]),
      ),
    );
  }
}

Widget _stage(List<Map> top, Animation<double> reveal,
        {bool sharing = false, bool story = false}) =>
    Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final rank in [2, 1, 3])
          if (top.any((e) => e['rank'] == rank))
            Flexible(
                child: _Step(
              rank: rank,
              reveal: reveal,
              sharing: sharing,
              story: story,
              members: top.where((e) => e['rank'] == rank).toList(),
            )),
      ],
    );

class _PodiumCard extends StatelessWidget {
  const _PodiumCard(
      {required this.top,
      required this.title,
      required this.date,
      required this.result,
      this.story = false});
  final bool story;
  final List<Map> top;
  final String title, date;
  final String? result;

  @override
  Widget build(BuildContext context) {
    const complete = AlwaysStoppedAnimation<double>(1);
    return MediaQuery.withNoTextScaling(
        child: DefaultTextStyle(
      style: const TextStyle(
          fontFamily: 'IziRounded',
          fontWeight: FontWeight.w700,
          color: Colors.white,
          height: 1.1),
      child: SizedBox(
          key: ValueKey(story ? 'podium-story' : 'podium-share'),
          width: 360,
          height: story ? 640 : 360,
          child: CustomPaint(
            painter: _Spotlight(complete, story: story),
            child: Padding(
                padding: story
                    ? const EdgeInsets.fromLTRB(10, 42, 10, 54)
                    : const EdgeInsets.fromLTRB(12, 12, 12, 10),
                child: Column(children: [
                  if (story) ...[
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Image.asset('assets/images/izi_face.png',
                          width: 42, height: 42),
                      const SizedBox(width: 6),
                      const Text('HazırOl',
                          style: TextStyle(
                              fontSize: 32, color: Color(0xffffbf54))),
                    ]),
                    const SizedBox(height: 9),
                    FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(title,
                            style: const TextStyle(fontSize: 30, shadows: [
                              Shadow(
                                  offset: Offset(0, 3),
                                  color: Color(0xff072044))
                            ]))),
                    const SizedBox(height: 6),
                    FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(date,
                            style: const TextStyle(
                                fontSize: 15, color: Color(0xffb8d9f1)))),
                  ] else
                    Row(children: [
                      Image.asset('assets/images/izi_face.png',
                          width: 32, height: 32),
                      const SizedBox(width: 5),
                      const Text('HazırOl',
                          style: TextStyle(
                              fontSize: 23, color: Color(0xffffbf54))),
                      const SizedBox(width: 8),
                      Expanded(
                          child: FittedBox(
                              alignment: Alignment.centerRight,
                              fit: BoxFit.scaleDown,
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(title,
                                        style: const TextStyle(fontSize: 19)),
                                    const SizedBox(height: 3),
                                    Text(date,
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xffb8d9f1))),
                                  ]))),
                    ]),
                  Expanded(
                      child: Padding(
                          padding: const EdgeInsets.only(top: 4, bottom: 10),
                          child: FittedBox(
                              fit: BoxFit.contain,
                              child: SizedBox(
                                  width: story ? 356 : 380,
                                  child: _stage(top, complete,
                                      sharing: true, story: story))))),
                  if (result != null)
                    Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 16, vertical: story ? 13 : 7),
                        decoration: BoxDecoration(
                            color: const Color(0xff163352),
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                                color: const Color(0xff2e5173), width: 1.5)),
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(result!,
                                style: TextStyle(
                                    fontSize: story ? 19 : 15,
                                    color: const Color(0xff91f9df))))),
                ])),
          )),
    ));
  }
}

class _Step extends StatelessWidget {
  const _Step(
      {required this.rank,
      required this.members,
      required this.reveal,
      required this.sharing,
      required this.story});
  final bool story;
  final bool sharing;
  final int rank;
  final List<Map> members;
  final Animation<double> reveal;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 680;
    final (light, face, edge, ink) = switch (rank) {
      1 => const (
          Color(0xffffed83),
          Color(0xffffc52c),
          Color(0xffde8708),
          Color(0xff924705)
        ),
      2 => const (
          Color(0xffeffaff),
          Color(0xffbcd9ed),
          Color(0xff7298ba),
          Color(0xff345a7b)
        ),
      _ => const (
          Color(0xffffcb98),
          Color(0xffff9960),
          Color(0xffc96036),
          Color(0xff812c15)
        ),
    };
    final start = switch (rank) { 3 => 55, 2 => 420, _ => 820 };
    final landing = switch (rank) { 3 => 420, 2 => 820, _ => 1320 };
    final height = story
        ? 72 + (3 - rank) * 31.0
        : sharing
            ? 44 + (3 - rank) * 19.0
            : compact
                ? 52 + (3 - rank) * 21.0
                : 86 + (3 - rank) * 34.0;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 164),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (rank == 1)
            _Crown(
                reveal,
                story
                    ? 62
                    : sharing
                        ? 48
                        : compact
                            ? 46
                            : 68),
          AnimatedBuilder(
              animation: reveal,
              builder: (_, child) {
                final rise = reveal.cue(start, landing, Curves.easeOutCubic);
                final pop =
                    reveal.cue(start + 80, landing + 110, Curves.easeOutBack);
                return Opacity(
                    opacity: reveal.cue(start + 80, start + 220),
                    child: Transform.translate(
                        offset: Offset(0, (1 - rise) * height),
                        child: Transform.scale(
                            scale: .67 + .33 * pop,
                            alignment: Alignment.bottomCenter,
                            child: child)));
              },
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                for (final e in members) ...[
                  FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [light, face]),
                            boxShadow: [
                              BoxShadow(color: edge, offset: const Offset(0, 3))
                            ]),
                        child: MemberAvatar(
                          userId: e['id'] ?? '',
                          initials: e['initials'] ??
                              '${e["name"]}'.characters.take(1).toString(),
                          avatar: AvatarStyle.tryParse(e['avatar']),
                          photoFileId: e['photo'],
                          initialsWhileLoading: sharing,
                          fallbackColor: light,
                          fallbackTextColor: ink,
                          isCurrentUser: e['self'] == true,
                          size: story
                              ? (rank == 1 ? 96 : 78)
                              : (rank == 1 ? 92 : 68) * (compact ? .72 : 1.0),
                        ),
                      )),
                  const SizedBox(height: 10),
                  Text('${e["name"]}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: sharing
                              ? 16
                              : compact
                                  ? 13
                                  : 15,
                          height: 1.15,
                          color: Colors.white,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('${e["xp"]} XP',
                          style: TextStyle(
                              color: light,
                              fontWeight: FontWeight.w600,
                              fontSize: 15))),
                  const SizedBox(height: 10),
                ],
              ])),
          AnimatedBuilder(
              animation: reveal,
              builder: (_, child) {
                final rise = reveal.cue(start, landing, Curves.easeOutCubic);
                final bounce =
                    math.sin(math.pi * reveal.cue(landing, landing + 210));
                return Transform.scale(
                    scaleY: rise - .046 * bounce,
                    scaleX: 1 + .02 * bounce,
                    alignment: Alignment.bottomCenter,
                    child: child);
              },
              child: DecoratedBox(
                decoration: BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color.lerp(face, light, .32)!,
                          face,
                          Color.lerp(face, edge, .38)!
                        ]),
                    borderRadius: BorderRadius.circular(16),
                    border: Border(top: BorderSide(color: light, width: 8)),
                    boxShadow: [
                      BoxShadow(color: edge, offset: const Offset(0, 6))
                    ]),
                child: SizedBox(
                    height: height,
                    width: double.infinity,
                    child: Center(
                        child: MediaQuery.withNoTextScaling(
                            child: Text('$rank',
                                style: TextStyle(
                                    fontSize: sharing
                                        ? (rank == 1 ? 46 : 32)
                                        : rank == 1
                                            ? 58
                                            : 40,
                                    height: 1,
                                    fontWeight: FontWeight.w700,
                                    color: ink,
                                    shadows: [
                                      Shadow(
                                          color: light,
                                          offset: const Offset(0, 2))
                                    ]))))),
              )),
        ]),
      ),
    );
  }
}

class _Crown extends StatelessWidget {
  const _Crown(this.reveal, this.size);
  final Animation<double> reveal;
  final double size;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: reveal,
      child: AppSvgIcon(AppIconAssets.crown, size: size),
      builder: (_, child) {
        final drop = reveal.cue(1320, _crownHit, Curves.easeInQuad);
        final bounce = math.sin(math.pi * reveal.cue(_crownHit, 2140));
        final glint =
            math.sin(math.pi * reveal.cue(_chime - 160, _chime + 160));
        return Opacity(
            opacity: reveal.cue(1320, 1540),
            child: Transform.translate(
                offset: Offset(0,
                    -(size < 50 ? 10 : 36) * (1 - drop) - bounce * size * .14),
                child: Transform.scale(
                    scale: .58 + .42 * drop,
                    child: Transform.rotate(
                        angle: -.28 * (1 - drop) + bounce * .08,
                        child: Stack(clipBehavior: Clip.none, children: [
                          child!,
                          Positioned(
                              right: -6,
                              top: -4,
                              child: Transform.scale(
                                  scale: glint,
                                  child: const Icon(Icons.auto_awesome_rounded,
                                      size: 30, color: Colors.white))),
                        ])))));
      });
}

class _Spotlight extends CustomPainter {
  _Spotlight(this.reveal, {this.story = false}) : super(repaint: reveal);
  final bool story;
  final Animation<double> reveal;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final center = Offset(w / 2, h * .4);
    final paint = Paint();
    final flash = reveal.cue(1250, _crownHit) - reveal.cue(_crownHit, 2470);
    final radius = math.min(w * .9, h * .55);
    canvas.drawRect(
        Offset.zero & size,
        paint
          ..shader = RadialGradient(colors: [
            Color.lerp(
                const Color(0xff17798e), const Color(0xff5ecadb), flash)!,
            const Color(0xff113865),
            const Color(0xff091933)
          ]).createShader(Rect.fromCircle(center: center, radius: radius)));
    paint.shader = null;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(.45 * reveal.cue(0, _length, Curves.easeOut));
    paint.shader = RadialGradient(colors: [
      Colors.white.withValues(alpha: .12 + .12 * flash),
      Colors.transparent
    ]).createShader(Rect.fromCircle(center: Offset.zero, radius: radius));
    for (int i = 0; i < 16; i++) {
      canvas.drawArc(Rect.fromCircle(center: Offset.zero, radius: radius), 0,
          .16, true, paint);
      canvas.rotate(math.pi / 8);
    }
    canvas.restore();
    paint.shader = null;
    // The spotlights sweep toward the centre on the rising strings.
    final sweep = reveal.cue(410, 1640, Curves.easeInOutCubic);
    for (final sign in [-1, 1]) {
      canvas.save();
      if (sign < 0) {
        canvas.translate(w, 0);
        canvas.scale(-1, 1);
      }
      final beam = Path()
        ..moveTo(0, h * .13)
        ..lineTo(w * (.21 + .38 * sweep), h * .68)
        ..lineTo(w * (.5 + .38 * sweep), h * .68)
        ..lineTo(0, h * .09)
        ..close();
      paint.shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [const Color(0x294fcfff), Colors.transparent])
          .createShader(beam.getBounds());
      canvas.drawPath(beam, paint);
      canvas.restore();
    }
    paint.shader = null;
    final random = math.Random(42);
    for (int i = 0; i < 36; i++) {
      final x = random.nextDouble() * w,
          y = h * (.16 + .46 * random.nextDouble());
      final shimmer = .5 + .5 * math.sin(i + reveal.value * math.pi * 8);
      final r = (i % 4 == 0 ? 5.0 : 1.8) * (1 + shimmer * .6 + flash * .5);
      paint.color =
          (i.isEven ? const Color(0xffffe27d) : const Color(0xff94eeff))
              .withValues(alpha: .36 + .58 * shimmer);
      canvas.drawPath(
          Path()
            ..moveTo(x, y - r)
            ..quadraticBezierTo(x, y, x + r * .8, y)
            ..quadraticBezierTo(x, y, x, y + r)
            ..quadraticBezierTo(x, y, x - r * .8, y)
            ..quadraticBezierTo(x, y, x, y - r),
          paint);
    }
    if (story) {
      const colors = [
        Color(0xffffce47),
        Color(0xff4fe8cf),
        Color(0xfffe9073),
        Color(0xffb595ff)
      ];
      for (final bottom in [false, true]) {
        for (int i = 0; i < 22; i++) {
          final x = random.nextDouble() * w;
          final distance = random.nextDouble() * (bottom ? 48 : 38);
          canvas.save();
          canvas.translate(x, bottom ? h - distance : distance);
          canvas.rotate(random.nextDouble() * math.pi);
          paint.color = colors[i % colors.length]
              .withValues(alpha: .45 + random.nextDouble() * .48);
          canvas.drawRRect(
              RRect.fromRectAndRadius(
                  Rect.fromCenter(
                      center: Offset.zero, width: 4, height: i.isEven ? 10 : 5),
                  const Radius.circular(2)),
              paint);
          canvas.restore();
        }
      }
    }
    final t = reveal.cue(_crownHit, _length);
    if (t <= 0 || t >= 1) return;
    const colors = [
      Color(0xffffdb55),
      Color(0xff65efda),
      Color(0xffff9082),
      Color(0xffc5b6ff)
    ];
    for (int i = 0; i < 78; i++) {
      final speed = .45 + random.nextDouble() * .65;
      final reach = random.nextDouble() * .65;
      final side = i.isEven ? 1 : -1;
      final p = (t * (1.2 + random.nextDouble() * .5)).clamp(0.0, 1.0);
      final x = w * (.5 + side * reach * (1 - math.pow(1 - p, 4))) +
          8 * math.sin(i + 14 * p);
      final y = h * (.38 - speed * 1.55 * p + 2.15 * p * p);
      if (y > h || x < 0 || x > w) continue;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(i + p * 11);
      canvas.scale(math.cos(i + p * 17), 1);
      final fade = ((y / h - .14) / .08).clamp(0.0, 1.0);
      paint.color = colors[i % 4].withValues(alpha: fade * (1 - p * p));
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(-2.5, -6, 5, 12), const Radius.circular(2)),
          paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Spotlight oldDelegate) => oldDelegate.reveal != reveal;
}
