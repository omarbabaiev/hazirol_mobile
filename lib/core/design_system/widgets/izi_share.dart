import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../app_palette.dart';
import 'izi_close_button.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

Future<void> showIziShare(
  BuildContext context, {
  required String heading,
  required String title,
  required String message,
  String? detail,
  Widget? art,
  Widget? body,
  Widget? squareCard,
  Widget? storyCard,
  Widget? extraAction,
  String? subject,
  List<ImageProvider> images = const [],
}) async {
  FocusScope.of(context).unfocus();
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Bağla',
    barrierColor: Colors.black.withValues(alpha: .72),
    transitionDuration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 290),
    pageBuilder: (_, animation, __) => _ShareDialog(
      animation: animation.drive(CurveTween(curve: Curves.easeOutCubic)),
      heading: heading,
      message: message,
      subject: subject,
      images: images,
      storyCard: storyCard,
      extraAction: extraAction,
      card: squareCard ??
          _ShareCard(title: title, detail: detail, art: art, body: body),
    ),
    transitionBuilder: (_, __, ___, child) => child,
  );
}

enum _Target {
  messages('Mesajlar', Icons.chat_bubble_rounded, Color(0xff49ca59)),
  whatsapp('WhatsApp', PhosphorIconsRegular.whatsappLogo, Color(0xff00ce63)),
  instagram('Instagram', PhosphorIconsBold.instagramLogo, Color(0xffdd2372)),
  facebook('Facebook', PhosphorIconsFill.facebookLogo, Color(0xff1877f2)),
  save('Saxla', Icons.save_alt_rounded, null),
  more('Daha çox', Icons.more_horiz_rounded, null);

  const _Target(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color? color;
}

class _ShareDialog extends StatefulWidget {
  const _ShareDialog(
      {required this.animation,
      required this.heading,
      required this.message,
      required this.subject,
      required this.card,
      this.storyCard,
      this.extraAction,
      required this.images});
  final Animation<double> animation;
  final String heading, message;
  final String? subject;
  final Widget card;
  final Widget? storyCard;
  final Widget? extraAction;
  final List<ImageProvider> images;

  @override
  State<_ShareDialog> createState() => _ShareDialogState();
}

class _ShareDialogState extends State<_ShareDialog> {
  static const _channel = MethodChannel('izi/share');
  final _key = GlobalKey();
  _Target? _busy;
  String? _notice;

  Future<Uint8List> _capture() async {
    // Wait for question illustrations before rasterizing the preview.
    var failed = false;
    await Future.wait([
      for (final image in widget.images)
        precacheImage(image, context, onError: (_, __) => failed = true),
    ]).timeout(const Duration(seconds: 12));
    if (failed) throw StateError('Image unavailable');
    await WidgetsBinding.instance.endOfFrame;
    final boundary =
        _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3);
    try {
      return (await image.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<Uint8List> _story(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const bounds = Rect.fromLTWH(0, 0, 1080, 1920);
    final background = Paint();
    background.shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xffffbf54),
          Color(0xfffff6df),
          Color(0xfffff6df),
          Color(0xffffbf54)
        ],
        stops: [
          0,
          .21,
          .79,
          1
        ]).createShader(bounds);
    canvas.drawRect(bounds, background);
    canvas.drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        const Rect.fromLTWH(0, 420, 1080, 1080),
        Paint());
    final picture = recorder.endRecording();
    final story = await picture.toImage(1080, 1920);
    picture.dispose();
    image.dispose();
    try {
      return (await story.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
    } finally {
      story.dispose();
    }
  }

