import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/subject_visuals.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:hazirol_mobile/core/design_system/widgets/track_picker_sheet.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'settings_widgets.dart';

class CourseSettings extends StatelessWidget {
  const CourseSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AppScope.of(context).authRepository;
    return ListenableBuilder(
        listenable: auth.changes,
        builder: (_, __) {
          final user = auth.currentUser;
          if (user == null) return const SizedBox.shrink();
          return _CourseList(
              key: ValueKey((user.id, user.activeTrackId)), user: user);
        });
  }
}

class _CourseList extends StatefulWidget {
  const _CourseList({super.key, required this.user});
  final UserProfile user;
  @override
  State<_CourseList> createState() => _CourseListState();
}

class _CourseListState extends State<_CourseList> {
  late Future<List<Subject>> _subjects =
      AppScope.of(context).catalogRepository.getSubjects();
  bool _busy = false;

  Future<void> _change(Subject subject, bool hide) async {
    if (_busy) return;
    final prefs = AppScope.of(context).studyPreferences;
    setState(() => _busy = true);
    try {
      if (hide) {
        final approved = await confirmRemoval(context,
            title: 'Fənni siyahıdan çıxaraq?',
            message:
                '“${subject.name}” dərs yolunda görünməyəcək. Nəticələrin saxlanacaq. Fənni istənilən vaxt geri əlavə edə bilərsən.',
            action: 'Siyahıdan çıxar');
        if (approved != true || !mounted) return;
      }
      await prefs.setHidden(widget.user, subject.id, hide);
    } catch (_) {
      if (mounted) {
        showIziNotice(context, 'Siyahı yenilənmədi. Yenidən cəhd et.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final catalog = deps.catalogRepository;
    final user = widget.user;
    final hidden = deps.studyPreferences.hiddenSubjects(user);
    return FutureBuilder<List<Subject>>(
        future: _subjects,
        builder: (context, snapshot) {
          final all = snapshot.data ?? const <Subject>[];
          final visible = all.where((s) => !hidden.contains(s.id)).toList();
          final removed = all.where((s) => hidden.contains(s.id));
          Widget row(Subject item, bool add) {
            final last = !add && visible.length == 1;
            return ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 66),
                child: Row(children: [
                  AppSvgIcon(subjectSvgFor(item.iconKey), size: 44),
                  const SizedBox(width: 16),
                  Expanded(
                      child: Text(item.name, style: settingsLabel(context))),
                  if (!last)
                    IconButton(
                        tooltip: add
                            ? '${item.name} əlavə et'
                            : '${item.name} siyahıdan çıxar',
                        onPressed: _busy ? null : () => _change(item, !add),
                        icon: CircleAvatar(
                            radius: 12,
                            backgroundColor: add
                                ? settingsControl(context)
                                : context.palette.error,
                            child: Icon(
                                add ? Icons.add_rounded : Icons.remove_rounded,
                                size: 20,
                                color: add
                                    ? context.palette.canvas
                                    : Colors.white))),
                ]));
          }

          return SettingsPage(title: 'Kurslar', children: [
            if (catalog.cachedTracks.length > 1)
              SettingsRow(
                  catalog.trackById(user.activeTrackId)?.name ??
                      'İmtahan istiqaməti',
                  onTap: () => showTrackPickerSheet(context,
                      activeTrackId: user.activeTrackId)),
            const SizedBox(height: 12),
            if (snapshot.connectionState == ConnectionState.waiting)
              const IziListSkeleton(rows: 4)
            else if (snapshot.hasError || all.isEmpty)
              TextButton(
                  onPressed: () =>
                      setState(() => _subjects = catalog.getSubjects()),
                  child: const Text('Fənlər yüklənmədi. Yenidən cəhd et'))
            else ...[
              for (final subject in visible) row(subject, false),
              if (visible.length == 1)
                Text('Dərs yolunda ən azı bir fənn qalmalıdır.',
                    style: TextStyle(color: context.palette.muted)),
              if (removed.isNotEmpty) ...[
                const SettingsHeading('GERİ ƏLAVƏ ET'),
                for (final subject in removed) row(subject, true),
              ],
            ],
          ]);
        });
  }
}
