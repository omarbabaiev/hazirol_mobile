import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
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
    showDragHandle: true,
    builder: (sheet) {
      final p = sheet.palette;
      final theme = Theme.of(sheet).textTheme;
      final isMuted = person != null &&
          social.mutedPeople.containsKey(person.userId);
      final isBlocked =
          person != null && social.blockedIds.contains(person.userId);
      final actionRows = <Widget>[
        if (other) ...[
          _SheetActionRow(
            icon: isMuted
                ? Icons.volume_up_outlined
                : Icons.volume_off_outlined,
            label: isMuted ? 'Səssizdən çıxar' : 'Səssizə al',
            onTap: () => Navigator.pop(sheet, 'mute'),
          ),
          _SheetActionRow(
            icon: isBlocked
                ? Icons.lock_open_rounded
                : Icons.block_rounded,
            label: isBlocked ? 'Bloku aç' : 'Blokla',
            destructive: !isBlocked,
            onTap: () => Navigator.pop(sheet, 'block'),
          ),
        ],
        if (person != null && (other || postId != null))
          _SheetActionRow(
            icon: Icons.flag_outlined,
            label: 'Şikayət et',
            destructive: true,
            onTap: () => Navigator.pop(sheet, 'report'),
          ),
      ];

      return SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              IziCloseHeader(
                child: Text(
                  person?.displayName ?? 'Lent ayarları',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (actionRows.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Material(
                  color: p.canvas,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    side: BorderSide(color: p.border, width: 1.5),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < actionRows.length; i++) ...[
                        if (i > 0)
                          Divider(
                            height: 1,
                            thickness: 1,
                            color: p.border,
                          ),
                        actionRows[i],
                      ],
                    ],
                  ),
                ),
              ],
              if (person == null) ...[
                const SizedBox(height: AppSpacing.md),
                Material(
                  color: p.canvas,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    side: BorderSide(color: p.border, width: 1.5),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.xs,
                    ),
                    child: _FeedAudienceTile(social: social),
                  ),
                ),
                ValueListenableBuilder<int>(
                  valueListenable: social.socialRevision,
                  builder: (context, _, __) {
                    final entries = <(bool block, String id, String name)>[
                      for (final e in social.blockedPeople.entries)
                        (true, e.key, e.value),
                      for (final e in social.mutedPeople.entries)
                        (false, e.key, e.value),
                    ];
                    if (entries.isEmpty) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.md),
                      child: Material(
                        color: p.canvas,
                        clipBehavior: Clip.antiAlias,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          side: BorderSide(color: p.border, width: 1.5),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < entries.length; i++) ...[
                              if (i > 0)
                                Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: p.border,
                                ),
                              ListTile(
                                title: Text(entries[i].$3),
                                subtitle: Text(
                                  entries[i].$1 ? 'Bloklanıb' : 'Səssizə alınıb',
                                ),
                                trailing: IconButton(
                                  tooltip: entries[i].$1
                                      ? 'Bloku aç'
                                      : 'Səssizdən çıxar',
                                  icon: const Icon(Icons.undo_rounded),
                                  onPressed: () async {
                                    try {
                                      await social.setVisibility(
                                        SocialPerson(
                                          userId: entries[i].$2,
                                          displayName: entries[i].$3,
                                        ),
                                        block: entries[i].$1,
                                        enabled: false,
                                      );
                                    } on ApiException catch (e) {
                                      if (context.mounted) {
                                        showIziNotice(context, e.message);
                                      }
                                    } catch (_) {
                                      if (context.mounted) {
                                        showIziNotice(
                                          context,
                                          'Dəyişiklik saxlanmadı.',
                                        );
                                      }
                                    }
                                  },
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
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

class _SheetActionRow extends StatelessWidget {
  const _SheetActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = destructive ? p.error : p.ink;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Icon(icon, size: 22, color: fg),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
            ? 'Yeni nailiyyətlər lentdə görünməyəcək'
            : 'İzləyicilərin nailiyyətlərini görəcək',
      ),
      value: _onlyMe,
      onChanged: (_loading || _saving) ? null : _toggle,
    );
  }
}
