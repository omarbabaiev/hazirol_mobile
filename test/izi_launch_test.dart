import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xml/xml.dart';

XmlDocument _readXml(String path) =>
    XmlDocument.parse(File(path).readAsStringSync());

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Android launch motion targets the resting face and returns to it', () {
    const res = 'android/app/src/main/res';
    final launch = _readXml('$res/drawable/launch_background.xml');
    final theme = _readXml('$res/values-v31/styles.xml');
    final systemIcon = theme.findAllElements('item').singleWhere((item) =>
        item.getAttribute('name') == 'android:windowSplashScreenAnimatedIcon');
    final motion = _readXml('$res/drawable/izi_launch_motion.xml');
    final icon = motion.rootElement.getAttribute('android:drawable')!;
    final face = _readXml('$res/${icon.substring(1)}.xml');
    expect(systemIcon.innerText, icon);
    expect(launch.findAllElements('item').last.getAttribute('android:drawable'),
        icon);

    final parts = face.descendants
        .whereType<XmlElement>()
        .map((part) => part.getAttribute('android:name'))
        .whereType<String>()
        .toSet();
    final targets = motion.findAllElements('target');
    expect(targets.map((target) => target.getAttribute('android:name')),
        containsAll(['face', 'eye', 'wink']));
    for (final target in targets) {
      final name = target.getAttribute('android:name');
      expect(parts, contains(name));
      final animator = target.findAllElements('objectAnimator').single;
      expect(animator.getAttribute('android:duration'),
          '@integer/izi_launch_duration');
      expect(animator.getAttribute('android:startOffset'), isNull);
      final tracks = target.findAllElements('propertyValuesHolder');
      expect(tracks, isNotEmpty);
      for (final track in tracks) {
        final values = track
            .findElements('keyframe')
            .map((frame) => double.parse(frame.getAttribute('android:value')!));
        expect(values.first, values.last, reason: name);
        expect(values.toSet().length, greaterThan(1), reason: name);
      }
    }
  });

  test('iOS launch face and bundled wink have matching canvas sizes', () async {
    final scene = _readXml('ios/Runner/Base.lproj/LaunchScreen.storyboard');
    final name =
        scene.findAllElements('imageView').single.getAttribute('image');
    final open = File('ios/Runner/Assets.xcassets/$name.imageset/$name.png');
    final wink = await rootBundle.load('assets/images/izi_wink.png');

    Future<ui.Size> sizeOf(Uint8List bytes) async {
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      addTearDown(buffer.dispose);
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      addTearDown(descriptor.dispose);
      return ui.Size(descriptor.width.toDouble(), descriptor.height.toDouble());
    }

    final face = await open.readAsBytes();
    expect(await sizeOf(wink.buffer.asUint8List()), await sizeOf(face));
  });
}
