part of 'profile_friends.dart';

class _ContactsOption extends StatefulWidget {
  const _ContactsOption(this.people);
  final _People people;

  @override
  State<_ContactsOption> createState() => _ContactsOptionState();
}

class _ContactsOptionState extends State<_ContactsOption>
    with SingleTickerProviderStateMixin {
  late final AnimationController dots;
  bool pending = false;

  @override
  void initState() {
    super.initState();
    dots = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
  }

  @override
  void dispose() {
    dots.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    if (pending) return;
    setState(() => pending = true);
    if (!MediaQuery.disableAnimationsOf(context)) dots.repeat();
    try {
      final status =
          await FlutterContacts.permissions.request(PermissionType.read);
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      Navigator.of(context)
          .push(_friendRoute(context, _FriendContacts(widget.people, status)));
    } catch (_) {
      if (mounted) showIziNotice(context, 'Kontaktlara giriş alınmadı.');
    } finally {
      if (mounted) {
        dots.stop();
        setState(() => pending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => _DiscoveryOption(
        icon: const _AddressBook(),
        label: 'Kontaktlardan tap',
        onTap: pending ? null : _open,
        loading: !pending
            ? null
            : Semantics(
                label: 'Yüklənir',
                child: AnimatedBuilder(
                    animation: dots,
                    builder: (context, _) => Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (var i = 0; i < 3; i++)
                                Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 4),
                                    child: CircleAvatar(
                                        radius: 6,
                                        backgroundColor:
                                            (dots.value * 3).floor() == i
                                                ? context.palette.muted
                                                : context.palette.border)),
                            ]))),
      );
}

class _FriendContacts extends StatefulWidget {
  const _FriendContacts(this.people, this.permission);
  final PermissionStatus permission;
  final _People people;

  @override
  State<_FriendContacts> createState() => _FriendContactsState();
}

