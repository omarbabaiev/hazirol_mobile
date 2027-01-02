import 'dart:async';

import 'package:flutter/cupertino.dart' show CupertinoPageRoute;
import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/app_logger.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_follow_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_panel_skeletons.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_icon_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_press.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'package:hazirol_mobile/features/feed/api_feed_view.dart'
    show openPublicUserProfile;
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'package:url_launcher/url_launcher.dart';

import 'phone_hash.dart';
import 'profile_invite.dart';
import 'profile_typography.dart';
import 'settings/course_settings.dart';
import 'settings/phone_settings.dart';
import 'settings/settings_widgets.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

part 'friend_discovery.dart';
part 'friend_contacts.dart';

String _handle(SocialPerson person) {
  final name = person.username.trim().replaceFirst(RegExp('^@'), '');
  return name.isEmpty || name.contains('@') ? '' : '@$name';
}

class ProfileFriends extends StatefulWidget {
  const ProfileFriends(
      {super.key,
      required this.user,
      required this.trackIcon,
      this.refreshRevision = 0});
  final int refreshRevision;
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
      people = _People(AppScope.of(context), widget.user, loadCounts: true)
        ..load();
    }
  }

  @override
  void didUpdateWidget(ProfileFriends oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshRevision != oldWidget.refreshRevision) {
      unawaited(people.load());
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
    void open({_ListKind initial = _ListKind.all}) => Navigator.push(
        context,
        MaterialPageRoute<void>(
            builder: (_) => _FindFriends(people, initial: initial)));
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
                              fontSize: AppFontSize.lg,
                              color: p.ink),
                          child: value))),
              const SizedBox(height: 3),
              FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label,
                      style: TextStyle(
                          fontSize: AppFontSize.sm,
                          fontWeight: FontWeight.w600,
                          color: p.muted))),
            ])));

    return ListenableBuilder(
        listenable: people,
        builder: (context, _) {
          final entries = people.suggestions.take(8).toList();
          final count = people.social != null
              ? (people.followingCount ?? widget.user.followingCount)
              : AppScope.of(context)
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
              stat(Text(count?.toString() ?? '—'), 'İzlədiklərim',
                  onTap: () => open(initial: _ListKind.following)),
              stat(
                  Text((people.followerCount ?? widget.user.followerCount)
                          ?.toString() ??
                      '—'),
                  'İzləyicilər',
                  onTap: people.social == null
                      ? null
                      : () => open(initial: _ListKind.followers)),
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
            if ((people.failed || people.countsFailed) &&
                !people.loading &&
                !people.countsLoading) ...[
              TextButton.icon(
                  onPressed: people.load,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Dostlar yenilənmədi. Yenidən cəhd et')),
              if ((people.errorMessage ?? people.countsError) case final msg?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    msg,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: p.muted, fontSize: AppFontSize.sm),
                  ),
                ),
            ],
            if (people.loading && entries.isEmpty)
              const IziFriendSuggestionsSkeleton()
            else if (entries.isNotEmpty) ...[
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
              Align(
                alignment: Alignment.centerLeft,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final e in entries)
                        _SuggestionCard(people, e, key: ValueKey(e.userId)),
                    ],
                  ),
                ),
              ),
            ],
          ]);
        });
  }
}

Future<void> showFriendSearch(
  BuildContext context, {
  bool openFollowing = false,
}) async {
  final deps = AppScope.maybeOf(context);
  if (deps == null) return;
  final user = deps.authRepository.currentUser;
  if (user == null) return;
  final people = _People(deps, user)..load();
  final route = openFollowing
      ? MaterialPageRoute<void>(
          builder: (_) => _FindFriends(people, initial: _ListKind.following))
      : _friendRoute(context, _FriendDiscovery(people), modal: true);
  await Navigator.push(context, route);
  await route.completed;
  people.dispose();
}

