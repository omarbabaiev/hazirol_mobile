import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';

const _reportReasons = <(String code, String label)>[
  ('SPAM', 'Spam'),
  ('HARASSMENT', 'Təhqir və ya təqib'),
  ('INAPPROPRIATE_PROFILE', 'Uyğunsuz profil və ya ad'),
  ('CHEATING', 'Hiylə və ya ədalətsiz oyun'),
  ('FAKE_ACCOUNT', 'Saxta hesab'),
  ('OTHER', 'Digər'),
];

Future<void> showSocialControls(
  BuildContext context,
  ApiSocialRepository social, {
  SocialPerson? person,
  String? postId,
  String source = 'PUBLIC_PROFILE',
}) async {
  final deps = AppScope.maybeOf(context);
  final viewer = deps?.authRepository.currentUser;
  if (viewer == null || deps == null) return;
  social.bindViewer(deps.profileStore, viewer.id);
  if (person == null) {
    unawaited(social.syncBlockedUsers());
  }
  final other =
      person != null && person.userId.isNotEmpty && person.userId != viewer.id;
  final action = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
          child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(person?.displayName ?? 'Lent ayarları',
                        style: Theme.of(sheet).textTheme.titleLarge),
                    const SizedBox(height: 12),
                    const Text(
                        'Lentdə öz nəticələrini, izlədiyin şəxslərin paylaşımlarını və günün sualını görürsən. Səni izləyənlər də nəticələrini görə bilər.'),
                    const SizedBox(height: 12),
                    const Text(
                        'Səssizə alma serverdə saxlanılır, izləməni saxlayır, lakin paylaşımları və hekayələri gizlədir. Bloklama isə qarşılıqlı izləməni silir və bir-birinizin profilini gizlədir.'),
                    if (other) ...[
                      ListTile(
                          leading: const Icon(Icons.volume_off_outlined),
                          title: Text(
                              social.mutedPeople.containsKey(person.userId)
                                  ? 'Səssizdən çıxar'
                                  : 'Səssizə al'),
                          onTap: () => Navigator.pop(sheet, 'mute')),
                      ListTile(
                          leading: const Icon(Icons.block_rounded),
                          title: Text(
                              social.blockedIds.contains(person.userId)
                                  ? 'Bloku aç'
                                  : 'Blokla'),
                          onTap: () => Navigator.pop(sheet, 'block')),
                    ],
                    if (person != null && (other || postId != null))
                      ListTile(
                          leading: const Icon(Icons.flag_outlined),
                          title: const Text('Şikayət et'),
                          onTap: () => Navigator.pop(sheet, 'report')),
                    if (person == null) ...[
                      const SizedBox(height: 12),
                      _FeedAudienceTile(social: social),
                      ValueListenableBuilder<int>(
                          valueListenable: social.socialRevision,
                          builder: (context, _, __) => Column(children: [
                                for (final block in [true, false])
                                  for (final entry in (block
                                          ? social.blockedPeople
                                          : social.mutedPeople)
                                      .entries)
                                    ListTile(
                                        title: Text(entry.value),
                                        subtitle: Text(block
                                            ? 'Bloklanıb'
                                            : 'Səssizə alınıb'),
                                        trailing: IconButton(
                                            tooltip: block
                                                ? 'Bloku aç'
                                                : 'Səssizdən çıxar',
                                            icon:
                                                const Icon(Icons.undo_rounded),
                                            onPressed: () async {
                                              try {
                                                await social.setVisibility(
                                                    SocialPerson(
                                                        userId: entry.key,
                                                        displayName:
                                                            entry.value),
                                                    block: block,
                                                    enabled: false);
                                              } on ApiException catch (e) {
                                                if (context.mounted) {
                                                  showIziNotice(
                                                      context, e.message);
                                                }
                                              } catch (_) {
                                                if (context.mounted) {
                                                  showIziNotice(context,
                                                      'Dəyişiklik saxlanmadı.');
                                                }
                                              }
                                            })),
                              ])),
                    ],
                    ListTile(
                        title: const Text('Bağla'),
                        leading: const Icon(Icons.close),
                        onTap: () => Navigator.pop(sheet)),
                  ]))));
  if (!context.mounted ||
      action == null ||
      person == null ||
      deps.authRepository.currentUser?.id != viewer.id) {
    return;
  }
  if (action == 'report') {
    await reportSocialUser(
      context,
      social,
      person,
      postId: postId,
      source: postId != null ? 'FEED_POST' : source,
    );
    return;
  }
  final block = action == 'block';
  final currentlyBlocked = social.blockedIds.contains(person.userId);
  await toggleSocialVisibility(
    context,
    social,
    person,
    block: block,
    enabled: block
        ? !currentlyBlocked
        : !social.mutedPeople.containsKey(person.userId),
    popOnBlock: postId == null,
  );
}

