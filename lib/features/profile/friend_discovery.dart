part of 'profile_friends.dart';

PageRoute<void> _friendRoute(BuildContext context, Widget page,
    {bool modal = false}) {
  if (MediaQuery.disableAnimationsOf(context)) {
    return PageRouteBuilder<void>(
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (_, __, ___) => page,
    );
  }
  // The first page rises over the feed. Nested pages push it to the left.
  return CupertinoPageRoute<void>(
      fullscreenDialog: modal, builder: (_) => page);
}

class _FriendDiscovery extends StatelessWidget {
  const _FriendDiscovery(this.people);
  final _People people;

  @override
  Widget build(BuildContext context) {
    final user = people.user;
    final p = context.palette;
    final heading = Theme.of(context)
        .textTheme
        .titleLarge
        ?.copyWith(fontWeight: FontWeight.w700, height: 1.2);
    void open(Widget page) =>
        Navigator.of(context).push(_friendRoute(context, page));
    void search() => open(_FindFriends(people, discovery: true));
    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                const Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                        padding: EdgeInsets.only(left: 4),
                        child: IziCloseButton(
                            key: Key('friend_discovery_close')))),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                  child: Text('Dost tap', style: heading),
                ),
                ListenableBuilder(
                  listenable: people,
                  builder: (context, _) => Column(children: [
                    if (people.config.contactDiscoveryEnabled)
                      _ContactsOption(people),
                    _DiscoveryOption(
                      icon: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: p.primaryTint,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: p.primary.withValues(alpha: 0.35),
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          Icons.search_rounded,
                          size: 26,
                          color: p.primary,
                        ),
                      ),
                      label: 'Adla axtar',
                      onTap: search,
                    ),
                    if (people.config.publicProfileQrEnabled)
                      _DiscoveryOption(
                        icon: Stack(clipBehavior: Clip.none, children: [
                          MemberAvatar(
                            userId: user.id,
                            initials: user.fullName.characters.first,
                            isCurrentUser: true,
                            size: 46,
                            fallbackColor: AppColors.primaryLight,
                            avatar: user.avatar,
                            photoFileId: user.profilePhotoFileId,
                          ),
                          Positioned(
                              right: -4,
                              bottom: -4,
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: p.surfaceElevated,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: p.borderStrong,
                                    width: 1.5,
                                  ),
                                ),
                                child: Icon(Icons.ios_share_rounded,
                                    size: 13, color: p.primary),
                              )),
                        ]),
                        label: 'Profil linkin',
                        onTap: () =>
                            showProfileLink(context, user, people.social),
                      ),
                  ]),
                ),
                ListenableBuilder(
                  listenable: people,
                  builder: (context, _) {
                    final suggestions = people.suggestions.take(8).toList();
                    if (suggestions.isEmpty && people.loading) {
                      return const Padding(
                          padding: EdgeInsets.all(16),
                          child: IziFriendSuggestionsSkeleton());
                    }
                    if (suggestions.isEmpty && people.failed) {
                      return TextButton.icon(
                          onPressed: people.load,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Təklifləri yenidən yüklə'));
                    }
                    if (suggestions.isEmpty) return const SizedBox.shrink();
                    return Column(children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 12, 10),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final viewAllButton = TextButton(
                              style: TextButton.styleFrom(
                                minimumSize: const Size(0, 40),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                foregroundColor: p.primary,
                              ),
                              onPressed: search,
                              child: const Text(
                                'HAMISINA BAX',
                                textAlign: TextAlign.end,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: AppFontSize.sm,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            );
                            final title = Text(
                              'Tanıya biləcəyin şəxslər',
                              style: heading,
                            );
                            final largeNarrow = constraints.maxWidth < 360 &&
                                MediaQuery.textScalerOf(context)
                                        .scale(AppFontSize.sm) >=
                                    18;
                            if (largeNarrow) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  title,
                                  const SizedBox(height: 4),
                                  viewAllButton,
                                ],
                              );
                            }
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(child: title),
                                const SizedBox(width: 8),
                                Flexible(child: viewAllButton),
                              ],
                            );
                          },
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final e in suggestions)
                                _SuggestionCard(people, e,
                                    key: ValueKey(e.userId)),
                            ],
                          ),
                        ),
                      ),
                    ]);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddressBook extends StatelessWidget {
  const _AddressBook();

  @override
  Widget build(BuildContext context) =>
      Stack(alignment: Alignment.center, children: [
        Container(
          width: 41,
          height: 46,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(5),
            border: const Border(
                right: BorderSide(color: Color(0xffffe9af), width: 4)),
          ),
          child: const Icon(Icons.person_rounded,
              size: 32, color: Color(0xffc36a00)),
        ),
        Positioned(
            left: 0,
            child: Column(children: [
              for (var i = 0; i < 3; i++)
                const SizedBox(
                    height: 12,
                    child: Icon(Icons.remove_rounded,
                        size: 12, color: Color(0xffc36a00))),
            ])),
      ]);
}

class _DiscoveryOption extends StatefulWidget {
  const _DiscoveryOption(
      {required this.icon,
      required this.label,
      required this.onTap,
      this.loading});
  final Widget icon;
  final String label;
  final VoidCallback? onTap;
  final Widget? loading;

