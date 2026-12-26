import 'package:flutter/material.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';

/// The app uses dark mode exclusively. Kept for compatibility with existing
/// dependency wiring and tests.
class ThemeController extends ChangeNotifier {
  ThemeController({KeyValueStore? store});

  ThemeMode get mode => ThemeMode.dark;

  Future<void> setMode(ThemeMode next) async {}

  Future<void> toggle(Brightness currentBrightness) async {}
}
