import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'profile_invite.dart';

class ProfileFriends extends StatefulWidget {
  const ProfileFriends({super.key, required this.user});
  final UserProfile user;
  @override
  State<ProfileFriends> createState() => _ProfileFriendsState();
}

class _ProfileFriendsState extends State<ProfileFriends> {
  late final _People people;
  bool initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!initialized) {
      initialized = true;
      people = _People(AppScope.of(context), widget.user)..load();
    }
  }

  @override
  void dispose() {
    people.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    void open() => Navigator.push(
        context, MaterialPageRoute<void>(builder: (_) => _FindFriends(people)));
    return ListenableBuilder(
        listenable: people,
        builder: (context, _) {
          final entries = people.entries
              .where((e) =>
                  e.name != widget.user.fullName &&
                  !people.following.contains(e.id) &&
                  !people.hidden.contains(e.id))
              .take(8)
              .toList();
          return Column(children: [
            Row(children: [
              Expanded(
                  child: TactileButton(
                      label: 'Dost tap',
                      icon: Icons.person_add_alt_1_rounded,
                      variant: TactileButtonVariant.neutral,
                      onPressed: open)),
              const SizedBox(width: 12),
              IconButton(
                  tooltip: 'Dəvət QR kodu',
                  onPressed: () => showInvite(context, widget.user),
                  icon: const Icon(Icons.qr_code_rounded, size: 28),
                  style: IconButton.styleFrom(
                      minimumSize: const Size.square(54),
                      foregroundColor: p.ink,
                      backgroundColor: p.surface,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: p.border, width: 2)))),
            ]),
            if (entries.isNotEmpty) ...[
              const SizedBox(height: 18),
              InkWell(
                  onTap: open,
                  child: Row(children: [
                    Expanded(
                        child: Text('Reytinqdən tanışlar',
                            style: Theme.of(context).textTheme.titleMedium)),
                    Icon(Icons.chevron_right_rounded, color: p.muted)
                  ])),
              const SizedBox(height: 12),
              SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    for (final e in entries)
                      Container(
                          width: 156,
                          margin: const EdgeInsets.only(right: 12),
                          decoration: BoxDecoration(
                              color: p.surface,
                              borderRadius: BorderRadius.circular(18)),
                          child: Stack(children: [
                            Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(12, 16, 12, 14),
                                child: Column(children: [
                                  _Avatar(e),
                                  const SizedBox(height: 10),
                                  Text(e.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium),
                                  Text('${e.xp} XP',
                                      style: TextStyle(
                                          color: p.muted,
                                          fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 10),
                                  TactileButton(
                                      label: 'İzlə',
                                      height: 38,
                                      onPressed: () => people.toggle(e.id)),
                                ])),
                            Positioned(
                                right: 0,
                                top: 0,
                                child: IconButton(
                                    tooltip: 'Gizlət',
                                    onPressed: () => people.hide(e.id),
                                    icon: Icon(Icons.close_rounded,
                                        color: p.muted, size: 19))),
                          ])),
                  ])),
            ],
          ]);
        });
  }
}

class _People extends ChangeNotifier {
  _People(this.deps, this.user) {
    following.addAll(deps.profileStore.read<List>(key)?.whereType<String>() ??
        const <String>[]);
  }
  final AppDependencies deps;
  final UserProfile user;
  String get key => 'profile.following.${user.id}';
  final following = <String>{};
  final hidden = <String>{};
  List<LeaderboardEntry> entries = [];
  bool loading = true, failed = false, disposed = false;

  Future<void> load() async {
    loading = true;
    failed = false;
    notifyListeners();
    try {
      final board =
          await deps.leaderboardRepository.getBoard(LeaderboardPeriod.weekly);
      entries = board.entries
          .where((e) => !e.isCurrentUser && e.id.isNotEmpty && e.id != user.id)
          .toList();
    } catch (_) {
      failed = true;
    }
    loading = false;
    if (!disposed) notifyListeners();
  }

