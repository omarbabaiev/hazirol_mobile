import 'package:flutter/material.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';

/// Persists and broadcasts the user's active [ThemeMode].
class ThemeController extends ChangeNotifier {
  ThemeController({KeyValueStore? store})
      : _store = store,
        _mode = _loadInitial(store);

  static const _storageKey = 'v2_theme_mode';

  final KeyValueStore? _store;
  ThemeMode _mode;

  ThemeMode get mode => _mode;

  static ThemeMode _loadInitial(KeyValueStore? store) {
    final saved = store?.read<String>(_storageKey);
    return switch (saved) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setMode(ThemeMode next) async {
    if (_mode == next) return;
    _mode = next;
    notifyListeners();
    await _store?.write(_storageKey, next.name);
  }

  Future<void> toggle(Brightness currentBrightness) {
    final next =
        currentBrightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark;
    return setMode(next);
  }
}
