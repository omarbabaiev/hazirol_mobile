import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_press.dart';
import 'package:hazirol_mobile/core/network/push_notifications.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

const _defaultOrangeShadow = Color(0xFFD46A00);

const _presets = <(int, int, String)>[
  (9, 0, '09:00'),
  (14, 0, '14:00'),
  (18, 0, '18:00'),
  (20, 0, '20:00'),
  (22, 0, '22:00'),
];

/// Duo/İzi styled tactile card button displaying the selected reminder time.
class IziReminderTimeChip extends StatefulWidget {
  const IziReminderTimeChip({
    super.key,
    required this.timeLabel,
    required this.onTap,
    this.accent,
  });

  final String timeLabel;
  final VoidCallback? onTap;
  final SubjectAccent? accent;

  @override
  State<IziReminderTimeChip> createState() => _IziReminderTimeChipState();
}

class _IziReminderTimeChipState extends State<IziReminderTimeChip> {
  late final TactilePressController _press;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _press = TactilePressController(onChanged: _setPressed);
  }

  @override
  void didUpdateWidget(covariant IziReminderTimeChip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onTap == null && _pressed) {
      _press.cancel();
    }
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _setPressed(bool next) {
    if (_pressed == next) return;
    if (mounted) {
      setState(() => _pressed = next);
    } else {
      _pressed = next;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = palette.brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    final accentColor = widget.accent?.primary ?? AppColors.iziOrange;
    final inkAccent = isDark
        ? (widget.accent?.primary ?? AppColors.iziOrange)
        : (widget.accent?.inkFor(palette.brightness) ??
            const Color(0xFF9C4900));
    final tint = isDark
        ? accentColor.withValues(alpha: 0.16)
        : accentColor.withValues(alpha: 0.12);

    return Semantics(
      button: true,
      label: 'Xatırlatma saatı: ${widget.timeLabel}. Dəyişmək üçün toxun.',
      child: TactilePressListener(
        controller: _press,
        enabled: widget.onTap != null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapCancel: widget.onTap == null ? null : _press.cancel,
          onTapUp: widget.onTap == null
              ? null
              : (_) {
                  AppHaptics.light();
                  widget.onTap!();
                },
          child: AnimatedContainer(
            duration: TactilePressController.animationDuration(
              pressed: _pressed,
              reduceMotion: MediaQuery.disableAnimationsOf(context),
            ),
            curve: Curves.easeOut,
          transform: Matrix4.translationValues(0, _pressed ? 3 : 0, 0),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: _pressed ? accentColor : palette.borderStrong,
              width: 2,
            ),
            boxShadow: _pressed
                ? const []
                : [
                    BoxShadow(
                      color: palette.border,
                      offset: const Offset(0, 3),
                      blurRadius: 0,
                    ),
                  ],
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(
                  PhosphorIconsFill.clock,
                  color: inkAccent,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Xatırlatma saatı',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelLarge?.copyWith(
                        color: palette.muted,
                        fontSize: AppFontSize.xs,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      widget.timeLabel,
                      style: text.titleLarge?.copyWith(
                        color: palette.ink,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  'Dəyiş',
                  style: text.labelLarge?.copyWith(
                    color: inkAccent,
                    fontSize: AppFontSize.sm,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}

/// Opens a Duo/İzi styled modal sheet to pick the daily reminder hour & minute.
Future<TimeOfDay?> showIziTimePicker(
  BuildContext context, {
  required TimeOfDay initialTime,
  SubjectAccent? accent,
}) {
  return showModalBottomSheet<TimeOfDay>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _IziTimePickerSheet(
      initialTime: initialTime,
      accent: accent,
    ),
  );
}

class _IziTimePickerSheet extends StatefulWidget {
  const _IziTimePickerSheet({
    required this.initialTime,
    this.accent,
  });

  final TimeOfDay initialTime;
  final SubjectAccent? accent;

  @override
  State<_IziTimePickerSheet> createState() => _IziTimePickerSheetState();
}

class _IziTimePickerSheetState extends State<_IziTimePickerSheet> {
  late int _hour;
  late int _minute;
  late final FixedExtentScrollController _hourController;
  late final FixedExtentScrollController _minuteController;

  @override
  void initState() {
    super.initState();
    _hour = widget.initialTime.hour;
    _minute = widget.initialTime.minute;
    _hourController = FixedExtentScrollController(initialItem: _hour);
    _minuteController = FixedExtentScrollController(initialItem: _minute);
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  void _selectPreset(int hour, int minute) {
    AppHaptics.light();
    final reduced = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _hour = hour;
      _minute = minute;
    });
    if (reduced) {
      _hourController.jumpToItem(hour);
      _minuteController.jumpToItem(minute);
    } else {
      _hourController.animateToItem(
        hour,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
      _minuteController.animateToItem(
        minute,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = palette.brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    final accentColor = widget.accent?.primary ?? AppColors.iziOrange;
    final accentShadow = widget.accent?.shadow ?? _defaultOrangeShadow;
    final onAccent = AppColors.onAccent(accentColor);
    final selectedLabel =
        PushNotificationCoordinator.formatReminderTime(_hour, _minute);

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
        border: Border(
          top: BorderSide(color: palette.borderStrong, width: 2),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 5,
                decoration: BoxDecoration(
                  color: palette.borderStrong,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Xatırlatma saatı',
                textAlign: TextAlign.center,
                style: text.headlineSmall?.copyWith(
                  color: palette.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Sənə uyğun vaxtı seç — $selectedLabel',
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(
                  color: palette.muted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                alignment: WrapAlignment.center,
                children: [
                  for (final preset in _presets)
                    _PresetTimeChip(
                      label: preset.$3,
                      selected: _hour == preset.$1 && _minute == preset.$2,
                      accentColor: accentColor,
                      accentShadow: accentShadow,
                      onAccent: onAccent,
                      onTap: () => _selectPreset(preset.$1, preset.$2),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Builder(builder: (context) {
                final textScale =
                    MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
                final rowExtent = (46.0 * textScale).roundToDouble();
                return Container(
                  height: (rowExtent * 3.4).roundToDouble(),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: palette.canvas,
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    border: Border.all(color: palette.borderStrong, width: 2),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      IgnorePointer(
                        child: Container(
                          height: rowExtent,
                          decoration: BoxDecoration(
                            color: accentColor.withValues(
                              alpha: isDark ? 0.18 : 0.14,
                            ),
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(
                              color: accentColor.withValues(alpha: 0.55),
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            child: CupertinoPicker.builder(
                              scrollController: _hourController,
                              itemExtent: rowExtent,
                              squeeze: 1.15,
                              useMagnifier: true,
                              magnification: 1.08,
                              selectionOverlay: const SizedBox.shrink(),
                              childCount: 24,
                              onSelectedItemChanged: (value) {
                                AppHaptics.light();
                                setState(() => _hour = value);
                            },
                            itemBuilder: (_, index) => Center(
                              child: Text(
                                index.toString().padLeft(2, '0'),
                                style: text.headlineSmall?.copyWith(
                                  color: index == _hour
                                      ? palette.ink
                                      : palette.muted,
                                  fontWeight: index == _hour
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                          ),
                          child: Text(
                            ':',
                            style: text.headlineSmall?.copyWith(
                              color: palette.ink,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Expanded(
                          child: CupertinoPicker.builder(
                            scrollController: _minuteController,
                            itemExtent: rowExtent,
                            squeeze: 1.15,
                            useMagnifier: true,
                            magnification: 1.08,
                            selectionOverlay: const SizedBox.shrink(),
                            childCount: 60,
                            onSelectedItemChanged: (value) {
                              AppHaptics.light();
                              setState(() => _minute = value);
                            },
                            itemBuilder: (_, index) => Center(
                              child: Text(
                                index.toString().padLeft(2, '0'),
                                style: text.headlineSmall?.copyWith(
                                  color: index == _minute
                                      ? palette.ink
                                      : palette.muted,
                                  fontWeight: index == _minute
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                );
              }),
              const SizedBox(height: AppSpacing.xl),
              TactileButton(
                label: 'TƏSDİQLƏ',
                fontWeight: FontWeight.w700,
                backgroundColor: accentColor,
                shadowColor: accentShadow,
                onPressed: () => Navigator.of(context).pop(
                  TimeOfDay(hour: _hour, minute: _minute),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PresetTimeChip extends StatelessWidget {
  const _PresetTimeChip({
    required this.label,
    required this.selected,
    required this.accentColor,
    required this.accentShadow,
    required this.onAccent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accentColor;
  final Color accentShadow;
  final Color onAccent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onTap,
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 140),
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: selected ? accentColor : palette.canvas,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: selected ? accentShadow : palette.borderStrong,
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: selected ? accentShadow : palette.border,
                  offset: const Offset(0, 2),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Text(
              label,
              style: text.labelLarge?.copyWith(
                color: selected ? onAccent : palette.ink,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