  void toggle(String id) {
    if (!following.remove(id)) following.add(id);
    deps.profileStore.write(key, following.toList());
    notifyListeners();
  }

  void hide(String id) {
    hidden.add(id);
    notifyListeners();
  }

  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }
}

class _FindFriends extends StatefulWidget {
  const _FindFriends(this.people);
  final _People people;
  @override
  State<_FindFriends> createState() => _FindFriendsState();
}

class _FindFriendsState extends State<_FindFriends> {
  bool saved = false;
  String query = '';
  String normalize(String value) =>
      value.trim().replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final people = widget.people;
    return Scaffold(
        appBar: AppBar(
            leading: const CloseButton(),
            title: const Text('Dost tap'),
            centerTitle: true),
        body: SafeArea(
            child: ListenableBuilder(
                listenable: people,
                builder: (context, _) {
                  final results = people.entries
                      .where((e) =>
                          (!saved || people.following.contains(e.id)) &&
                          normalize(e.name).contains(query))
                      .toList();
                  return ListView(
                      padding: const EdgeInsets.all(20),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      children: [
                        TactileButton(
                            label: 'Dostunu dəvət et',
                            icon: Icons.qr_code_rounded,
                            onPressed: () => showInvite(context, people.user)),
                        const SizedBox(height: 24),
                        Text('Həftəlik reytinq',
                            style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 12),
                        TextField(
                            onChanged: (s) =>
                                setState(() => query = normalize(s)),
                            decoration: InputDecoration(
                                hintText: 'Ada görə axtar',
                                prefixIcon: const Icon(Icons.search_rounded),
                                filled: true,
                                fillColor: p.surface,
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16)))),
                        const SizedBox(height: 10),
                        Wrap(spacing: 8, children: [
                          for (final flag in [false, true])
                            ChoiceChip(
                                label: Text(flag ? 'İzlədiklərim' : 'Hamısı'),
                                selected: flag == saved,
                                onSelected: (_) => setState(() => saved = flag))
                        ]),
                        Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text('İzləmə siyahın bu cihazda saxlanılır.',
                                style: TextStyle(color: p.muted))),
                        if (people.loading)
                          const LinearProgressIndicator()
                        else if (people.failed) ...[
                          const Text('Reytinq yüklənmədi.'),
                          TextButton(
                              onPressed: people.load,
                              child: const Text('Yenidən cəhd et'))
                        ] else if (results.isEmpty)
                          Text(saved && query.isEmpty
                              ? 'Bu həftənin reytinqində izlədiyin heç kim yoxdur.'
                              : 'İstifadəçi tapılmadı.')
                        else
                          for (final e in results)
                            ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: _Avatar(e, size: 44),
                                title: Text(e.name),
                                subtitle: Text('${e.xp} XP'),
                                trailing: IconButton(
                                    tooltip: people.following.contains(e.id)
                                        ? 'İzləməni dayandır'
                                        : 'İzlə',
                                    onPressed: () => people.toggle(e.id),
                                    icon: Icon(
                                        people.following.contains(e.id)
                                            ? Icons.person_remove_alt_1_rounded
                                            : Icons.person_add_alt_1_rounded,
                                        color: people.following.contains(e.id)
                                            ? p.muted
                                            : p.primary))),
                      ]);
                })));
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar(this.entry, {this.size = 62});
  final LeaderboardEntry entry;
  final double size;
  @override
  Widget build(BuildContext context) {
    final colors = [
      AppColors.info,
      AppColors.iziOrange,
      AppColors.secondary,
      AppColors.premium
    ];
    final color = colors[entry.id.hashCode % colors.length];
    return CircleAvatar(
        radius: size / 2,
        backgroundColor: Color.alphaBlend(
            color.withValues(alpha: .25), context.palette.canvas),
        child: Text(entry.initials,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(color: context.palette.ink)));
  }
}
