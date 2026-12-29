import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

List<String> recordLaunchedUrls(WidgetTester tester) {
  const channel = MethodChannel('plugins.flutter.io/url_launcher');
  final messenger = tester.binding.defaultBinaryMessenger;
  final urls = <String>[];
  messenger.setMockMethodCallHandler(channel, (call) async {
    if (call.method != 'launch') throw MissingPluginException();
    urls.add(call.arguments['url'] as String);
    return true;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  return urls;
}
