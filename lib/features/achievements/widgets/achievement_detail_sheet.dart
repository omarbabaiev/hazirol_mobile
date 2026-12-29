import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/features/achievements/achievement_definitions.dart';
import 'package:hazirol_mobile/features/achievements/achievement_store.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_share.dart';

import 'collection_detail.dart';
import 'medal_art.dart';

Future<void> showAchievementDetail(
  BuildContext context,
  AchievementProgress item,
) async {
  if (item.isUnlocked) {
    AppHaptics.reward();
  } else {
    AppHaptics.select();
  }
  final practice = await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => _AchievementDetailScreen(item: item)),
  );
  if (practice == true && context.mounted) {
    returnToSubjects(context);
  }
}

class _AchievementDetailScreen extends StatelessWidget {
  const _AchievementDetailScreen({required this.item});

  final AchievementProgress item;

  Future<void> _share(BuildContext context) async {
    await showIziShare(context,
        heading: 'Nailiyyəti paylaş',
        title: item.displayTitle,
        detail: '${item.tierLabel} · ${item.progressText}',
        art: MedalArt.achievement(item, size: 136),
        message:
            'HazırOl-da "${item.displayTitle}" nailiyyətində ${item.tierLabel} pilləsinə çatdım! (${item.progressText}) https://hazirol.az');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final compact = MediaQuery.sizeOf(context).height -
            MediaQuery.paddingOf(context).vertical <
        680;
    return CollectionDetail(
      compact: compact,
      category: 'Nailiyyət',
      title: item.displayTitle,
      earned: item.isUnlocked,
      status: item.tierLabel,
      accent: item.spec.primaryColor,
      description: item.spec.description,
      artBuilder: (size, spin) => spin
          ? SpinningMedal.achievement(item, size: size)
          : MedalArt.achievement(item, size: size),
      progress: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            children: [
              Text(
                  item.isMaxed
                      ? 'Bütün pillələri tamamladın!'
                      : 'Növbəti hədəf',
                  style:
                      text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              Text(item.progressText,
                  style: text.labelLarge
                      ?.copyWith(color: p.muted, fontWeight: FontWeight.w700)),
            ],
          ),
          SizedBox(height: compact ? 6 : 10),
          ChunkyProgressBar(
              value: item.progressToNext,
              height: compact ? 12 : 15,
              color: item.isMaxed ? p.success : p.primary),
          for (final tier in item.spec.tiers)
            _TierStep(item: item, tier: tier, compact: compact),
        ],
      ),
      action: item.isUnlocked
          ? Builder(
              builder: (buttonContext) => TactileButton(
                    label: 'Nəticəni paylaş',
                    icon: Icons.ios_share_rounded,
                    variant: TactileButtonVariant.success,
                    onPressed: () => _share(buttonContext),
                  ))
          : TactileButton(
              label: 'Məşqə başla',
              onPressed: () => Navigator.of(context).pop(true),
            ),
    );
  }
}

class _TierStep extends StatelessWidget {
  const _TierStep(
      {required this.item, required this.tier, required this.compact});

  final bool compact;

  final AchievementProgress item;
  final AchievementTierSpec tier;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final done = tier.level <= item.tier;
    final next = tier.level == item.nextTierSpec?.level;
    return Padding(
        padding: EdgeInsets.only(top: compact ? 6 : 14),
        child: Row(children: [
          Icon(
            done
                ? Icons.check_circle_rounded
                : next
                    ? Icons.stars_rounded
                    : Icons.lock_rounded,
            color: done
                ? p.success
                : next
                    ? p.primary
                    : p.muted,
            semanticLabel: done
                ? 'Tamamlandı'
                : next
                    ? 'Növbəti hədəf'
                    : 'Kilidli',
            size: 25,
          ),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tier.title,
                  style: text.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: compact ? 1.15 : null,
                      color: done || next ? p.ink : p.muted)),
              Text(tier.requirement,
                  style: text.bodyMedium?.copyWith(
                      fontSize: compact ? 13 : null,
                      height: compact ? 1.15 : 1.25,
                      color: next ? p.ink : p.muted)),
            ]),
          ),
        ]));
  }
}