Future<void> reportSocialUser(
  BuildContext context,
  ApiSocialRepository social,
  SocialPerson person, {
  String? postId,
  String source = 'PUBLIC_PROFILE',
}) async {
  final deps = AppScope.maybeOf(context);
  final viewer = deps?.authRepository.currentUser;
  if (deps == null || viewer == null) return;
  final reasonCode = await showDialog<String>(
      context: context,
      builder: (dialog) =>
          SimpleDialog(title: const Text('Şikayətin səbəbi'), children: [
            for (final item in _reportReasons)
              SimpleDialogOption(
                  onPressed: () => Navigator.pop(dialog, item.$1),
                  child: Text(item.$2)),
            SimpleDialogOption(
                onPressed: () => Navigator.pop(dialog),
                child: const Text('Ləğv et')),
          ]));
  if (reasonCode == null ||
      !context.mounted ||
      deps.authRepository.currentUser?.id != viewer.id) {
    return;
  }
  try {
    await social.reportUser(
      person.userId,
      reasonCode: reasonCode,
      source: postId != null ? 'FEED_POST' : source,
      targetPostId: postId,
    );
    if (context.mounted) {
      showIziNotice(context, 'Şikayət qeydə alındı.', success: true);
    }
  } on ApiException catch (e) {
    if (context.mounted) {
      showIziNotice(context, e.message);
    }
  } catch (_) {
    if (context.mounted) {
      showIziNotice(context, 'Şikayət göndərilmədi. Yenidən cəhd et.');
    }
  }
}

Future<bool> toggleSocialVisibility(
  BuildContext context,
  ApiSocialRepository social,
  SocialPerson person, {
  required bool block,
  required bool enabled,
  bool popOnBlock = false,
}) async {
  final deps = AppScope.maybeOf(context);
  final viewer = deps?.authRepository.currentUser;
  if (deps != null && viewer != null) {
    social.bindViewer(deps.profileStore, viewer.id);
  }
  try {
    await social.setVisibility(person, block: block, enabled: enabled);
    if (context.mounted && block && enabled && popOnBlock) {
      Navigator.pop(context);
    }
    return true;
  } on ApiException catch (e) {
    if (context.mounted) showIziNotice(context, e.message);
    return false;
  } catch (_) {
    if (context.mounted) showIziNotice(context, 'Dəyişiklik saxlanmadı.');
    return false;
  }
}

class _FeedAudienceTile extends StatefulWidget {
  const _FeedAudienceTile({required this.social});
  final ApiSocialRepository social;

  @override
  State<_FeedAudienceTile> createState() => _FeedAudienceTileState();
}

class _FeedAudienceTileState extends State<_FeedAudienceTile> {
  bool _onlyMe = false;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final audience = await widget.social.getFeedAudience();
      if (mounted) setState(() => _onlyMe = audience == 'ONLY_ME');
    } catch (_) {
      // Keep default when offline or endpoint unavailable.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggle(bool onlyMe) async {
    if (_saving) return;
    final previous = _onlyMe;
    setState(() {
      _onlyMe = onlyMe;
      _saving = true;
    });
    try {
      final saved = await widget.social.setFeedAudience(
        onlyMe ? 'ONLY_ME' : 'FOLLOWERS',
      );
      if (mounted) setState(() => _onlyMe = saved == 'ONLY_ME');
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _onlyMe = previous);
        showIziNotice(context, e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _onlyMe = previous);
        showIziNotice(context, 'Auditoriya ayarı saxlanmadı.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text('Yeni paylaşımlar yalnız mənə görünsün'),
      subtitle: Text(
        _onlyMe
            ? 'Yalnız mən (ONLY_ME) — yeni nailiyyətlər lentə düşməyəcək'
            : 'İzləyicilər (FOLLOWERS) — nailiyyətləriniz lentdə görünəcək',
      ),
      value: _onlyMe,
      onChanged: (_loading || _saving) ? null : _toggle,
    );
  }
}
