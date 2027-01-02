import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/data/models/study_preferences.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import '../profile_typography.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

Color settingsActionInk(BuildContext context) =>
    context.palette.accentFor('general').inkFor(context.palette.brightness);

// On white, darken İzi orange so thin borders and checks stay visible.
Color settingsControl(BuildContext context) =>
    context.palette.brightness == Brightness.dark
        ? AppColors.iziOrange
        : const Color(0xFFC95C00);

TextStyle settingsLabel(BuildContext context) =>
    Theme.of(context).textTheme.titleLarge!.copyWith(
        fontSize: AppFontSize.lg,
        fontWeight: FontWeight.w500,
        letterSpacing: 0,
        height: 1.3);

void openSettings(BuildContext context, Widget page) {
  AppHaptics.select();
  Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
}

class SettingsPage extends StatelessWidget {
  const SettingsPage(
      {super.key,
      required this.title,
      required this.children,
      this.action,
      this.close = false});
  final String title;
  final List<Widget> children;
  final Widget? action;
  final bool close;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        actions: action == null ? null : [action!],
        toolbarHeight: 50,
        leading: close
            ? const IziCloseButton(tooltip: 'Ayarları bağla')
            : const BackButton(),
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(title)),
        bottom: PreferredSize(
            preferredSize: const Size.fromHeight(2),
            child: Divider(height: 2, thickness: 2, color: p.border)),
      ),
      body: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 580),
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: children),
                )),
          )),
    );
  }
}

class SettingsHeading extends StatelessWidget {
  const SettingsHeading(this.title, {super.key, this.first = false});
  final String title;
  final bool first;
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!first) ...[
            const SizedBox(height: 16),
            Divider(height: 2, thickness: 2, color: context.palette.border),
          ],
          Padding(
              padding: const EdgeInsets.only(top: 30, bottom: 18),
              child: Semantics(
                  header: true,
                  child: Text(title,
                      style: profileHeading(context).copyWith(
                          color: context.palette.questionInk,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 1.0)))),
        ],
      );
}

class SettingsRow extends StatelessWidget {
  const SettingsRow(this.label,
      {super.key,
      required this.onTap,
      this.description,
      this.status,
      this.trailing});
  final String label;
  final String? description, status;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: trailing == null ? 54 : 58),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(label, style: settingsLabel(context)),
                  if (description != null) ...[
                    const SizedBox(height: 4),
                    Text(description!,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontSize: AppFontSize.md,
                            color: Color.lerp(p.ink, p.muted, .42))),
                  ],
                  if (status != null) ...[
                    const SizedBox(height: 3),
                    Text(status!,
                        style: TextStyle(
                            color: settingsActionInk(context),
                            fontWeight: FontWeight.w500,
                            fontSize: AppFontSize.md)),
                  ],
                ])),
            const SizedBox(width: 16),
            trailing ??
                Icon(PhosphorIconsRegular.caretRight, size: 22, color: p.ink),
          ]),
        ),
      ),
    );
  }
}

class SettingsToggle extends StatelessWidget {
  const SettingsToggle(this.label,
      {super.key, this.description, required this.value, required this.onChanged});
  final String? description;
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = value ? settingsControl(context) : p.borderStrong;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160);
    return MergeSemantics(
        child: Semantics(
      toggled: value,
      enabled: onChanged != null,
      child: SettingsRow(
        label,
        description: description,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        trailing: SizedBox(
            width: 54,
            height: 32,
            child: Stack(alignment: Alignment.center, children: [
              AnimatedContainer(
                  duration: duration,
                  height: 23,
                  decoration: BoxDecoration(
                      color: color, borderRadius: BorderRadius.circular(15))),
              AnimatedAlign(
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                duration: duration,
                curve: Curves.easeOutCubic,
                child: AnimatedContainer(
                    duration: duration,
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                        color: p.canvas,
                        border: Border.all(color: color, width: 2),
                        borderRadius: BorderRadius.circular(9),
                        boxShadow: [
                          BoxShadow(color: color, offset: const Offset(0, 2))
                        ])),
              ),
            ])),
      ),
    ));
  }
}

class StudyToggle extends StatefulWidget {
  const StudyToggle(this.label, this.option, {super.key});
  final String label;
  final StudyOption option;
  @override
  State<StudyToggle> createState() => _StudyToggleState();
}

class _StudyToggleState extends State<StudyToggle> {
  bool _busy = false;
  @override
  Widget build(BuildContext context) {
    final prefs = AppScope.of(context).studyPreferences;
    return SettingsToggle(widget.label,
        value: prefs.enabled(widget.option),
        onChanged: _busy
            ? null
            : (next) async {
                setState(() => _busy = true);
                AppHaptics.select();
                try {
                  await prefs.setEnabled(widget.option, next);
                } catch (_) {
                  if (context.mounted) {
                    showIziNotice(context, 'Ayar yadda saxlanmadı.');
                  }
                } finally {
                  if (mounted) setState(() => _busy = false);
                }
              });
  }
}

Future<bool?> confirmRemoval(BuildContext context,
    {required String title, required String message, required String action}) {
  // A recent save notice can cover the sheet's close button on short screens.
  dismissIziNotice(context);
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    backgroundColor: context.palette.canvas,
    barrierColor: Colors.black.withValues(alpha: .8),
    builder: (ctx) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            IziCloseHeader(
                closeButton: IziCloseButton(
                    tooltip: 'Ləğv et',
                    onPressed: () => Navigator.pop(ctx, false)),
                child: Text(title,
                    textAlign: TextAlign.center,
                    style: settingsLabel(ctx).copyWith(fontSize: AppFontSize.xl))),
            const SizedBox(height: 18),
            Text(message,
                textAlign: TextAlign.center,
                style:
                    Theme.of(ctx).textTheme.bodyLarge?.copyWith(fontSize: AppFontSize.md)),
            const SizedBox(height: 12),
            const ExcludeSemantics(
                child: HazirolMascot(
                    mood: MascotMood.thinking,
                    size: 126,
                    showShadowPad: false)),
            const SizedBox(height: 20),
            TactileButton(
                label: action,
                variant: TactileButtonVariant.error,
                onPressed: () => Navigator.pop(ctx, true)),
          ]),
        )),
  );
}