class _FriendContactsState extends State<_FriendContacts> {
  bool loading = true;
  bool denied = false;
  bool failed = false;
  bool remoteMatched = false;
  bool featureDisabled = false;
  bool expandMatches = false;
  List<({String name, String phone, String? phoneHash})> contacts = const [];
  List<SocialPerson> matchedPeople = const [];
  Set<String> matchedHashes = const {};
  late final AppLifecycleListener lifecycle;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onResume: () {
      if (!loading) _load();
    });

    _load(widget.permission);
  }

  @override
  void dispose() {
    lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load([PermissionStatus? initial]) async {
    setState(() {
      loading = true;
      failed = denied = remoteMatched = featureDisabled = false;
      contacts = const [];
      matchedPeople = const [];
      matchedHashes = const {};
    });
    try {
      final status = initial ??
          await FlutterContacts.permissions.check(PermissionType.read);
      if (!mounted) return;
      if (status != PermissionStatus.granted &&
          status != PermissionStatus.limited) {
        denied = true;
        return;
      }
      final list =
          await FlutterContacts.getAll(properties: {ContactProperty.phone});
      if (!mounted) return;
      contacts = [
        for (final c in list)
          for (final phone in c.phones)
            if (phone.number.trim().isNotEmpty)
              (
                name: c.displayName?.trim() ?? '',
                phone: phone.number,
                phoneHash: switch (normalizePhoneE164(phone.number)) {
                  final e164? => phoneClientSha256(e164),
                  null => null,
                },
              ),
      ];
      final api = widget.people.social;
      final hashes = contacts
          .map((c) => c.phoneHash)
          .whereType<String>()
          .toSet()
          .toList();
      if (api != null && hashes.isNotEmpty) {
        try {
          final found = await api.matchContacts(hashes);
          if (!mounted) return;
          remoteMatched = true;
          matchedHashes = found.map((m) => m.phoneHash).toSet();
          final byId = <String, SocialPerson>{};
          for (final m in found) {
            if (widget.people.visible(m.person)) {
              byId[m.person.userId] = m.person;
            }
          }
          matchedPeople = byId.values.toList();
        } on ApiException catch (e) {
          if (e.status == 403 && e.code == 'CONTACT_DISCOVERY_DISABLED') {
            featureDisabled = true;
          } else {
            logIgnoredError('contacts.match', e);
          }
        } catch (e) {
          logIgnoredError('contacts.match', e);
        }
      }
    } catch (_) {
      failed = true;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _invite(String phone) async {
    final number = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final link = inviteLink(widget.people.user);
    final uri = Uri(
        scheme: 'sms',
        path: number,
        query:
            'body=${Uri.encodeComponent("HazırOl-da birlikdə hazırlaşaq! $link")}');
    try {
      if (number.isNotEmpty &&
          await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        return;
      }
    } catch (_) {
      // Devices without messaging can still share the invitation link.
    }
    if (mounted) await showInvite(context, widget.people.user);
  }

  @override
  Widget build(BuildContext context) {
    final people = widget.people;
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(
        leading: loading ? const IziCloseButton() : const BackButton(),
        title: const Text('Kontaktlar'),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Divider(height: 2, thickness: 2, color: p.border),
        ),
      ),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: Duration(
              milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 190),
          child: loading
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const HazirolMascot(
                      mood: MascotMood.reading,
                      size: 132,
                      repeat: true,
                      decorative: true),
                  const SizedBox(height: 8),
                  Text(
                    'Yüklənir…',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: p.muted),
                  ),
                ]))
              : ListenableBuilder(
                  listenable: people,
                  builder: (context, _) => _content(context)),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Material(
          color: p.surface,
          shape: Border(top: BorderSide(color: p.border, width: 2)),
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            leading: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: p.primaryTint,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: p.primary.withValues(alpha: 0.35),
                  width: 1.5,
                ),
              ),
              child: Icon(Icons.link_rounded, color: p.primary, size: 22),
            ),
            title: Text(
              'Linklə dəvət et',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            trailing: Icon(Icons.chevron_right_rounded, color: p.muted),
            onTap: () => showInvite(context, people.user),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final p = context.palette;
    if (denied || failed || contacts.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const _AddressBook(),
            const SizedBox(height: 16),
            Text(
                denied
                    ? 'Kontaktları görmək üçün ayarlarda icazə ver.'
                    : failed
                        ? 'Kontaktları yükləmək alınmadı.'
                        : 'Nömrəsi olan kontakt tapılmadı.',
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            TactileButton(
              isExpanded: false,
              label: denied ? 'Ayarları aç' : 'Yenidən yoxla',
              onPressed:
                  denied ? FlutterContacts.permissions.openSettings : _load,
            ),
          ]),
        ),
      );
    }
    // When backend phone matching succeeded, show verified matches and exclude
    // them from SMS invite. Otherwise fall back to local name comparison.
    String normalize(String s) => s
        .trim()
        .replaceAll('İ', 'i')
        .replaceAll('I', 'ı')
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ');
    final List<SocialPerson> matches;
    final List<({String name, String phone, String? phoneHash})> invitable;
    if (remoteMatched) {
      matches = matchedPeople.where(widget.people.visible).toList();
      invitable = contacts
          .where((c) => c.phoneHash == null || !matchedHashes.contains(c.phoneHash))
          .toList();
    } else if (featureDisabled) {
      matches = const [];
      invitable = contacts;
    } else {
      final names = contacts
          .map((c) => normalize(c.name))
          .where((n) => n.contains(' '))
          .toSet();
      matches = widget.people.suggestions
          .where((e) => names.contains(normalize(e.displayName)))
          .toList();
      invitable = contacts;
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: invitable.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (featureDisabled)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      'Kontaktlarla avtomatik dost tapma hazırda deaktiv edilib.',
                      style: TextStyle(color: p.muted),
                    ),
                  ),
                if (widget.people.social case final api?)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      onPressed: () =>
                          openSettings(context, PhoneSettings(social: api)),
                      icon: const Icon(Icons.phone_rounded, size: 18),
                      label: const Text('Telefon nömrəsi və məxfilik ayarları'),
                    ),
                  ),
                if (matches.isNotEmpty) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(remoteMatched
                        ? 'HazırOl-da olanlar (${matches.length})'
                        : 'Adı uyğun gələnlər (${matches.length})'),
                    trailing: matches.length > 3
                        ? Icon(expandMatches
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded)
                        : null,
                    onTap: matches.length > 3
                        ? () => setState(() => expandMatches = !expandMatches)
                        : null,
                  ),
                  if (!remoteMatched)
                    Text('İzləməzdən əvvəl profili yoxla.',
                        style: TextStyle(color: p.muted)),
                  for (final person
                      in matches.take(expandMatches ? matches.length : 3))
                    _SuggestedRow(widget.people, person),
                ],
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text('HAZIROL-A DƏVƏT ET (${invitable.length})',
                      style: TextStyle(
                          color: p.muted,
                          fontSize: AppFontSize.sm,
                          fontWeight: FontWeight.w700)),
                ),
              ]);
        }
        final c = invitable[i - 1];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            backgroundColor: const [
              AppColors.info,
              AppColors.secondary,
              AppColors.error,
              AppColors.premium
            ][i % 4],
            child: Text(c.name.isEmpty ? '#' : c.name.characters.first,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
          title: Text(c.name.isEmpty ? c.phone : c.name,
              maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: c.name.isEmpty ? null : Text(c.phone),
          trailing: TactileIconButton(
            tooltip: 'SMS ilə dəvət et',
            icon: Icons.mail_rounded,
            backgroundColor: p.surfaceElevated,
            borderColor: p.borderStrong,
            shadowColor: p.borderStrong,
            foregroundColor: p.primary,
            onPressed: () => _invite(c.phone),
          ),
        );
      },
    );
  }
}
