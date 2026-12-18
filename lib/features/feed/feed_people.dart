import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';

enum FeedPerson {
  ali('Əli', '🦁', AppColors.primary, [40, 80, 55, 120, 65, 80, 105]),
  aysel('Aysel', '🐼', AppColors.premium, [120, 90, 140, 80, 165, 90, 125]),
  murad('Murad', '🐯', AppColors.info, [220, 180, 150, 230, 170, 260, 210]),
  nigar(
      'Nigar', '🐨', AppColors.secondary, [120, 200, 180, 240, 320, 280, 500]),
  omar('Ömər', '🐸', AppColors.success, [70, 95, 65, 105, 90, 130, 110]);

  const FeedPerson(this.name, this.face, this.color, this.week);
  final String name;
  final String face;
  final Color color;
  final List<int> week;
}

class FeedAvatar extends StatelessWidget {
  const FeedAvatar(this.person, {super.key, this.radius = 22});
  final FeedPerson person;
  final double radius;

  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: radius,
        backgroundColor: person.color.withValues(alpha: .28),
        child: Text(person.face,
            textScaler: TextScaler.noScaling,
            style: TextStyle(fontSize: radius * 1.25, height: 1.15)),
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
      appBar: AppBar(title: const Text('Profil')),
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
    return Scaffold(
      backgroundColor: context.palette.canvas,
      appBar: AppBar(title: const Text('Bildirişlər')),
      body: ListView(children: [
        ListTile(
            leading: const FeedAvatar(FeedPerson.aysel),
            title: const Text('Aysel nəticəni bəyəndi'),
            subtitle: const Text('12 dəq əvvəl'),
            onTap: () => openProfile(
                context, FeedPerson.aysel, following[FeedPerson.aysel]!)),
        Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(children: [
              Image.asset('assets/images/izi_wink.png', height: 86),
              const SizedBox(height: 8),
              const Text('Bütün bildirişləri gördün!'),
            ])),
        const Divider(),
        Padding(
            padding: const EdgeInsets.all(16),
            child: Text('Tanıya biləcəyin insanlar',
                style: Theme.of(context).textTheme.titleMedium)),
        for (final person in [
          FeedPerson.murad,
          FeedPerson.nigar,
          FeedPerson.omar
        ])
          ListTile(
            leading: FeedAvatar(person),
            title: Text(person.name),
            onTap: () => openProfile(context, person, following[person]!),
            trailing: ValueListenableBuilder(
                valueListenable: following[person]!,
                builder: (_, active, child) => OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: context.palette.ink),
                      onPressed: () => following[person]!.value = !active,
                      child: Text(active ? 'İzləyirsən' : 'İzlə'),
                    )),
          ),
      ]),
    );
  }
}
