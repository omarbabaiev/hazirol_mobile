import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/subject_visuals.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

/// Compact in the course menu, full width in the numbered unit picker.
class SubjectCard extends StatefulWidget {
  const SubjectCard({
    super.key,
    required this.subject,
    required this.onTap,
    this.unitNumber,
    this.selected = false,
  });

  final Subject subject;
  final VoidCallback onTap;
  final int? unitNumber;
  final bool selected;

  @override
  State<SubjectCard> createState() => _SubjectCardState();
}

class _SubjectCardState extends State<SubjectCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final subject = widget.subject;
    final palette = context.palette;
    final accent = palette.accentFor(subject.accentKey);
    final ink = accent.inkFor(palette.brightness);
    final tint = accent.tint(palette.brightness);
    final compact = widget.unitNumber == null;
    final complete = subject.progress == 1;
    final styles = Theme.of(context).textTheme;
    final edge = widget.selected ? accent.primary : palette.borderStrong;
    final radius = BorderRadius.circular(20);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final offset = _pressed && !reduced ? 4.0 : 0.0;
    final badge = Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: compact ? 62 : 54,
          height: compact ? 62 : 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: widget.selected ? palette.canvas : tint,
            borderRadius: BorderRadius.circular(17),
          ),
          child: AppSvgIcon(subjectSvgFor(subject.iconKey),
              size: compact ? 52 : 44),
        ),
        if (complete)
          Positioned(
            right: -4,
            bottom: -3,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary,
                border: Border.all(color: palette.canvas, width: 2),
              ),
              child: const Icon(Icons.star_rounded,
                  size: 19, color: AppColors.darkBackground),
            ),
          ),
      ],
    );
    final name = Text(
      subject.name,
      textAlign: compact ? TextAlign.center : TextAlign.start,
      style: styles.titleMedium?.copyWith(
        fontSize: compact ? AppFontSize.sm : AppFontSize.lg,
        fontWeight: FontWeight.w900,
        height: 1.15,
      ),
    );
    final progress = ChunkyProgressBar(
      value: subject.progress,
      height: compact ? 8 : 12,
      color: complete ? AppColors.primary : accent.primary,
      animate: !reduced,
    );
    return Semantics(
      button: true,
      selected: compact ? null : widget.selected,
      value:
          compact ? '${subject.completedTopics}/${subject.topicCount}' : null,
      child: InkWell(
        borderRadius: radius,
        onHighlightChanged: (down) => setState(() => _pressed = down),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: reduced ? Duration.zero : const Duration(milliseconds: 85),
          curve: Curves.easeOut,
          margin: EdgeInsets.only(top: offset, bottom: 4 - offset),
          padding: compact
              ? const EdgeInsets.fromLTRB(6, 10, 6, 12)
              : const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: widget.selected
                ? tint
                : compact
                    ? palette.surface
                    : palette.canvas,
            borderRadius: radius,
            border: Border.all(color: edge, width: 2),
            boxShadow: [
              BoxShadow(
                  color: widget.selected ? accent.shadow : edge,
                  offset: Offset(0, 4 - offset))
            ],
          ),
          child: compact
              ? Column(children: [
                  badge,
                  const SizedBox(height: 8),
                  SizedBox(
                      height: 22,
                      child: FittedBox(fit: BoxFit.scaleDown, child: name)),
                  const SizedBox(height: 8),
                  Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: progress),
                ])
              : Row(children: [
                  badge,
                  const SizedBox(width: 12),
                  Expanded(
                      child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(
                            child: Text('BÖLMƏ ${widget.unitNumber}',
                                style: styles.labelMedium?.copyWith(
                                    color: ink,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1))),
                        Text('${subject.completedTopics}/${subject.topicCount}',
                            style: styles.labelLarge
                                ?.copyWith(fontWeight: FontWeight.w900)),
                      ]),
                      const SizedBox(height: 2),
                      name,
                      const SizedBox(height: 8),
                      progress,
                    ],
                  )),
                  const SizedBox(width: 8),
                  Icon(
                      widget.selected
                          ? Icons.check_circle_rounded
                          : Icons.chevron_right_rounded,
                      color: widget.selected ? ink : palette.muted,
                      size: 24),
                ]),
        ),
      ),
    );
  }
}
