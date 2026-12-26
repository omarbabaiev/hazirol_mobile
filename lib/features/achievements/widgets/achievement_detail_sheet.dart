import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/features/achievements/achievement_definitions.dart';
import 'package:hazirol_mobile/features/achievements/achievement_store.dart';
import 'package:share_plus/share_plus.dart';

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
    final shell = AppShellScope.maybeOf(context);
    if (shell != null) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      shell.selectTab(0);
    }
  }
}

class _AchievementDetailScreen extends StatelessWidget {
  const _AchievementDetailScreen({required this.item});

  final AchievementProgress item;

  Future<void> _share(BuildContext context) async {
    final box = context.findRenderObject() as RenderBox?;
    final origin =
        box != null ? (box.localToGlobal(Offset.zero) & box.size) : null;
    final msg =
        'İzi-də "${item.displayTitle}" nailiyyətində ${item.tierLabel} pilləsinə çatdım! (${item.progressText}) https://hazirol.az';
    try {
      await Share.share(msg, sharePositionOrigin: origin);
    } catch (_) {
      if (context.mounted) {
        showIziNotice(context, 'Paylaşmaq alınmadı. Yenidən cəhd et.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    return CollectionDetail(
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
          const SizedBox(height: 10),
          ChunkyProgressBar(
              value: item.progressToNext,
              height: 15,
              color: item.isMaxed ? p.success : p.primary),
          for (final tier in item.spec.tiers) _TierStep(item: item, tier: tier),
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
  const _TierStep({required this.item, required this.tier});

  final AchievementProgress item;
  final AchievementTierSpec tier;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final done = tier.level <= item.tier;
    final next = tier.level == item.nextTierSpec?.level;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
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
                    color: done || next ? p.ink : p.muted)),
            Text(tier.requirement,
                style: text.bodyMedium
                    ?.copyWith(height: 1.25, color: next ? p.ink : p.muted)),
          ]),
        ),
      ]),
    );
  }
}
