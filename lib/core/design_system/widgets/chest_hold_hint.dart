import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

class ChestHoldHint extends StatelessWidget {
  const ChestHoldHint({
    super.key,
    required this.onStart,
    required this.onRelease,
    required this.onActivate,
    required this.hold,
  });

  final void Function(PointerDownEvent) onStart;
  final void Function(PointerEvent) onRelease;
  final VoidCallback onActivate;
  final Animation<double> hold;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        onTap: onActivate,
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: onStart,
          onPointerUp: onRelease,
          onPointerCancel: onRelease,
          onPointerMove: (event) {
            if (!(Offset.zero & context.size!).contains(event.localPosition)) {
              onRelease(event);
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: FadeTransition(
              opacity: Tween(begin: .74, end: 1.0).animate(hold),
              child: const Text(
                'Almaq üçün basıb saxla',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: AppFontSize.md,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      );
}
