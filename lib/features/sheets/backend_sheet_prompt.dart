import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_logger.dart';
import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/data/api/api_extras_repository.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/features/sheets/backend_sheet_view.dart';

/// Fetches and displays occasional backend-driven İzi bottom sheets on the home
/// path while keeping strict single-modal, cooldown, and session guards.
class BackendSheetPrompt extends StatefulWidget {
  const BackendSheetPrompt({super.key});

  /// Shared flag so secondary prompts (e.g. friend streak invites) never stack.
  static bool get isPresenting => _isPresenting;
  static bool _isPresenting = false;

  @override
  State<BackendSheetPrompt> createState() => _BackendSheetPromptState();
}

class _BackendSheetPromptState extends State<BackendSheetPrompt> {
  static const _checkThrottle = Duration(minutes: 2);

  final _shownKeys = <String>{};
  late final AppLifecycleListener _lifecycle;
  Timer? _check;
  DateTime? _lastFetch;
  int? _lastDayOrdinal;
  String? _lastUserId;
  bool _visible = false;
  bool _returningFromPrompt = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: (_) => _syncVisibility());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userId = AppScope.maybeOf(context)?.authRepository.currentUser?.id;
    if (userId != _lastUserId) {
      _lastUserId = userId;
      _shownKeys.clear();
      _lastFetch = null;
      _lastDayOrdinal = null;
    }
    _syncVisibility();
  }

  bool get _onPath {
    final shell = AppShellScope.maybeOf(context);
    return ModalRoute.isCurrentOf(context) == true &&
        (shell?.selectedIndex ?? 0) == 0 &&
        shell?.selectedId != 'more' &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  }

  void _syncVisibility() {
    final visible = _onPath;
    if (visible == _visible) return;
    _visible = visible;
    _check?.cancel();
    _check = null;
    if (!visible) return;
    if (_returningFromPrompt) {
      _returningFromPrompt = false;
      return;
    }
    _check = Timer(const Duration(milliseconds: 450), _load);
  }

  int _bakuDayOrdinal() {
    final now = BakuClock.now();
    return DateTime.utc(now.year, now.month, now.day)
            .millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
  }

  Future<void> _load() async {
    final check = _check;
    if (!mounted || BackendSheetPrompt._isPresenting) return;
    final deps = AppScope.of(context);
    final auth = deps.authRepository;
    final viewer = auth.currentUser;
    final extras = deps.extrasRepository;
    if (extras == null ||
        !auth.isAuthenticated ||
        viewer == null ||
        viewer.provider == AuthProviderType.guest) {
      return;
    }

    final today = _bakuDayOrdinal();
    final now = DateTime.now();
    if (_lastDayOrdinal == today &&
        _lastFetch != null &&
        now.difference(_lastFetch!) < _checkThrottle) {
      return;
    }
    _lastDayOrdinal = today;
    _lastFetch = now;

    final sheets = await extras.fetchSheets().catchError((Object error) {
      logIgnoredError('backend_sheets.fetch', error);
      return const <BackendSheet>[];
    });
    bool stillOnPath() =>
        mounted &&
        check == _check &&
        _onPath &&
        !BackendSheetPrompt._isPresenting &&
        auth.isAuthenticated &&
        viewer.id == auth.currentUser?.id;
    if (!stillOnPath() || sheets.isEmpty) return;

    final sheet =
        sheets.where((item) => !_shownKeys.contains(item.key)).firstOrNull;
    if (sheet == null) return;

    _shownKeys.add(sheet.key);
    BackendSheetPrompt._isPresenting = true;
    _returningFromPrompt = true;

    unawaited(
      extras
          .recordSheetEvent(sheetKey: sheet.key, event: 'SHOWN')
          .catchError((Object error) =>
              logIgnoredError('backend_sheets.shown', error)),
    );

    var outcomeReported = false;
    try {
      if (!mounted) return;
      final result = await showBackendSheet(
        context,
        sheet: sheet,
        onOutcome: (outcome) async {
          outcomeReported = true;
          final event =
              outcome == BackendSheetOutcome.primary ? 'PRIMARY' : 'DISMISS';
          try {
            await extras.recordSheetEvent(sheetKey: sheet.key, event: event);
          } catch (error) {
            logIgnoredError('backend_sheets.outcome', error);
          }
        },
      );
      if (!outcomeReported && result == null) {
        unawaited(
          extras
              .recordSheetEvent(sheetKey: sheet.key, event: 'DISMISS')
              .catchError((Object error) =>
                  logIgnoredError('backend_sheets.dismiss', error)),
        );
      }
    } finally {
      BackendSheetPrompt._isPresenting = false;
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _check?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