  Future<void> _send(_Target target) async {
    if (_busy != null) return;
    setState(() {
      _busy = target;
      _notice = null;
    });
    try {
      final capture = await _capture();
      final png = target == _Target.instagram && widget.storyCard == null
          ? await _story(capture)
          : capture;
      if (!mounted) return;
      if (target != _Target.more) {
        final status = await _channel.invokeMethod<String>(target.name, {
          'png': png,
          'text': widget.message,
          if (target == _Target.instagram)
            'metaAppId': const String.fromEnvironment('META_APP_ID').trim(),
        });
        if (!mounted) return;
        if (status == 'saved') _notice = 'Şəkil saxlanıldı';
        if (status == 'denied') _notice = 'Şəkil saxlamaq üçün icazə ver.';
        if (status != 'fallback') return;
      }
      final box = _key.currentContext!.findRenderObject()! as RenderBox;
      await Share.shareXFiles([XFile.fromData(png, mimeType: 'image/png')],
          fileNameOverrides: const ['izi.png'],
          text: widget.message,
          subject: widget.subject,
          sharePositionOrigin: MatrixUtils.transformRect(
              box.getTransformTo(null), Offset.zero & box.size));
    } catch (_) {
      _notice = 'Alınmadı. Yenidən cəhd et.';
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Widget _action(_Target target, AppPalette p) {
    final busy = _busy == target;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: _busy == null ? () => _send(target) : null,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 52,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: target.color ?? p.surfaceElevated,
            gradient: target == _Target.instagram
                ? const LinearGradient(
                    begin: Alignment.bottomLeft,
                    end: Alignment.topRight,
                    colors: [
                      Color(0xffffce45),
                      Color(0xfffb3444),
                      Color(0xffbc17aa),
                      Color(0xff5644de)
                    ],
                  )
                : null,
          ),
          child: busy
              ? const CircularProgressIndicator()
              : Icon(target.icon,
                  color: target.color == null ? p.ink : Colors.white,
                  size: target == _Target.messages ? 28 : 34),
        ),
        const SizedBox(height: 8),
        Text(target.label,
            textAlign: TextAlign.center,
            style: TextStyle(
                color: p.ink, fontSize: AppFontSize.sm, fontWeight: FontWeight.w600)),
      ]),
    );
  }

  Widget _panel(BuildContext context, bool landscape) {
    final p = context.palette;
    return Material(
      color: p.canvas,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: SafeArea(
          top: landscape,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              IziCloseHeader(
                  child: Text(_notice ?? widget.heading,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: AppFontSize.sm,
                          fontWeight: FontWeight.w800,
                          color: p.muted))),
              const SizedBox(height: 14),
              if (widget.extraAction != null) widget.extraAction!,
              LayoutBuilder(
                  builder: (_, bounds) => Wrap(runSpacing: 24, children: [
                        for (final target in _Target.values)
                          SizedBox(
                              width: bounds.maxWidth / 4,
                              child: _action(target, p)),
                      ])),
            ]),
          )),
    );
  }

  Widget _preview(bool landscape) {
    final preview = ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: RepaintBoundary(
          key: _key,
          child: _busy == _Target.instagram
              ? widget.storyCard ?? widget.card
              : widget.card),
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.pop(context),
      child: SafeArea(
          bottom: landscape,
          child: Center(
            child: FractionallySizedBox(
              widthFactor: .8,
              heightFactor: .9,
              child: FadeTransition(
                  opacity: widget.animation,
                  child: SlideTransition(
                    position:
                        Tween(begin: const Offset(0, .2), end: Offset.zero)
                            .animate(widget.animation),
                    child: FittedBox(
                        fit: BoxFit.contain,
                        child: GestureDetector(
                          onTap: () {},
                          excludeFromSemantics: true,
                          child: preview,
                        )),
                  )),
            ),
          )),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final size = constraints.biggest;
      final landscape = size.width > size.height && size.width >= 560;
      return Material(
          type: MaterialType.transparency,
          child: Flex(
            direction: landscape ? Axis.horizontal : Axis.vertical,
            children: [
              Expanded(child: _preview(landscape)),
              SlideTransition(
                position: Tween(begin: const Offset(0, 1), end: Offset.zero)
                    .animate(widget.animation),
                child: Container(
                  width: landscape ? size.width * .51 : size.width,
                  constraints: BoxConstraints(
                      maxHeight: size.height * (landscape ? 1 : .53)),
                  child: _panel(context, landscape),
                ),
              ),
            ],
          ));
    });
  }
}

class _ShareCard extends StatelessWidget {
  const _ShareCard({required this.title, this.detail, this.art, this.body});
  final String title;
  final String? detail;
  final Widget? art, body;

  @override
  Widget build(BuildContext context) {
    final paper = BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xffffdf99), width: 2));
    return MediaQuery.withNoTextScaling(
        child: DefaultTextStyle(
            style: const TextStyle(
                fontFamily: 'IziRounded',
                color: AppColors.lightText,
                fontSize: AppFontSize.lg,
                fontWeight: FontWeight.w700),
            child: Container(
                width: 360,
                height: 360,
                color: const Color(0xfffff6df),
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
                child: Column(children: [
                  Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Image.asset('assets/images/izi_face.png', height: 34),
                        const Text('HazırOl',
                            style: TextStyle(
                                color: AppColors.iziOrange,
                                fontSize: AppFontSize.xxl,
                                fontWeight: FontWeight.w900)),
                      ]),
                  Expanded(
                      child: Padding(
                          padding: const EdgeInsets.fromLTRB(10, 12, 10, 2),
                          child: Stack(fit: StackFit.expand, children: [
                            Transform.rotate(
                                angle: .105,
                                child: DecoratedBox(decoration: paper)),
                            Container(
                                decoration: paper,
                                padding: const EdgeInsets.all(16),
                                child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: SizedBox(
                                      width: 272,
                                      child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (art != null) ...[
                                              art!,
                                              const SizedBox(height: 10)
                                            ],
                                            Text(title,
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                    fontSize: body == null
                                                        ? AppFontSize.xl
                                                        : AppFontSize.lg)),
                                            if (detail != null) ...[
                                              const SizedBox(height: 6),
                                              Text(detail!,
                                                  textAlign: TextAlign.center,
                                                  style: const TextStyle(
                                                      color: Color(0xff58666c),
                                                      fontSize: AppFontSize.md,
                                                      fontWeight:
                                                          FontWeight.w600))
                                            ],
                                            if (body != null) ...[
                                              const SizedBox(height: 10),
                                              body!
                                            ],
                                          ]),
                                    ))),
                          ]))),
                ]))));
  }
}
