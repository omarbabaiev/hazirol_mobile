import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/mascot_speech_header.dart';
import 'package:hazirol_mobile/core/design_system/widgets/star_rating_row.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/data/models/topic.dart';

Future<void> showUnitOverview(
  BuildContext context, {
  required Subject subject,
  required int unitNumber,
  required List<Topic> topics,
  VoidCallback? onOpenMap,
}) async {
  final disableAnimations = MediaQuery.disableAnimationsOf(context);
  final openMap = await Navigator.of(context).push<bool>(
    PageRouteBuilder<bool>(
      fullscreenDialog: true,
      transitionDuration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 300),
      reverseTransitionDuration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 220),
      transitionsBuilder: (_, animation, __, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
      pageBuilder: (context, _, __) {
        final palette = context.palette;
        final accent = palette.accentFor(subject.accentKey);
        final text = Theme.of(context).textTheme;
        return Scaffold(
          backgroundColor: palette.canvas,
          body: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    SingleChildScrollView(
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        MediaQuery.paddingOf(context).top + 58,
                        AppSpacing.lg,
                        AppSpacing.xl,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: HazirolMascot(
                              size: 148,
                              mood: MascotMood.reading,
                              accent: accent,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'BÖLMƏ $unitNumber',
                            textAlign: TextAlign.center,
                            style: text.labelLarge?.copyWith(
                              color: palette.muted,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${subject.name} · İcmal',
                            textAlign: TextAlign.center,
                            style: text.headlineSmall,
                          ),
                          if (subject.description.isNotEmpty)
                            Padding(
                              padding:
                                  const EdgeInsets.only(top: AppSpacing.sm),
                              child: Text(
                                subject.description,
                                textAlign: TextAlign.center,
                                style: text.bodyMedium?.copyWith(
                                  color: palette.muted,
                                ),
                              ),
                            ),
                          Divider(
                              height: 40, thickness: 2, color: palette.border),
                          if (topics.isNotEmpty)
                            Text(
                              'ƏSAS MÖVZULAR',
                              style: text.labelLarge?.copyWith(
                                color: accent.inkFor(palette.brightness),
                                letterSpacing: .7,
                              ),
                            ),
                          for (final topic in topics)
                            Padding(
                              padding: const EdgeInsets.only(top: AppSpacing.md),
                              child: _TopicBubble(topic: topic),
                            ),
                        ],
                      ),
                    ),
                    SafeArea(
                      bottom: false,
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                          child: const IziCloseButton(tooltip: 'İcmalı bağla'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: palette.canvas,
                  border: Border(
                    top: BorderSide(color: palette.border, width: 1.5),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.md,
                    ),
                    child: TactileButton(
                      label: onOpenMap == null
                          ? 'Xəritəyə qayıt'
                          : 'Mövzu xəritəsini aç',
                      backgroundColor: accent.primary,
                      shadowColor: accent.shadow,
                      onPressed: () => Navigator.pop(context, true),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
  if (openMap == true && context.mounted) onOpenMap?.call();
}

class _TopicBubble extends StatelessWidget {
  const _TopicBubble({required this.topic});
  final Topic topic;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return IziSpeechBubble(
        child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${topic.ordinal}. ${topic.title}', style: text.titleMedium),
        if (topic.subtitle.trim().isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(topic.subtitle,
              style: text.bodyMedium?.copyWith(color: palette.muted)),
        ],
        const SizedBox(height: 8),
        Wrap(
            spacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StarRatingRow(earned: topic.earnedStars, size: 14, spacing: 3),
              Text(topic.progressLabel,
                  style: text.labelMedium?.copyWith(color: palette.muted)),
            ]),
      ],
    ));
  }
}
