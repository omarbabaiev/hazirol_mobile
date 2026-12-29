import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:xml/xml.dart';

XmlDocument _readXml(String path) =>
    XmlDocument.parse(File(path).readAsStringSync());

void main() {
  const res = 'android/app/src/main/res';

  test('Native launch screens start with the same launcher face', () {
    final launch = _readXml('$res/drawable/launch_background.xml');
    final theme = _readXml('$res/values-v31/styles.xml');
    final systemIcon = theme.findAllElements('item').singleWhere((item) =>
        item.getAttribute('name') == 'android:windowSplashScreenAnimatedIcon');
    expect(systemIcon.innerText, '@drawable/izi_launch_face');
    expect(launch.findAllElements('item').last.getAttribute('android:drawable'),
        systemIcon.innerText);
    final scene = _readXml('ios/Runner/Base.lproj/LaunchScreen.storyboard');
    expect(scene.findAllElements('imageView').single.getAttribute('image'),
        'izi_launch_face');
  });

  for (final suffix in ['', '_wink']) {
    test('Splash uses the launcher foreground for izi$suffix', () {
      final name = 'izi_launch${suffix}_face';
      final source = 'izi${suffix}_face';
      final frame = _readXml('$res/drawable/$name.xml');
      final item = frame.findAllElements('item').single;
      expect(item.getAttribute('android:drawable'), '@drawable/$source');
      expect(item.getAttribute('android:width'), '288dp');
      expect(item.getAttribute('android:height'), '288dp');
      final ios = File('ios/Runner/Assets.xcassets/$name.imageset/$name.png');
      expect(ios.readAsBytesSync(),
          File('$res/drawable-xxxhdpi/$source.png').readAsBytesSync());
    });
  }
}
