import 'package:hazirol_mobile/features/subjects/subject_card.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/subject_visuals.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/track_picker_sheet.dart';
import 'package:hazirol_mobile/data/models/exam_track.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

class CourseMenuButton extends StatelessWidget {
  const CourseMenuButton(
      {super.key,
      required this.track,
      required this.subjects,
      required this.onDetails,
      required this.onSubject});
  final ExamTrack? track;
  final List<Subject> subjects;
  final VoidCallback onDetails;
  final ValueChanged<Subject> onSubject;

  Future<void> _open(BuildContext context) async {
    AppHaptics.select();
    final deps = AppScope.of(context);
    final user = deps.authRepository.currentUser;
    if (user == null) return;
    final navigatorBox =
        Navigator.of(context).context.findRenderObject() as RenderBox?;
    final box = context.findRenderObject()! as RenderBox;
    final top = box
        .localToGlobal(Offset(0, box.size.height), ancestor: navigatorBox)
        .dy;
    final history =
        deps.profileStore.read<List>(courseHistoryKey(user.id)) ?? const [];
    final catalog = deps.catalogRepository;
    var future = catalog.getTracks();
    final action = await showGeneralDialog<VoidCallback>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.transparent,
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 210),
      transitionBuilder: (_, animation, __, child) => child,
      pageBuilder: (dialog, animation, _) {
        final ease = animation.drive(CurveTween(curve: Curves.easeOutCubic));
        void close([VoidCallback? action]) => Navigator.pop(dialog, action);
        final content = StatefulBuilder(
            builder: (panelContext, setPanelState) => FutureBuilder<
                    List<ExamTrack>>(
                future: future,
                initialData: catalog.cachedTracks,
                builder: (innerContext, snapshot) {
                  final tracks = snapshot.data ?? catalog.cachedTracks;
                  if (tracks.isEmpty) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: IziListSkeleton(rows: 3, compact: true),
                      );
                    }
                    return Center(
                        child: TextButton(
                            onPressed: () => setPanelState(() {
                                  future = catalog.getTracks();
                                }),
                            child: const Text(
                                'Kurslar yüklənmədi. Yenidən cəhd et')));
                  }
                  return _CoursePanel(
                    tracks: tracks,
                    activeId: user.activeTrackId,
                    history: history,
                    subjects: subjects,
                    onChoose: (course) => close(course.id == user.activeTrackId
                        ? null
                        : () => switchCourse(context, course)),
                    onBrowse: () => close(() => showTrackPickerSheet(context,
                        activeTrackId: user.activeTrackId)),
                    onDetails: () => close(onDetails),
                    onSubject: (s) => close(() => onSubject(s)),
                  );
                }));
        return Padding(
          padding: EdgeInsets.only(top: top),
          child: Stack(children: [
            Positioned.fill(
                child: FadeTransition(
                    opacity: ease,
                    child: GestureDetector(
                        onTap: close,
                        child: const ColoredBox(color: Colors.black54)))),
            SizeTransition(
                sizeFactor: ease,
                axisAlignment: -1,
                child: Material(
                  key: const Key('course_panel'),
                  color: dialog.palette.canvas,
                  shape: Border(
                      top: BorderSide(
                          color: dialog.palette.borderStrong, width: 2)),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(dialog).height * .72),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                      child: content,
                    ),
                  ),
                )),
          ]),
        );
      },
    );
    if (context.mounted && deps.authRepository.currentUser?.id == user.id) {
      action?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final iconKey = track?.iconKey ?? 'graduation';
    final total = subjects.fold(0, (sum, s) => sum + s.topicCount);
    final done =
        subjects.fold(0, (sum, s) => sum + s.completedTopics).clamp(0, total);
    final readiness = total == 0 ? 0 : (done * 100 / total).round();
    return Semantics(
        button: true,
        label: 'Kurs seçimi, ${track?.name ?? "Kurs"}, hazırlıq $readiness%',
        child: InkWell(
          key: const Key('course_menu_button'),
          onTap: () => _open(context),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                AppSvgIcon(subjectSvgFor(iconKey), size: 29),
                const SizedBox(width: 4),
                Text(
                  '$readiness%',
                  semanticsLabel: '',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: AppFontSize.sm,
                    fontWeight: FontWeight.w800,
                    color: palette.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ));
  }
}

