import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_style.dart';
import 'package:hazirol_mobile/data/mock/mock_leaderboard_repository.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';

enum FeedPerson {
  ali('Əli', AppColors.primary, [40, 80, 55, 120, 65, 80, 105]),
  aysel('Aysel', AppColors.premium, [120, 90, 140, 80, 165, 90, 125]),
  murad('Murad', AppColors.info, [220, 180, 150, 230, 170, 260, 210]),
  nigar('Nigar', AppColors.secondary, [120, 200, 180, 240, 320, 280, 500]),
  omar('Ömər', AppColors.success, [70, 95, 65, 105, 90, 130, 110]);

  const FeedPerson(this.name, this.color, this._pattern);
  String get id => switch (this) {
        ali => 'l9',
        aysel => 'l1',
        murad => 'l4',
        nigar => 'l3',
        omar => 'l10'
      };
  final String name;
  AvatarStyle get avatar => const AvatarStyle()
      .withLook(this == aysel || this == nigar ? 1 : 0)
      .withChoice(Feature.hair, const [1, 9, 5, 7, 2][index])
      .withChoice(Feature.shirt, const [0, 4, 5, 2, 7][index])
      .withChoice(Feature.skin, const [8, 12, 6, 10, 9][index])
      .withChoice(Feature.backdrop, index);
  final Color color;
  final List<int> _pattern;
  int get weeklyTotal => MockLeaderboardRepository.sampleCompetitors
      .firstWhere((entry) => entry.id == id)
      .xp;
  int get streakDays =>
      MockLeaderboardRepository.sampleCompetitors
          .firstWhere((entry) => entry.id == id)
          .streakDays ??
      0;
  List<int> get week {
    final sum = _pattern.reduce((a, b) => a + b);
    final result = [
      for (final n in _pattern.take(6)) (n * weeklyTotal / sum).round()
    ];
    return [...result, weeklyTotal - result.reduce((a, b) => a + b)];
  }
}

class FeedAvatar extends StatelessWidget {
  const FeedAvatar(this.person, {super.key, this.radius = 22});
  final FeedPerson person;
  final double radius;

  @override
  Widget build(BuildContext context) => MemberAvatar(
        userId: person.id,
        initials: person.name[0],
        fallbackColor: person.color,
        size: radius * 2,
        avatar: person.avatar,
      );
}

void openProfile(
    BuildContext context, FeedPerson person, ValueNotifier<bool> following) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (context) {
    final theme = Theme.of(context).textTheme;
    final p = context.palette;
    final week = person.week;
    final maxXp = week.reduce((a, b) => a > b ? a : b);
    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        leading: const IziCloseButton(tooltip: 'Profili bağla'),
        title: const Text('Profil'),
      ),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
              color: person.color.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(24)),
          child: Column(children: [
            FeedAvatar(person, radius: 52),
            const SizedBox(height: 12),
            Text(person.name, style: theme.headlineSmall),
            const SizedBox(height: 16),
            ValueListenableBuilder(
                valueListenable: following,
                builder: (_, active, child) => TactileButton(
                      label: active ? 'İzləyirsən' : 'İzlə',
                      icon: active ? Icons.check : Icons.person_add_alt_1,
                      variant: active
                          ? TactileButtonVariant.neutral
                          : TactileButtonVariant.primary,
                      onPressed: () => following.value = !active,
                    )),
          ]),
        ),
        const SizedBox(height: 28),
        const Text('Nümunə profil'),
        Text('Son 7 gün', style: theme.titleLarge),
        Text('${week.reduce((a, b) => a + b)} XP', style: theme.headlineMedium),
        const SizedBox(height: 20),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (var i = 0; i < week.length; i++)
            Expanded(
                child: Column(children: [
              FittedBox(child: Text('${week[i]}', style: theme.labelMedium)),
              const SizedBox(height: 6),
              Container(
                  width: 22,
                  height: 130 * week[i] / maxXp,
                  decoration: BoxDecoration(
                    color: i == 6
                        ? AppColors.iziOrange
                        : person.color.withValues(alpha: .65),
                    borderRadius: BorderRadius.circular(8),
                  )),
              const SizedBox(height: 8),
              Text(
                  [
                    'B.e.',
                    'Ç.a.',
                    'Ç.',
                    'C.a.',
                    'C.',
                    'Ş.',
                    'B.'
                  ][(DateTime.now().weekday + i) % 7],
                  style: theme.labelSmall),
            ])),
        ]),
      ]),
    );
  }));
}

class FeedActivity extends StatelessWidget {
  const FeedActivity({super.key, required this.following});
  final Map<FeedPerson, ValueNotifier<bool>> following;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context).textTheme;
    final isDark = p.brightness == Brightness.dark;
    final badgeBg = isDark ? const Color(0xFF482A16) : const Color(0xFFFFE8CE);
    final badgeInk = isDark ? const Color(0xFFFFB966) : const Color(0xFF843700);

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        centerTitle: true,
        title: const Text('Bildirişlər'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Divider(height: 2, thickness: 2, color: p.border),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Nümunə bildirişlər',
                style: theme.labelMedium?.copyWith(
                  color: badgeInk,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.iziOrange, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xFFD36A0A),
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => openProfile(
                    context, FeedPerson.aysel, following[FeedPerson.aysel]!),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const FeedAvatar(FeedPerson.aysel),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Aysel nəticəni bəyəndi',
                              style: theme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '12 dəq əvvəl',
                              style: theme.bodySmall?.copyWith(color: p.muted),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.iziOrange,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(Icons.chevron_right_rounded, color: p.muted),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: p.borderStrong, width: 1.8),
              boxShadow: [
                BoxShadow(color: p.border, offset: const Offset(0, 3)),
              ],
            ),
            child: Column(
              children: [
                Image.asset(
                  'assets/images/izi_wink.png',
                  height: 82,
                  excludeFromSemantics: true,
                ),
                const SizedBox(height: 10),
                Text(
                  'Bütün bildirişləri gördün!',
                  textAlign: TextAlign.center,
                  style: theme.titleMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Tanıya biləcəyin insanlar',
            style: theme.titleMedium,
          ),
          const SizedBox(height: 10),
          for (final person in [
            FeedPerson.murad,
            FeedPerson.nigar,
            FeedPerson.omar
          ]) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.border, width: 2),
                boxShadow: [
                  BoxShadow(color: p.border, offset: const Offset(0, 3)),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => openProfile(context, person, following[person]!),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final stacked = constraints.maxWidth <
                            MediaQuery.textScalerOf(context).scale(275);
                        final button = ValueListenableBuilder(
                          valueListenable: following[person]!,
                          builder: (_, active, child) => TactileButton(
                            label: active ? 'İzləyirsən' : 'İzlə',
                            variant: active
                                ? TactileButtonVariant.neutral
                                : TactileButtonVariant.primary,
                            isExpanded: stacked,
                            height: 48,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            onPressed: () =>
                                following[person]!.value = !active,
                          ),
                        );
                        if (stacked) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  FeedAvatar(person),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      person.name,
                                      style: theme.titleMedium,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              button,
                            ],
                          );
                        }
                        return Row(
                          children: [
                            FeedAvatar(person),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                person.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.titleMedium,
                              ),
                            ),
                            const SizedBox(width: 8),
                            button,
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
