// Run with flutter test tool/render_widget_guide.dart to regenerate the iOS clip.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/features/energy/widget_phone.dart';

void main() {
  testWidgets('Render silent PiP guide', (tester) async {
    final key = GlobalKey();
    final dir = Directory.systemTemp.createTempSync('widget-film');
    addTearDown(() => dir.deleteSync(recursive: true));
    for (final (family, asset) in [
      ('IziRounded', 'assets/fonts/IziRounded-Bold.ttf'),
      ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf')
    ]) {
      await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
    }
    const fps = 24;
    for (int frame = 0; frame < fps * 8; frame++) {
      await tester.pumpWidget(Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
              child: RepaintBoundary(
                  key: key,
                  child: SizedBox(
                      width: 264,
                      height: 496,
                      child: ColoredBox(
                          color: const Color(0xff131f23),
                          child: WidgetPhone(seconds: frame / fps)))))));
      if (frame == 0) {
        await tester.runAsync(() => precacheImage(
            const AssetImage('assets/images/izi_energy.png'),
            key.currentContext!));
      }
      await tester.pump();
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        await File('${dir.path}/$frame.png')
            .writeAsBytes(data!.buffer.asUint8List());
      });
    }
    final result = await tester.runAsync(() => Process.run('ffmpeg', [
          '-y',
          '-loglevel',
          'error',
          '-framerate',
          '$fps',
          '-i',
          '${dir.path}/%d.png',
          '-c:v',
          'libx264',
          '-crf',
          '18',
          '-pix_fmt',
          'yuv420p',
          '-movflags',
          '+faststart',
          'assets/widget_guide.mp4'
        ]));
    expect(result?.exitCode, 0, reason: result?.stderr.toString());
  }, timeout: const Timeout(Duration(minutes: 3)));
}
