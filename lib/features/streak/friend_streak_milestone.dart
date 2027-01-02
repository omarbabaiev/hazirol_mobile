import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/app_logger.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/features/feed/feed_reaction.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'package:lottie/lottie.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

class FriendStreakMilestoneSheet extends StatefulWidget {
  const FriendStreakMilestoneSheet({
    super.key,
    required this.post,
    required this.viewerId,
    required this.social,
  });

  final SocialPost post;
  final String viewerId;
  final ApiSocialRepository social;

  @override
  State<FriendStreakMilestoneSheet> createState() =>
      _FriendStreakMilestoneSheetState();
}

enum _Reaction { ready, sending, sent, failed }

class _FriendStreakMilestoneSheetState
    extends State<FriendStreakMilestoneSheet> {
  _Reaction _state = _Reaction.ready;

  Future<void> _celebrate() async {
    final auth = AppScope.of(context).authRepository;
    final social = widget.social;
    if (_state == _Reaction.sending ||
        _state == _Reaction.sent ||
        auth.currentUser?.id != widget.viewerId ||
        social.hidesPosts(widget.post.author.userId)) {
      return;
    }
    setState(() => _state = _Reaction.sending);
    final reaction = FeedReaction.celebrate.apiCode;
    try {
      final result = await social.setKudos(widget.post.id,
          given: true, reaction: reaction);
      if (!result.kudosByMe || result.myReaction != reaction) {
        throw const FormatException('Unexpected celebration response');
      }
    } catch (error) {
      logIgnoredError('streak.celebrate', error);
      if (!mounted) return;
      AppHaptics.error();
      setState(() => _state = _Reaction.failed);
      return;
    }
    if (auth.currentUser?.id != widget.viewerId) {
      if (mounted && ModalRoute.isCurrentOf(context) == true) {
        Navigator.pop(context);
      }
      return;
    }
    social.notifySocialChanged();
    if (!mounted) return;
    setState(() => _state = _Reaction.sent);
    AppHaptics.success();
    Sfx.streakFire.play();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final busy = _state == _Reaction.sending;
    final sent = _state == _Reaction.sent;
    final post = widget.post;
    return PopScope(
      canPop: !busy,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MilestoneArt(friend: post.author, sent: sent),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(children: [
                  Text.rich(
                    TextSpan(children: [
                      TextSpan(
                        text: post.author.displayName,
                        style: TextStyle(color: palette.primary),
                      ),
                      TextSpan(
                          text:
                              ' ${post.value}\u00a0günlük seriyaya\u00a0çatdı!'),
                    ]),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontSize: AppFontSize.xl, fontWeight: FontWeight.w700, height: 1.3),
                  ),
                  if (_state == _Reaction.failed) ...[
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: Text('Təbrik göndərilmədi. Yenidən cəhd et.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: palette.error)),
                    ),
                  ],
                  const SizedBox(height: 26),
                  Semantics(
                    liveRegion: true,
                    child: TactileButton(
                      label: switch (_state) {
                        _Reaction.sending => 'GÖNDƏRİLİR…',
                        _Reaction.sent => 'TƏBRİK ETDİN',
                        _ => 'TƏBRİK ET',
                      },
                      height: 46,
                      fontSize: AppFontSize.md,
                      icon: sent ? Icons.check_rounded : null,
                      onPressed: busy || sent ? null : _celebrate,
                    ),
                  ),
                  const SizedBox(height: 4),
                  TactileButton(
                    label: 'BAĞLA',
                    variant: TactileButtonVariant.ghost,
                    height: 44,
                    fontSize: AppFontSize.md,
                    foregroundColor: palette.primary,
                    onPressed: busy ? null : () => Navigator.pop(context),
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MilestoneArt extends StatelessWidget {
  const _MilestoneArt({required this.friend, required this.sent});
  final SocialPerson friend;
  final bool sent;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: SizedBox(
        width: double.infinity,
        height: 244,
        child: Stack(alignment: Alignment.topCenter, children: [
          Positioned.fill(
            bottom: 48,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.iziOrange,
                    const Color(0xFFA84233),
                    context.palette.canvas,
                  ],
                  stops: const [0, .42, 1],
                ),
              ),
            ),
          ),
          if (sent && !reduce)
            Positioned.fill(
              child: ClipRect(
                child: Lottie.asset(
                  RewardMotion.celebration.path,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  repeat: false,
                ),
              ),
            ),
          Positioned(
            top: 5,
            child: Container(
              width: 36,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.black38,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: 280,
                height: 200,
                child: Stack(alignment: Alignment.center, children: [
                  for (final (x, y, size) in const [
                    (36.0, 62.0, 22.0),
                    (57.0, 45.0, 12.0),
                    (231.0, 130.0, 16.0),
                  ])
                    Positioned(
                      left: x,
                      top: y,
                      child: PhosphorIcon(PhosphorIconsFill.starFour,
                          color: AppColors.primaryLight, size: size),
                    ),
                  Positioned(
                    bottom: 6,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: reduce ? 1 : 0, end: 1),
                      duration: reduce
                          ? Duration.zero
                          : const Duration(milliseconds: 540),
                      curve: Curves.easeOutBack,
                      builder: (_, scale, child) => Transform.scale(
                        scale: scale,
                        alignment: Alignment.bottomCenter,
                        child: child,
                      ),
                      child: MemberAvatar(
                        userId: friend.userId,
                        initials: friend.initials,
                        avatar: friend.avatar,
                        photoFileId: friend.photoFileId,
                        fallbackColor: AppColors.primaryLight,
                        backdropScale: .8,
                        size: 158,
                        initialsWhileLoading: true,
                        animatedGaze: const Offset(.8, -.65),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 17,
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey(sent),
                      tween: Tween(
                          begin: reduce
                              ? 1
                              : sent
                                  ? .75
                                  : 0,
                          end: 1),
                      duration: reduce
                          ? Duration.zero
                          : const Duration(milliseconds: 720),
                      curve: const Interval(.38, 1, curve: Curves.easeOutBack),
                      builder: (_, scale, child) => Transform.scale(
                        scale: scale,
                        alignment: Alignment.bottomLeft,
                        child: child,
                      ),
                      child: const _FlameBubble(),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _FlameBubble extends StatelessWidget {
  const _FlameBubble();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 76,
      height: 75,
      child: Stack(children: [
        const Positioned(
          left: 0,
          bottom: 0,
          child: CircleAvatar(radius: 3, backgroundColor: Colors.white),
        ),
        Positioned(
          top: 0,
          right: 0,
          child: Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(32),
                topRight: Radius.circular(32),
                bottomRight: Radius.circular(32),
                bottomLeft: Radius.circular(10),
              ),
              boxShadow: [
                BoxShadow(color: Colors.black26, offset: Offset(0, 4))
              ],
            ),
            child: const Center(
              child: AppSvgIcon(AppIconAssets.streakFlame, size: 46),
            ),
          ),
        ),
      ]),
    );
  }
}