class _People extends ChangeNotifier {
  _People(this.deps, this.user, {this.loadCounts = false}) {
    hidden.addAll(
        deps.profileStore.read<List>(_hiddenKey)?.whereType<String>() ??
            const <String>[]);
    social?.bindViewer(deps.profileStore, user.id);
    social?.socialRevision.addListener(_refresh);
  }
  final AppDependencies deps;
  final UserProfile user;
  final bool loadCounts;
  ApiSocialRepository? get social => deps.socialRepository;
  final _signals = <String, ValueNotifier<bool>>{};
  final _overrides = <String, bool>{};
  final hidden = <String>{};
  String get _hiddenKey => 'profile.hiddenSuggestions.${user.id}';
  bool hiding = false;
  bool countsFailed = false;
  bool countsLoading = false;
  String? errorMessage, countsError;
  final busy = <String>{};
  List<SocialPerson> entries = [];
  SocialConfig config = const SocialConfig();
  int? followingCount, followerCount;
  bool loading = true, failed = false, disposed = false;
  int _request = 0, _countRequest = 0;
  bool _publishing = false;
  bool get isPublishing => _publishing;

  Iterable<SocialPerson> get suggestions => entries
      .where((e) => visible(e) && !follows(e) && !hidden.contains(e.userId));

  bool follows(SocialPerson e) =>
      _signals[e.userId]?.value ?? _overrides[e.userId] ?? e.isFollowing;

  bool visible(SocialPerson e) =>
      e.userId.isNotEmpty &&
      e.userId != user.id &&
      social?.blockedIds.contains(e.userId) != true;

  void _refresh() {
    if (disposed || _publishing) return;
    _overrides.clear();
    load();
  }

