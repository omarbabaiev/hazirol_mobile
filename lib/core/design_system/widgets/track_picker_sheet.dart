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
    final palette = context.palette;
    final deps = AppScope.of(context);
    final auth = deps.authRepository;
    final catalog = deps.catalogRepository;

    var tracksFuture = catalog.getTracks();
    final chosen = await showModalBottomSheet<ExamTrack>(
      context: context,
      useSafeArea: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return FutureBuilder<List<ExamTrack>>(
              initialData:
                  catalog.cachedTracks.isNotEmpty ? catalog.cachedTracks : null,
              future: tracksFuture,
              builder: (context, snapshot) {
                final tracks = snapshot.data ?? const <ExamTrack>[];
                return Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.md,
                    AppSpacing.xl,
                    AppSpacing.xl,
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
                        'İmtahan istiqamətini seç',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (tracks.isEmpty &&
                          snapshot.connectionState == ConnectionState.waiting)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                          child: Center(child: CircularProgressIndicator()),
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
                            onTap: () => Navigator.of(context).pop(track),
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

    if (chosen != null) {
      try {
        await auth.updateActiveTrack(chosen.id);
      } on ApiException catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(e.message)));
      } catch (_) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('İstiqamət dəyişdirilmədi. Yenidən cəhd et.'),
            ),
          );
      }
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

    return InkWell(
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
    );
  }
}
