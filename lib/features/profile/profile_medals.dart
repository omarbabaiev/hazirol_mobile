import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';

import '../achievements/achievement_store.dart';
import '../achievements/medals.dart';
import '../achievements/widgets/medal_art.dart';
import 'collection_screen.dart';
import 'medal_detail_screen.dart';
import 'profile_typography.dart';

export '../achievements/widgets/medal_art.dart' show MedalArt;

class ProfileMedals extends StatelessWidget {
  const ProfileMedals({super.key, required this.report, required this.earned});
  final AchievementReport report;
  final Set<Medal> earned;

  @override
  Widget build(BuildContext context) {
    final preview = [
      ...earned.toList().reversed,
      ...Medal.values.where((m) => !earned.contains(m))
    ].take(3);
    return InkWell(
        onTap: () {
          AppHaptics.light();
          Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: _collection));
        },
        borderRadius: BorderRadius.circular(12),
        child: Column(children: [
          Row(children: [
            Expanded(child: Text('Medallar', style: profileHeading(context))),
            Text('${earned.length} / ${Medal.values.length}',
                style: profileHeading(context)),
            Icon(Icons.chevron_right_rounded, color: context.palette.muted),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            for (final m in preview)
              Expanded(
                  child: Semantics(
                      label:
                          '${m.title}, ${earned.contains(m) ? "qazanılıb" : "kilidlidir"}',
                      child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: MedalArt(
                                m,
                                size: 96,
                                locked: !earned.contains(m),
                              )))))
          ])
        ]));
  }

  Widget _collection(BuildContext context) {
    return CollectionScreen(
      title: 'Medallar',
      earned: earned.length,
      total: Medal.values.length,
      itemCount: Medal.values.length,
      itemBuilder: (context, index, size) {
        final medal = Medal.values[index];
        final won = earned.contains(medal);
        return CollectionTile(
          title: medal.title,
          status: won ? 'Qazanılıb' : 'Kilidlidir',
          earned: won,
          art: MedalArt(medal, size: size, locked: !won),
          onTap: () {
            AppHaptics.light();
            Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) =>
                  MedalDetailScreen(medal: medal, earned: won, report: report),
            ));
          },
        );
      },
    );
  }
}
