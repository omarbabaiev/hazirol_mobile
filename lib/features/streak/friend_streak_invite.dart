import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/app_logger.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/features/sheets/backend_sheet_prompt.dart';
import 'package:hazirol_mobile/features/streak/friend_streak_invite_art.dart';
import 'package:hazirol_mobile/features/streak/friend_streak_milestone.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

/// Offers a pending invitation first, then a friend's personal milestone
/// on a later visit. Both share the same visibility and dismissal guards.
class FriendStreakInvitePrompt extends StatefulWidget {
  const FriendStreakInvitePrompt({super.key});

  @override
  State<FriendStreakInvitePrompt> createState() =>
      _FriendStreakInvitePromptState();
}

class _FriendStreakInvitePromptState extends State<FriendStreakInvitePrompt> {
  final _shown = <String>{};
  late final AppLifecycleListener _lifecycle;
  Timer? _check;
  DateTime? _lastFeedCheck;
  bool _visible = false;
  bool _returningFromPrompt = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: (_) => _syncVisibility());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncVisibility();
  }

  bool get _onPath {
    final shell = AppShellScope.maybeOf(context);
    return ModalRoute.isCurrentOf(context) == true &&
        (shell?.selectedIndex ?? 0) == 0 &&
        shell?.selectedId != 'more' &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  }

  void _syncVisibility() {
    final visible = _onPath;
    if (visible == _visible) return;
    _visible = visible;
    _check?.cancel();
    _check = null;
    if (!visible) return;
    // Never chain a second prompt directly onto a dismissal.
    if (_returningFromPrompt) {
      _returningFromPrompt = false;
      return;
    }
    // Let the lesson finish sliding away and give backend sheets / path rewards priority.
    _check = Timer(const Duration(milliseconds: 850), _load);
  }

  Future<void> _load() async {
    final check = _check;
    if (BackendSheetPrompt.isPresenting) return;
    final deps = AppScope.of(context);
    final auth = deps.authRepository;
    final viewer = auth.currentUser;
    final social = deps.socialRepository;
    if (social == null ||
        !auth.isAuthenticated ||
        viewer == null ||
        viewer.provider == AuthProviderType.guest) {
      return;
    }

    social.bindViewer(deps.profileStore, viewer.id);
    List<FriendStreakItem> items = const [];
    try {
      items = await social.getFriendStreaks();
    } catch (error) {
      logIgnoredError('streak.invites', error);
    }
    bool stillOnPath() =>
        check == _check &&
        _onPath &&
        !BackendSheetPrompt.isPresenting &&
        auth.isAuthenticated &&
        viewer.id == auth.currentUser?.id;
    if (!mounted || !stillOnPath()) return;

    final invite = items
        .where((item) =>
            item.isPending &&
            item.isIncomingRequest &&
            item.id.isNotEmpty &&
            !_shown.contains(item.id) &&
            item.partner.userId.isNotEmpty &&
            item.partner.userId != viewer.id &&
            !social.hidesPosts(item.partner.userId))
        .firstOrNull;
    final Widget sheet;
    if (invite != null) {
      _shown.add(invite.id);
      sheet = _InviteSheet(invite: invite, viewer: viewer, social: social);
    } else {
      // Don't download the feed on every lesson return or tab change.
      final last = _lastFeedCheck;
      if (last != null &&
          DateTime.now().difference(last) < const Duration(minutes: 5)) {
        return;
      }
      final SocialFeedPage page;
      try {
        page = await social.getFeed();
      } catch (error) {
        logIgnoredError('streak.milestones', error);
        return;
      }
      if (!mounted || !stillOnPath()) return;
      final now = DateTime.now();
      _lastFeedCheck = now;
      final cutoff = now.subtract(const Duration(days: 1));
      final key = 'streak.milestones.shown.${viewer.id}';
      final seen = deps.profileStore.read<List>(key) ?? const [];
      // The feed contains the viewer and accounts they follow. Only use
      // personal milestones, never the shared day count of a friend streak.
      final post = page.items
          .where((post) =>
              post.type == 'STREAK_MILESTONE' &&
              post.value > 0 &&
              post.id.isNotEmpty &&
              post.author.userId.isNotEmpty &&
              post.author.userId != viewer.id &&
              !social.hidesPosts(post.author.userId) &&
              !post.kudosByMe &&
              post.myReaction == null &&
              post.createdAt != null &&
              !post.createdAt!.isBefore(cutoff) &&
              !post.createdAt!.isAfter(now) &&
              !seen.contains(post.id))
          .firstOrNull;
      if (post == null) return;
      unawaited(deps.profileStore
          .write(key, [post.id, ...seen.take(19)]).catchError(
              (Object error) => logIgnoredError('streak.seen', error)));
      sheet = FriendStreakMilestoneSheet(
        post: post,
        viewerId: viewer.id,
        social: social,
      );
    }

    _returningFromPrompt = true;
    Sfx.uiPopupOpen.play();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.palette.canvas,
      barrierColor: const Color(0xBF000000),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : const AnimationStyle(
              duration: Duration(milliseconds: 380),
              reverseDuration: Duration(milliseconds: 220),
            ),
      clipBehavior: Clip.antiAlias,
      builder: (_) => sheet,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _check?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _InviteSheet extends StatefulWidget {
  const _InviteSheet({
    required this.invite,
    required this.viewer,
    required this.social,
  });

  final FriendStreakItem invite;
  final UserProfile viewer;
  final ApiSocialRepository social;

  @override
  State<_InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends State<_InviteSheet> {
  bool _busy = false;
  String? _error;

  Future<void> _respond({required bool accept}) async {
    final auth = AppScope.of(context).authRepository;
    if (_busy || auth.currentUser?.id != widget.viewer.id) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final social = widget.social;
    final id = widget.invite.id;
    try {
      if (accept) {
        await social.acceptFriendStreak(id);
      } else {
        await social.endFriendStreak(id);
      }
    } catch (error) {
      if (!mounted) return;
      AppHaptics.error();
      setState(() {
        _busy = false;
        _error = error is ApiException
            ? error.message
            : 'Əməliyyat alınmadı. Yenidən cəhd et.';
      });
      return;
    }
    if (auth.currentUser?.id != widget.viewer.id) return;
    social.notifySocialChanged();
    if (!mounted || ModalRoute.isCurrentOf(context) != true) return;
    if (accept) {
      AppHaptics.success();
      showIziNotice(context, 'Ortaq seriya başladı! 🔥', success: true);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final partner = widget.invite.partner;
    return PopScope(
      canPop: !_busy,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(15, 5, 15, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 34,
                height: 5,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: _busy
                      ? LinearProgressIndicator(
                          semanticsLabel: 'Göndərilir',
                          color: p.primary,
                        )
                      : ColoredBox(color: p.borderStrong),
                ),
              ),
              FriendStreakInviteArt(partner: partner, viewer: widget.viewer),
              const SizedBox(height: 12),
              Text.rich(
                TextSpan(children: [
                  TextSpan(
                    text: partner.displayName,
                    style: TextStyle(color: p.primary),
                  ),
                  const TextSpan(
                      text:
                          ' səni birlikdə seriya başlatmağa\u00a0dəvət edir!'),
                ]),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontSize: AppFontSize.lg,
                      fontWeight: FontWeight.w700,
                      height: 1.4,
                    ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(_error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.error)),
                ),
              ],
              const SizedBox(height: 28),
              TactileButton(
                label: 'QƏBUL ET',
                height: 42,
                fontSize: AppFontSize.sm,
                onPressed: _busy ? null : () => _respond(accept: true),
              ),
              const SizedBox(height: 4),
              TactileButton(
                label: 'YOX, SAĞ OL',
                variant: TactileButtonVariant.ghost,
                height: 44,
                fontSize: AppFontSize.sm,
                foregroundColor: p.primary,
                onPressed: _busy ? null : () => _respond(accept: false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