  Future<void> _counts(ApiSocialRepository api) async {
    final request = ++_countRequest;
    countsLoading = true;
    countsFailed = false;
    countsError = null;
    try {
      // Counts describe the viewer, not the target of a follow operation.
      final profile = await api.getPublicProfile(user.id);
      if (disposed || request != _countRequest || profile.userId != user.id) {
        return;
      }
      countsFailed = false;
      countsError = null;
      followingCount = profile.followingCount;
      followerCount = profile.followerCount;
    } on ApiException catch (e) {
      if (disposed || request != _countRequest) return;
      logIgnoredError('profile.counts', e);
      countsFailed = true;
      countsError = e.message;
    } catch (e) {
      if (disposed || request != _countRequest) return;
      logIgnoredError('profile.counts', e);
      countsFailed = true;
      countsError = null;
    } finally {
      if (!disposed && request == _countRequest) {
        countsLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> load() async {
    final request = ++_request;
    loading = true;
    failed = false;
    errorMessage = null;
    notifyListeners();
    try {
      final api = social;
      if (api != null) {
        if (loadCounts) unawaited(_counts(api));
        unawaited(_syncHidden(api));
        unawaited(_loadConfig(api));
        final list = await api.getSuggestions();
        if (disposed || request != _request) return;
        entries = {
          for (final e in list)
            if (visible(e)) e.userId: e
        }.values.toList();
      } else {
        final board =
            await deps.leaderboardRepository.getBoard(LeaderboardPeriod.weekly);
        if (disposed || request != _request) return;
        entries = [
          for (final e in board.entries)
            if (!e.isCurrentUser && e.id.isNotEmpty && e.id != user.id)
              SocialPerson(
                  userId: e.id,
                  displayName: e.name,
                  totalXp: e.xp,
                  avatar: e.avatar,
                  photoFileId: e.photoFileId),
        ];
        for (final e in entries) {
          _signals.putIfAbsent(
              e.userId,
              () => deps.followStatus(user.id, e.userId)
                ..addListener(notifyListeners));
        }
      }
    } on ApiException catch (e) {
      if (disposed || request != _request) return;
      logIgnoredError('profile.suggestions', e);
      failed = true;
      errorMessage = e.message;
    } catch (e) {
      if (disposed || request != _request) return;
      logIgnoredError('profile.suggestions', e);
      failed = true;
      errorMessage = null;
    }
    loading = false;
    notifyListeners();
  }

  Future<void> toggle(BuildContext context, SocialPerson person) async {
    final id = person.userId;
    if (!visible(person)) return;
    final api = social;
    if (api == null) {
      final signal = _signals[id]!;
      signal.value = !signal.value;
      return;
    }
    if (!busy.add(id)) return;
    final wasFollowing = follows(person);
    notifyListeners();
    try {
      final result =
          wasFollowing ? await api.unfollow(id) : await api.follow(id);
      if (deps.authRepository.currentUser?.id != user.id) return;
      if (!disposed) {
        _overrides[id] = result.isFollowing;
        if (loadCounts) unawaited(_counts(api));
      }
      // The person search route can already be closed by the time this returns.
      _publishing = true;
      api.notifySocialChanged(userId: id, following: result.isFollowing);
    } on ApiException catch (e) {
      logIgnoredError('profile.follow_toggle', e);
      if (context.mounted) {
        showIziNotice(context, e.message);
      }
    } catch (e) {
      logIgnoredError('profile.follow_toggle', e);
      if (context.mounted) {
        showIziNotice(context, 'İzləmə yenilənmədi. Yenidən cəhd et.');
      }
    } finally {
      _publishing = false;
      busy.remove(id);
      if (!disposed) notifyListeners();
    }
  }

  Future<void> _loadConfig(ApiSocialRepository api) async {
    try {
      final fetched = await api.getSocialConfig();
      if (disposed) return;
      config = fetched;
      notifyListeners();
    } catch (e) {
      logIgnoredError('profile.social_config', e);
    }
  }

  Future<void> _syncHidden(ApiSocialRepository api) async {
    try {
      final remote = await api.getHiddenSuggestions();
      if (disposed) return;
      final before = hidden.length;
      hidden.addAll(remote.where((id) => id.isNotEmpty));
      if (hidden.length != before) {
        await deps.profileStore.write(_hiddenKey, hidden.toList());
        if (!disposed) notifyListeners();
      }
    } catch (e) {
      logIgnoredError('profile.hidden_suggestions_sync', e);
    }
  }

  Future<void> hide(BuildContext context, String id) async {
    if (hiding || !hidden.add(id)) return;
    hiding = true;
    notifyListeners();
    try {
      await deps.profileStore.write(_hiddenKey, hidden.toList());
      final api = social;
      if (api != null) {
        try {
          await api.hideSuggestion(id);
        } catch (e) {
          logIgnoredError('profile.hide_suggestion', e);
        }
      }
    } catch (_) {
      hidden.remove(id);
      if (context.mounted) {
        showIziNotice(context, 'Seçim saxlanmadı. Yenidən cəhd et.');
      }
    } finally {
      hiding = false;
      if (!disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    disposed = true;
    social?.socialRevision.removeListener(_refresh);
    for (final signal in _signals.values) {
      signal.removeListener(notifyListeners);
    }
    super.dispose();
  }
}

enum _ListKind {
  all('Hamısı'),
  following('İzlədiklərim'),
  followers('İzləyicilər');

  const _ListKind(this.label);
  final String label;
}

class _FindFriends extends StatefulWidget {
  const _FindFriends(this.people,
      {this.initial = _ListKind.all, this.discovery = false});
  final bool discovery;
  final _ListKind initial;
  final _People people;
  @override
  State<_FindFriends> createState() => _FindFriendsState();
}

class _FindFriendsState extends State<_FindFriends> {
  static const _size = 20;
  late _ListKind kind = widget.initial;
  String query = '';
  int _generation = 0, _page = 0;
  final _items = <String, SocialPerson>{};
  bool _loading = false, _failed = false, _more = false;
  String? _errorMessage;
  _People get people => widget.people;
  bool get _remote => people.social != null;
  bool get _search => kind == _ListKind.all && query.length >= 2;
  bool get _paged => _remote && (_search || kind != _ListKind.all);

  String normalize(String value) =>
      value.trim().replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();

  @override
  void initState() {
    super.initState();
    people.social?.socialRevision.addListener(_reload);
    if (_paged) _loadPage();
  }

  @override
  void dispose() {
    people.social?.socialRevision.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    if (people.isPublishing) return;
    setState(() {
      _generation++;
      _items.clear();
      _page = 0;
      _loading = _failed = _more = false;
      _errorMessage = null;
    });
    if (_paged) _loadPage();
  }

  Future<void> _loadPage() async {
    if (_loading || !_paged) return;
    final api = people.social!;
    final generation = _generation;
    setState(() {
      _loading = true;
      _failed = false;
      _errorMessage = null;
    });
    try {
      final page = await switch (kind) {
        _ListKind.following =>
          api.getFollowing(people.user.id, page: _page, size: _size),
        _ListKind.followers =>
          api.getFollowers(people.user.id, page: _page, size: _size),
        _ListKind.all => api.searchUsers(query, page: _page, size: _size),
      };
      if (!mounted || generation != _generation) return;
      final before = _items.length;
      for (final item in page) {
        _items[item.userId] = kind == _ListKind.following
            ? item.copyWith(isFollowing: true)
            : item;
      }
      _more = page.length >= _size && _items.length > before;
      _page++;
    } on ApiException catch (e) {
      if (!mounted || generation != _generation) return;
      logIgnoredError('friends.load_${kind.name}', e);
      _failed = true;
      _errorMessage = e.message;
    } catch (e) {
      if (!mounted || generation != _generation) return;
      logIgnoredError('friends.load_${kind.name}', e);
      _failed = true;
      _errorMessage = null;
    }
    if (!mounted || generation != _generation) return;
    setState(() => _loading = false);
  }

  Widget _row(BuildContext context, SocialPerson e) {
    final follows = people.follows(e);
    final followsMe = e.followsMe || kind == _ListKind.followers;
    final busy = people.busy.contains(e.userId);
    final api = people.social;
    if (widget.discovery) return _SuggestedRow(people, e);
    return ListTile(
        key: ValueKey(e.userId),
        contentPadding: EdgeInsets.zero,
        onTap: api == null || busy
            ? null
            : () => openPublicUserProfile(
                context, api, e.copyWith(isFollowing: follows)),
        leading: _Avatar(e, size: 44),
        title: Text(e.displayName),
        subtitle: Text([
          if (_handle(e).isNotEmpty) _handle(e),
          if (e.mutualFriendsCount > 0) '${e.mutualFriendsCount} ortaq dost',
          '${e.totalXp} XP',
          if (followsMe) follows ? 'Qarşılıqlı izləyirsiniz' : 'Səni izləyir',
        ].join(' · ')),
        trailing: IziFollowIconButton(
          following: follows,
          followsMe: followsMe,
          busy: busy,
          onPressed: () => people.toggle(context, e),
        ));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
        appBar: AppBar(
            leading: widget.discovery
                ? const BackButton()
                : const IziCloseButton(key: Key('find_friends_close_button')),
            title: const Text('Dost tap'),
            centerTitle: true,
            bottom: PreferredSize(
                preferredSize: const Size.fromHeight(2),
                child: Divider(height: 2, thickness: 2, color: p.border))),
        body: SafeArea(
            child: ListenableBuilder(
                listenable: people,
                builder: (context, _) {
                  final source = _paged
                      ? _items.values
                      : widget.discovery && query.isEmpty
                          ? people.suggestions
                          : people.entries;
                  final needle = normalize(query);
                  final results = source
                      .where((e) =>
                          people.visible(e) &&
                          (kind != _ListKind.all ||
                              query.isNotEmpty ||
                              !people.hidden.contains(e.userId)) &&
                          (kind != _ListKind.following || people.follows(e)) &&
                          (_remote && _search ||
                              normalize('${e.displayName} ${e.username}')
                                  .contains(needle)))
                      .toList();
                  final loading = _paged ? _loading : people.loading;
                  final failed = _paged ? _failed : people.failed;
                  final search = TextField(
                    onChanged: (s) {
                      query = s.trim();
                      if (kind == _ListKind.all) {
                        _reload();
                      } else {
                        setState(() {});
                      }
                    },
                    decoration: InputDecoration(
                      hintText: _remote
                          ? 'Ad və ya istifadəçi adı'
                          : 'Ada görə axtar',
                      prefixIcon: const Icon(Icons.search_rounded),
                      prefixIconColor: p.muted,
                      hintStyle: TextStyle(color: p.muted),
                      filled: true,
                      fillColor: p.surface,
                      border: OutlineInputBorder(
                        borderSide: BorderSide(color: p.border, width: 1.8),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: p.border, width: 1.8),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: p.primary, width: 2),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                  );
                  final list = ListView(
                      padding: const EdgeInsets.all(20),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      children: [
                        if (widget.discovery) ...[
                          if (query.isEmpty)
                            Text('Tanıya biləcəyin şəxslər',
                                style: Theme.of(context).textTheme.titleLarge),
                        ] else ...[
                          TactileButton(
                              label: 'Tətbiqi paylaş',
                              icon: Icons.qr_code_rounded,
                              onPressed: () =>
                                  showInvite(context, people.user)),
                          const SizedBox(height: 24),
                          Text(_remote ? 'İstifadəçilər' : 'Nümunə reytinq',
                              style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 12),
                          search,
                          const SizedBox(height: 10),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(children: [
                              for (final tab in _ListKind.values)
                                if (_remote || tab != _ListKind.followers)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                        showCheckmark: false,
                                        selectedColor: p.primaryTint,
                                        backgroundColor: p.surface,
                                        side: BorderSide(
                                          color: kind == tab
                                              ? p.primary
                                              : p.border,
                                          width: kind == tab ? 1.8 : 1.5,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            AppRadius.sm,
                                          ),
                                        ),
                                        labelStyle: TextStyle(
                                          color: kind == tab
                                              ? p.primary
                                              : p.muted,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        label: Text(tab.label),
                                        selected: kind == tab,
                                        onSelected: (_) {
                                          if (kind == tab) return;
                                          kind = tab;
                                          _reload();
                                        }),
                                  )
                            ]),
                          ),
                          if (!_remote)
                            Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                child: Text(
                                    'İzləmə siyahın bu cihazda saxlanılır.',
                                    style: TextStyle(color: p.muted))),
                        ],
                        for (final e in results) _row(context, e),
                        if (loading)
                          const IziListSkeleton(rows: 4, compact: true)
                        else if (failed)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 28),
                            child: Column(
                              children: [
                                Icon(Icons.cloud_off_rounded,
                                    color: p.muted, size: 36),
                                const SizedBox(height: 10),
                                Text(
                                  _remote
                                      ? 'İstifadəçilər yüklənmədi.'
                                      : 'Reytinq yüklənmədi.',
                                  textAlign: TextAlign.center,
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                                if ((_paged
                                        ? _errorMessage
                                        : people.errorMessage)
                                    case final msg?) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    msg,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: p.muted),
                                  ),
                                ],
                                const SizedBox(height: 8),
                                TextButton.icon(
                                    onPressed: _paged ? _loadPage : people.load,
                                    icon: const Icon(Icons.refresh_rounded),
                                    label: const Text('Yenidən cəhd et')),
                              ],
                            ),
                          )
                        else if (_more)
                          TextButton(
                              onPressed: _loadPage,
                              child: const Text('Daha çox göstər'))
                        else if (results.isEmpty &&
                            query.isEmpty &&
                            _items.isNotEmpty &&
                            _items.keys.any((id) =>
                                people.social?.blockedIds.contains(id) == true))
                          const Text(
                              'Göstəriləcək profil yoxdur. Bloklanmış profilləri Lent ayarlarından idarə et.')
                        else if (results.isEmpty)
                          Text(query.isNotEmpty
                              ? 'İstifadəçi tapılmadı.'
                              : switch (kind) {
                                  _ListKind.following =>
                                    'Hələ heç kimi izləmirsən.',
                                  _ListKind.followers =>
                                    'Hələ izləyicin yoxdur.',
                                  _ListKind.all => 'İstifadəçi tapılmadı.',
                                })
                      ]);
                  if (!widget.discovery) return list;
                  return Column(children: [
                    Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                        child: search),
                    Expanded(child: list),
                  ]);
                })));
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar(this.entry, {this.size = 62});
  final SocialPerson entry;
  final double size;
  @override
  Widget build(BuildContext context) {
    final colors = [
      AppColors.info,
      AppColors.iziOrange,
      AppColors.secondary,
      AppColors.premium
    ];
    final color = colors[entry.userId.hashCode % colors.length];
    return MemberAvatar(
      userId: entry.userId,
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
