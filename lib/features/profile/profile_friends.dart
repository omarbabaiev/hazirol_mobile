import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'profile_invite.dart';
import 'settings/course_settings.dart';
import 'settings/settings_widgets.dart';
import 'profile_typography.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';

class ProfileFriends extends StatefulWidget {
  const ProfileFriends(
      {super.key, required this.user, required this.trackIcon});
  final String trackIcon;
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
    void open({bool following = false}) => Navigator.push(
        context,
        MaterialPageRoute<void>(
            builder: (_) => _FindFriends(people, following: following)));
    Widget stat(Widget value, String label, {VoidCallback? onTap}) => Expanded(
        child: InkWell(
            onTap: onTap,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                  height: 26,
                  child: Align(
                      alignment: Alignment.centerLeft,
                      child: DefaultTextStyle.merge(
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 18,
                              color: p.ink),
                          child: value))),
              const SizedBox(height: 3),
              FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: p.muted))),
            ])));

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
          final count = people.followingCount ??
              AppScope.of(context)
                  .profileStore
                  .read<List>('profile.following.${widget.user.id}')
                  ?.toSet()
                  .length ??
              0;
          return Column(children: [
            Row(children: [
              stat(
                  AppSvgIcon(widget.trackIcon),
                  AppScope.of(context)
                          .catalogRepository
                          .trackById(widget.user.activeTrackId)
                          ?.name ??
                      'İstiqamət',
                  onTap: () => openSettings(context, const CourseSettings())),
              stat(Text('$count'), 'İzlədiklərim',
                  onTap: () => open(following: true)),
              stat(Text(widget.user.followerCount?.toString() ?? '—'),
                  'İzləyicilər'),
            ]),
            const SizedBox(height: 16),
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
              const SizedBox(height: 30),
              InkWell(
                  onTap: open,
                  child: Row(children: [
                    Expanded(
                        child: Text('TANIYA BİLƏCƏYİN ŞƏXSLƏR',
                            style: profileHeading(context))),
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
                                  _Avatar(e, size: 76),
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
                                          fontWeight: FontWeight.w500)),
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

Future<void> showFriendSearch(BuildContext context) async {
  final deps = AppScope.of(context);
  final user = deps.authRepository.currentUser;
  if (user == null) return;
  final people = _People(deps, user)..load();
  final route = MaterialPageRoute<void>(builder: (_) => _FindFriends(people));
  await Navigator.push(context, route);
  await route.completed;
  people.dispose();
}

class _People extends ChangeNotifier {
  _People(this.deps, this.user);
  final AppDependencies deps;
  final UserProfile user;
  final _signals = <String, ValueNotifier<bool>>{};
  final _remoteFollowing = <String>{};
  int? _remoteFollowingCount;
  List<LeaderboardEntry> _searchResults = const [];
  bool _isSearching = false;
  int _searchSeq = 0;
  Set<String> get following {
    if (deps.socialRepository != null) return _remoteFollowing;
    return {
      for (final e in _signals.entries)
        if (e.value.value) e.key
    };
  }
  int? get followingCount => _remoteFollowingCount;
  final hidden = <String>{};
  List<LeaderboardEntry> entries = [];
  bool loading = true, failed = false, disposed = false;

  LeaderboardEntry _fromPerson(SocialPerson p) => LeaderboardEntry(
        id: p.userId,
        name: p.displayName,
        xp: p.totalXp,
        rankLabel: p.rankLabel,
        rankTier: p.rankTier,
        avatar: p.avatar,
        photoFileId: p.photoFileId,
      );

  Future<void> load() async {
    loading = true;
    failed = false;
    notifyListeners();
    try {
      final social = deps.socialRepository;
      if (social != null) {
        final results = await Future.wait<dynamic>([
          social.getSuggestions(),
          social.getFollowing(user.id, size: 100).catchError(
                (Object _) => const <SocialPerson>[],
              ),
        ]);
        if (disposed) return;
        final suggestions = results[0] as List<SocialPerson>;
        final followingList = results[1] as List<SocialPerson>;
        _remoteFollowing
          ..clear()
          ..addAll(followingList.map((p) => p.userId));
        _remoteFollowingCount = followingList.length;
        for (final s in suggestions) {
          if (s.isFollowing) _remoteFollowing.add(s.userId);
        }
        entries = [
          for (final p in suggestions)
            if (p.userId.isNotEmpty && p.userId != user.id) _fromPerson(p),
        ];
      } else {
        final board =
            await deps.leaderboardRepository.getBoard(LeaderboardPeriod.weekly);
        if (disposed) return;
        entries = board.entries
            .where((e) => !e.isCurrentUser && e.id.isNotEmpty && e.id != user.id)
            .toList();
        for (final e in entries) {
          _signals.putIfAbsent(
              e.id,
              () => deps.followStatus(user.id, e.id)
                ..addListener(notifyListeners));
        }
      }
    } catch (_) {
      failed = true;
    }
    loading = false;
    if (!disposed) notifyListeners();
  }

  Future<void> search(String raw) async {
    final social = deps.socialRepository;
    if (social == null) return;
    final trimmed = raw.trim();
    final seq = ++_searchSeq;
    if (trimmed.length < 2) {
      _searchResults = const [];
      _isSearching = false;
      notifyListeners();
      return;
    }
    _isSearching = true;
    notifyListeners();
    try {
      final list = await social.searchUsers(trimmed);
      if (disposed || seq != _searchSeq) return;
      for (final p in list) {
        if (p.isFollowing) _remoteFollowing.add(p.userId);
      }
      _searchResults = [
        for (final p in list)
          if (p.userId.isNotEmpty && p.userId != user.id) _fromPerson(p),
      ];
    } catch (_) {}
    if (disposed || seq != _searchSeq) return;
    _isSearching = false;
    notifyListeners();
  }

  Future<void> toggle(String id) async {
    final social = deps.socialRepository;
    if (social != null) {
      final currently = _remoteFollowing.contains(id);
      if (currently) {
        _remoteFollowing.remove(id);
      } else {
        _remoteFollowing.add(id);
      }
      notifyListeners();
      try {
        final res =
            currently ? await social.unfollow(id) : await social.follow(id);
        if (disposed) return;
        if (res.isFollowing) {
          _remoteFollowing.add(id);
        } else {
          _remoteFollowing.remove(id);
        }
        _remoteFollowingCount = res.followingCount;
      } catch (_) {
        if (disposed) return;
        if (currently) {
          _remoteFollowing.add(id);
        } else {
          _remoteFollowing.remove(id);
        }
      }
      notifyListeners();
      return;
    }
    final signal = _signals[id]!;
    signal.value = !signal.value;
  }

  void hide(String id) {
    hidden.add(id);
    notifyListeners();
  }

  @override
  void dispose() {
    disposed = true;
    for (final signal in _signals.values) {
      signal.removeListener(notifyListeners);
    }
    super.dispose();
  }
}

class _FindFriends extends StatefulWidget {
  const _FindFriends(this.people, {this.following = false});
  final bool following;
  final _People people;
  @override
  State<_FindFriends> createState() => _FindFriendsState();
}

class _FindFriendsState extends State<_FindFriends> {
  late bool saved = widget.following;
  String query = '';
  String normalize(String value) =>
      value.trim().replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final people = widget.people;
    return Scaffold(
        appBar: AppBar(
            leading:
                const IziCloseButton(key: Key('find_friends_close_button')),
            title: const Text('Dost tap'),
            centerTitle: true),
        body: SafeArea(
            child: ListenableBuilder(
                listenable: people,
                builder: (context, _) {
                  final isRemote = people.deps.socialRepository != null;
                  final source = isRemote && query.length >= 2 && !saved
                      ? people._searchResults
                      : people.entries;
                  final results = source
                      .where((e) =>
                          (!saved || people.following.contains(e.id)) &&
                          (isRemote && query.length >= 2 && !saved
                              ? true
                              : normalize(e.name).contains(query)))
                      .toList();
                  return ListView(
                      padding: const EdgeInsets.all(20),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      children: [
                        TactileButton(
                            label: 'Tətbiqi paylaş',
                            icon: Icons.qr_code_rounded,
                            onPressed: () => showInvite(context, people.user)),
                        const SizedBox(height: 24),
                        Text(
                            isRemote ? 'İstifadəçilər' : 'Nümunə reytinq',
                            style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 12),
                        TextField(
                            onChanged: (s) {
                              setState(() => query = normalize(s));
                              people.search(s);
                            },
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
                        if (!isRemote)
                          Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                  'İzləmə siyahın bu cihazda saxlanılır.',
                                  style: TextStyle(color: p.muted))),
                        if (people.loading || people._isSearching)
                          const IziListSkeleton(rows: 4, compact: true)
                        else if (people.failed) ...[
                          Text(isRemote
                              ? 'İstifadəçilər yüklənmədi.'
                              : 'Reytinq yüklənmədi.'),
                          TextButton(
                              onPressed: people.load,
                              child: const Text('Yenidən cəhd et'))
                        ] else if (results.isEmpty)
                          Text(saved && query.isEmpty
                              ? 'Hələ heç kimi izləmirsən.'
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
                                            : (p.brightness == Brightness.dark
                                                ? p.primary
                                                : const Color(0xFF9C4900))))),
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
    return MemberAvatar(
      userId: entry.id,
      initials: entry.initials,
      fallbackColor: Color.alphaBlend(
          color.withValues(alpha: .25), context.palette.canvas),
      fallbackTextColor: context.palette.ink,
      size: size,
      avatar: entry.avatar,
      photoFileId: entry.photoFileId,
    );
  }
}
