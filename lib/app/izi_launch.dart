import 'package:hazirol_mobile/core/sounds.dart';
import 'package:flutter/material.dart';

class IziLaunch extends StatefulWidget {
  const IziLaunch({super.key, required this.child});
  final Widget child;

  @override
  State<IziLaunch> createState() => _IziLaunchState();
}

class _IziLaunchState extends State<IziLaunch>
    with SingleTickerProviderStateMixin {
  static const face = AssetImage('assets/images/izi_face.png');
  static const wink = AssetImage('assets/images/izi_wink.png');
  static const word = AssetImage('assets/images/izi_word.png');
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  );
  bool started = false;
  bool done = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      done = true;
      return;
    }
    WidgetsBinding.instance.deferFirstFrame();
    prepare();
  }

  Future<void> prepare() async {
    try {
      // Keep the native launch screen visible while the first frame is deferred.
      await Future.wait([
        Future<void>.delayed(const Duration(milliseconds: 650)),
        for (final image in [face, wink, word]) precacheImage(image, context),
      ]);
    } finally {
      WidgetsBinding.instance.allowFirstFrame();
    }
    if (!mounted) return;

    void playWink() {
      if (controller.value >= .18) {
        controller.removeListener(playWink);
        Sfx.iziWink.play();
      }
    }

    controller.addListener(playWink);
    await controller.forward();
    if (mounted) setState(() => done = true);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (done) return widget.child;
    final size = MediaQuery.sizeOf(context);
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    final width = size.shortestSide;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: const Color(0xffff8d22),
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: controller,
              builder: (context, child) => Image(
                image: controller.value >= .18 && controller.value < .51
                    ? wink
                    : face,
                gaplessPlayback: true,
                width: ios ? width * .42 : 164,
              ),
            ),
            Positioned(
              bottom: ios ? size.height * .10 - width * .065 : 52,
              child: Image(image: word, width: ios ? width * .52 : 176),
            ),
          ],
        ),
      ),
    );
  }
}
