import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/subject_visuals.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/exam_track.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

bool _isTrackPickerOpen = false;

/// Opens a bottom sheet letting the learner switch their active exam track.
Future<void> showTrackPickerSheet(
  BuildContext context, {
  required String activeTrackId,
}) async {
  if (_isTrackPickerOpen) return;
  _isTrackPickerOpen = true;
  try {
    final deps = AppScope.of(context);

    final catalog = deps.catalogRepository;

    var tracksFuture = catalog.getTracks();
    final chosen = await showModalBottomSheet<ExamTrack>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) {
        final palette = context.palette;
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return FutureBuilder<List<ExamTrack>>(
              initialData:
                  catalog.cachedTracks.isNotEmpty ? catalog.cachedTracks : null,
              future: tracksFuture,
              builder: (context, snapshot) {
                final tracks = snapshot.data ?? const <ExamTrack>[];
                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.md,
                    AppSpacing.xl,
                    AppSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 44,
                          height: 5,
                          decoration: BoxDecoration(
                            color: palette.borderStrong,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        tracks.length == 1
                            ? 'Aktiv istiqamət'
                            : 'İmtahan istiqamətini seç',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (tracks.isEmpty &&
                          snapshot.connectionState == ConnectionState.waiting)
                        const Padding(
                          padding:
                              EdgeInsets.symmetric(vertical: AppSpacing.md),
                          child: IziListSkeleton(rows: 3, compact: true),
                        )
                      else if (tracks.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.md,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'İstiqamətlər yüklənmədi. İnterneti yoxla.',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(color: palette.muted),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              TextButton.icon(
                                onPressed: () => setSheetState(() {
                                  tracksFuture = catalog.getTracks();
                                }),
                                icon: const PhosphorIcon(
                                  PhosphorIconsBold.arrowsClockwise,
                                  size: 18,
                                ),
                                label: const Text('Yenidən cəhd et'),
                              ),
                            ],
                          ),
                        )
                      else
                        for (final track in tracks) ...[
                          _TrackChoiceTile(
                            track: track,
                            selected: track.id == activeTrackId,
                            onTap: () => Navigator.of(context)
                                .pop(tracks.length == 1 ? null : track),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );

    if (context.mounted && chosen != null && chosen.id != activeTrackId) {
      await switchCourse(context, chosen);
    }
  } finally {
    _isTrackPickerOpen = false;
  }
}

class _TrackChoiceTile extends StatelessWidget {
  const _TrackChoiceTile({
    required this.track,
    required this.selected,
    required this.onTap,
  });

  final ExamTrack track;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final accent = palette.accentFor(track.accentKey);

    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: selected ? accent.tint(palette.brightness) : palette.canvas,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selected ? accent.primary : palette.borderStrong,
            width: selected ? 2 : 1.5,
          ),
        ),
        child: Row(
          children: [
            AppSvgIcon(subjectSvgFor(track.iconKey), size: 24),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                track.name,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            if (selected)
              const AppSvgIcon(AppIconAssets.statusCorrect, size: 22),
          ],
        ),
      ),
      ),
    );
  }
}

String courseHistoryKey(String userId) => 'course_history_$userId';

Future<void> switchCourse(BuildContext context, ExamTrack track) async {
  final deps = AppScope.of(context);
  final user = deps.authRepository.currentUser;
  if (user == null || user.activeTrackId == track.id) return;
  try {
    await deps.authRepository.updateActiveTrack(track.id);
  } on ApiException catch (e) {
    if (context.mounted) showIziNotice(context, e.message);
    return;
  } catch (_) {
    if (context.mounted) {
      showIziNotice(context, 'Kurs dəyişdirilmədi. Yenidən cəhd et.');
    }
    return;
  }

  final key = courseHistoryKey(user.id);
  try {
    final ids = {
      track.id,
      user.activeTrackId,
      ...?deps.profileStore.read<List>(key)
    };
    await deps.profileStore.write(key, ids.toList());
  } catch (_) {
    // The server already saved the selection. Recent courses are optional.
  }
}