class _CoursePanel extends StatelessWidget {
  const _CoursePanel(
      {required this.tracks,
      required this.activeId,
      required this.history,
      required this.subjects,
      required this.onChoose,
      required this.onBrowse,
      required this.onDetails,
      required this.onSubject});
  final List<ExamTrack> tracks;
  final String activeId;
  final List history;
  final List<Subject> subjects;
  final ValueChanged<ExamTrack> onChoose;
  final VoidCallback onBrowse;
  final VoidCallback onDetails;
  final ValueChanged<Subject> onSubject;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final styles = Theme.of(context).textTheme;
    final recent =
        tracks.where((t) => t.id != activeId && history.contains(t.id));
    final fresh =
        tracks.where((t) => t.id != activeId && !history.contains(t.id));
    final total = subjects.fold(0, (sum, s) => sum + s.topicCount);
    final done =
        subjects.fold(0, (sum, s) => sum + s.completedTopics).clamp(0, total);
    Widget course(ExamTrack t) => _Choice(
        name: t.name,
        icon: t.iconKey,
        accent: t.accentKey,
        selected: t.id == activeId,
        onTap: () => onChoose(t));
    return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(spacing: 6, runSpacing: 12, children: [
            ...tracks.where((t) => t.id == activeId).map(course),
            ...recent.map(course),
            if (tracks.length > 1) _Choice(name: 'Kurs', onTap: onBrowse),
          ]),
          if (total > 0) ...[
            const SizedBox(height: 14),
            OutlinedButton(
                style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(14),
                    side: BorderSide(width: 2, color: palette.borderStrong),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16))),
                onPressed: onDetails,
                child: Column(children: [
                  Row(children: [
                    Text('$done', style: styles.titleMedium),
                    const SizedBox(width: 12),
                    Expanded(
                        child: ChunkyProgressBar(
                            value: done / total, color: palette.success)),
                    const SizedBox(width: 12),
                    Text('$total', style: styles.titleMedium),
                  ]),
                  const SizedBox(height: 10),
                  Text('Mövzular üzrə irəliləyiş  ›',
                      textAlign: TextAlign.center,
                      style: styles.labelLarge?.copyWith(
                          color: palette.brightness == Brightness.dark
                              ? AppColors.info
                              : AppColors.secondaryDark)),
                ])),
          ],
          if (fresh.isNotEmpty) ...[
            Divider(height: 30, color: palette.border, thickness: 2),
            Text('Yeni kurslar', style: styles.titleLarge),
            const SizedBox(height: 12),
            Wrap(
                spacing: 6,
                runSpacing: 12,
                children: fresh.map(course).toList()),
          ],
          if (subjects.isNotEmpty) ...[
            Divider(height: 30, color: palette.border, thickness: 2),
            Text('Fənlər', style: styles.titleLarge),
            const SizedBox(height: 12),
            LayoutBuilder(builder: (context, constraints) {
              const gap = 10.0;
              final minWidth = MediaQuery.textScalerOf(context).scale(96);
              final columns = ((constraints.maxWidth + gap) / (minWidth + gap))
                  .floor()
                  .clamp(1, subjects.length);
              final width =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(spacing: gap, runSpacing: 12, children: [
                for (final s in subjects)
                  SizedBox(
                    width: width,
                    child: SubjectCard(subject: s, onTap: () => onSubject(s)),
                  ),
              ]);
            }),
          ],
        ]);
  }
}

class _Choice extends StatelessWidget {
  const _Choice(
      {required this.name,
      required this.onTap,
      this.icon,
      this.accent,
      this.selected = false});
  final String name;
  final String? icon;
  final String? accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
        button: true,
        selected: selected,
        child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: SizedBox(
                width: 100,
                child: Column(children: [
                  Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: selected
                                  ? AppColors.info
                                  : Colors.transparent,
                              width: 3)),
                      child: _Badge(icon: icon, accent: accent)),
                  const SizedBox(height: 4),
                  Text(name,
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .labelLarge
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ]))));
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.accent});
  final String? icon;
  final String? accent;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    if (icon == null) {
      return Container(
        width: 66,
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: palette.canvas,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: palette.borderStrong, width: 2),
        ),
        child: Icon(Icons.add_rounded, color: palette.muted, size: 30),
      );
    }
    return SizedBox(
      width: 66,
      height: 50,
      child: Center(
        child: AppSvgIcon(subjectSvgFor(icon!), size: 48),
      ),
    );
  }
}
