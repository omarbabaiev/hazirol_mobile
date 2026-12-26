import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/sounds.dart';

Future<T?> showIziPanel<T>(BuildContext context, WidgetBuilder builder) {
  Sfx.uiPopupOpen.play();
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: const Color(0xB507151E),
    transitionDuration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 260),
    transitionBuilder: (_, animation, __, child) => FadeTransition(
      opacity: animation,
      child: ScaleTransition(
          scale: animation.drive(Tween(begin: .87, end: 1.0)
              .chain(CurveTween(curve: Curves.easeOutBack))),
          child: child),
    ),
    pageBuilder: (context, _, __) {
      final p = context.palette;
      return SafeArea(
          child: Padding(
        padding: MediaQuery.viewInsetsOf(context) + const EdgeInsets.all(18),
        child: Center(
            child: Container(
          constraints: const BoxConstraints(maxWidth: 380),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: p.borderStrong, width: 2),
              boxShadow: [
                BoxShadow(color: p.borderStrong, offset: const Offset(0, 5))
              ]),
          child: Material(
            color: p.surface,
            borderRadius: BorderRadius.circular(28),
            clipBehavior: Clip.antiAlias,
            child: Semantics(
                scopesRoute: true,
                explicitChildNodes: true,
                child: SingleChildScrollView(child: Builder(builder: builder))),
          ),
        )),
      ));
    },
  );
}

final _notices = Expando<VoidCallback>();

void dismissIziNotice(BuildContext context) {
  _notices[Navigator.of(context, rootNavigator: true).overlay!]?.call();
}

void showIziNotice(BuildContext context, String message,
    {bool success = false}) {
  final overlay = Navigator.of(context, rootNavigator: true).overlay!;
  _notices[overlay]?.call();
  late final OverlayEntry entry;
  AppHaptics.light();

  void close() {
    if (_notices[overlay] != close) return;
    _notices[overlay] = null;

    entry.remove();
    entry.dispose();
  }

  _notices[overlay] = close;
  entry = OverlayEntry(builder: (context) {
    final theme = Theme.of(context);
    final p = theme.extension<AppPalette>() ?? AppPalette.dark;
    final isDark = theme.brightness == Brightness.dark;
    final accent = success ? p.success : AppColors.iziOrange;
    final lip = success ? p.successShadow : const Color(0xFFD36A0A);
    final tint = success
        ? p.successTint
        : (isDark ? const Color(0xFF482A16) : const Color(0xFFFFE8CE));
    final chipInk = success
        ? (isDark ? p.success : const Color(0xFF2F7A00))
        : (isDark ? const Color(0xFFFFB966) : const Color(0xFF843700));

    return _NoticeLifetime(
        onClose: close,
        child: Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              minimum: const EdgeInsets.all(12),
              child: Align(
                  alignment: Alignment.topCenter,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 240),
                    curve: Curves.easeOutBack,
                    builder: (_, t, child) => Transform.translate(
                        offset: Offset(0, (t - 1) * 100), child: child),
                    child: Dismissible(
                      key: ValueKey(entry),
                      direction: DismissDirection.up,
                      onDismissed: (_) => close(),
                      child: Semantics(
                          liveRegion: true,
                          child: Container(
                            constraints: BoxConstraints(
                                maxWidth: 480,
                                maxHeight:
                                    MediaQuery.sizeOf(context).height * .45),
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                                color: p.surface,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(width: 2.2, color: accent),
                                boxShadow: [
                                  BoxShadow(
                                      color: lip, offset: const Offset(0, 4)),
                                  const BoxShadow(
                                      blurRadius: 18, color: Colors.black26)
                                ]),
                            child: Material(
                                color: Colors.transparent,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                          12, 10, 6, 10),
                                      child: Row(children: [
                                        Container(
                                          width: 46,
                                          height: 46,
                                          padding: const EdgeInsets.all(4),
                                          decoration: BoxDecoration(
                                            color: tint,
                                            borderRadius:
                                                BorderRadius.circular(15),
                                            border: Border.all(
                                              color: accent,
                                              width: 1.5,
                                            ),
                                          ),
                                          child: Image.asset(
                                              success
                                                  ? 'assets/images/mascot_fox_celebrate.png'
                                                  : 'assets/images/mascot_fox.png',
                                              fit: BoxFit.contain,
                                              excludeFromSemantics: true),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                            child: SingleChildScrollView(
                                                child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 2),
                                              decoration: BoxDecoration(
                                                color: tint,
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                success ? 'Əla!' : 'İzi',
                                                style: theme
                                                    .textTheme.labelSmall
                                                    ?.copyWith(
                                                        color: chipInk,
                                                        fontWeight:
                                                            FontWeight.w700),
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(message,
                                                style: theme
                                                    .textTheme.titleSmall
                                                    ?.copyWith(
                                                        color: p.ink,
                                                        fontWeight:
                                                            FontWeight.w500)),
                                          ],
                                        ))),
                                        IconButton(
                                            tooltip: 'Bağla',
                                            onPressed: close,
                                            icon: Icon(
                                                success
                                                    ? Icons.check_circle_rounded
                                                    : Icons.close_rounded,
                                                color: chipInk)),
                                      ]),
                                    ),
                                    Container(height: 3, color: accent),
                                  ],
                                )),
                          )),
                    ),
                  )),
            )));
  });
  overlay.insert(entry);
}

class _NoticeLifetime extends StatefulWidget {
  const _NoticeLifetime({required this.child, required this.onClose});
  final Widget child;
  final VoidCallback onClose;
  @override
  State<_NoticeLifetime> createState() => _NoticeLifetimeState();
}

class _NoticeLifetimeState extends State<_NoticeLifetime> {
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    timer = Timer(const Duration(seconds: 5), widget.onClose);
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
