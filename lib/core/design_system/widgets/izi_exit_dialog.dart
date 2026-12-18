import 'package:hazirol_mobile/core/sounds.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';

Future<bool?> showIziExitDialog(
  BuildContext context, {
  required String title,
  required String message,
  String stayLabel = 'Qal',
  bool signingOut = false,
}) {
  Sfx.uiPopupOpen.play();
  return showDialog<bool>(
    context: context,
    barrierColor: const Color(0xAA071116),
    builder: (context) {
      final palette = context.palette;
      final text = Theme.of(context).textTheme;
      return Dialog(
        insetPadding: const EdgeInsets.all(20),
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 380),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: palette.borderStrong, width: 2),
            boxShadow: [
              BoxShadow(color: palette.borderStrong, offset: const Offset(0, 5))
            ],
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                    child: HazirolMascot(
                  mood: signingOut ? MascotMood.takeBreak : MascotMood.thinking,
                  size: MediaQuery.sizeOf(context).height < 550 ? 72 : 112,
                  showShadowPad: false,
                )),
                const SizedBox(height: 12),
                Semantics(
                    namesRoute: true,
                    header: true,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: text.titleLarge?.copyWith(
                          color: palette.ink,
                          fontWeight: FontWeight.w900,
                          height: 1.18),
                    )),
                const SizedBox(height: 10),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: text.bodyMedium
                      ?.copyWith(color: palette.muted, height: 1.4),
                ),
                const SizedBox(height: 22),
                TactileButton(
                  variant: TactileButtonVariant.success,
                  label: stayLabel,
                  onPressed: () => Navigator.pop(context, false),
                ),
                const SizedBox(height: 6),
                TactileButton(
                  variant: TactileButtonVariant.ghost,
                  foregroundColor: palette.error,
                  label: 'Çıx',
                  onPressed: () => Navigator.pop(context, true),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