  @override
  State<_DiscoveryOption> createState() => _DiscoveryOptionState();
}

class _DiscoveryOptionState extends State<_DiscoveryOption> {
  static const double _lipHeight = 3.5;
  late final TactilePressController _press;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _press = TactilePressController(onChanged: _setPressed);
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _setPressed(bool next) {
    if (_pressed == next) return;
    if (mounted) {
      setState(() => _pressed = next);
    } else {
      _pressed = next;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final enabled = widget.onTap != null;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final depressed = _pressed || !enabled;
    final topOffset = depressed ? _lipHeight : 0.0;
    final bottomLip = depressed ? 0.0 : _lipHeight;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: TactilePressListener(
        controller: _press,
        enabled: enabled,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapCancel: enabled ? _press.cancel : null,
          onTap: enabled
              ? () {
                  AppHaptics.tap();
                  widget.onTap?.call();
                }
              : null,
          child: AnimatedScale(
            scale: _pressed && !reduce ? .985 : 1,
            duration: TactilePressController.animationDuration(
              pressed: _pressed,
              reduceMotion: reduce,
              up: const Duration(milliseconds: 95),
            ),
            child: AnimatedContainer(
              duration: TactilePressController.animationDuration(
                pressed: _pressed,
                reduceMotion: reduce,
              ),
              curve: Curves.easeOut,
              constraints: const BoxConstraints(minHeight: 74),
              margin: EdgeInsets.only(top: topOffset, bottom: bottomLip),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: p.borderStrong, width: 1.8),
                boxShadow: bottomLip > 0
                    ? [
                        BoxShadow(
                          color: p.borderStrong,
                          offset: Offset(0, bottomLip),
                        ),
                      ]
                    : null,
              ),
              child: widget.loading ??
                  Row(children: [
                    SizedBox.square(
                      dimension: 48,
                      child: Center(child: widget.icon),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        widget.label,
                        style: TextStyle(
                          fontSize: AppFontSize.md,
                          fontWeight: FontWeight.w700,
                          color: p.ink,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: p.muted,
                      size: 24,
                    ),
                  ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard(this.people, this.person, {super.key});
  final _People people;
  final SocialPerson person;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final api = people.social;
    final busy = people.busy.contains(person.userId);
    final handle = _handle(person);
    return Container(
      width: (MediaQuery.sizeOf(context).width * .42).clamp(150.0, 174.0),
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.border, width: 1.8),
        boxShadow: [
          BoxShadow(color: p.border, offset: const Offset(0, 3)),
        ],
      ),
      child: Stack(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 18, 12, 14),
          child: Column(children: [
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: api == null || busy
                  ? null
                  : () => openPublicUserProfile(
                        context,
                        api,
                        person.copyWith(isFollowing: people.follows(person)),
                      ),
              child: Column(children: [
                _Avatar(person, size: 60),
                const SizedBox(height: 10),
                Text(
                  person.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: p.ink,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  _personSubtitle(person, handle, compact: true),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: p.muted,
                    fontSize: AppFontSize.xs,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            IziFollowButton(
              following: people.follows(person),
              busy: busy,
              compact: true,
              onPressed: () => people.toggle(context, person),
            ),
          ]),
        ),
        Positioned(
          right: 0,
          top: 0,
          child: IconButton(
            tooltip: 'Gizlət',
            visualDensity: VisualDensity.compact,
            onPressed: people.hiding || busy
                ? null
                : () => people.hide(context, person.userId),
            icon: Icon(Icons.close_rounded, size: 18, color: p.muted),
          ),
        ),
      ]),
    );
  }
}

String _personSubtitle(SocialPerson person, String handle,
    {bool compact = false}) {
  final mutual = person.mutualFriendsCount > 0
      ? '${person.mutualFriendsCount} ortaq dost'
      : null;
  if (compact) {
    if (mutual != null) return mutual;
    if (person.followsMe) return 'Səni izləyir';
    return handle.isEmpty ? '${person.totalXp} XP' : handle;
  }
  final parts = <String>[
    if (handle.isNotEmpty) handle,
    if (mutual != null) mutual,
    if (person.followsMe) 'Səni izləyir',
  ];
  return parts.isEmpty ? '${person.totalXp} XP' : parts.join(' · ');
}

class _SuggestedRow extends StatelessWidget {
  const _SuggestedRow(this.people, this.person);
  final _People people;
  final SocialPerson person;

  @override
  Widget build(BuildContext context) {
    final api = people.social;
    final follows = people.follows(person);
    final busy = people.busy.contains(person.userId);
    final handle = _handle(person);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      minTileHeight: 80,
      leading: _Avatar(person, size: 56),
      title: Text(person.displayName,
          maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(_personSubtitle(person, handle),
          style: TextStyle(color: context.palette.muted),
          maxLines: 1,
          overflow: TextOverflow.ellipsis),
      onTap: api == null || busy
          ? null
          : () => openPublicUserProfile(
              context, api, person.copyWith(isFollowing: follows)),
      trailing: IziFollowIconButton(
        following: follows,
        followsMe: person.followsMe,
        busy: busy,
        onPressed: () => people.toggle(context, person),
      ),
    );
  }
}
