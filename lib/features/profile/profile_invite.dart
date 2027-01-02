import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_icon_button.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_style.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_panel_skeletons.dart';
import 'package:flutter/services.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/data/api/api_extras_repository.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:qr/qr.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_share.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

String inviteLink(UserProfile user) =>
    Uri.https('hazirol.az', '/', {'ref': user.id}).toString();

String publicShareLink(String id, String username, PublicUserProfile? profile) {
  final path = profile?.sharePath?.trim();
  if (path != null && path.isNotEmpty) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    return Uri.https('hazirol.az', path.startsWith('/') ? path : '/$path')
        .toString();
  }
  final handle =
      _publicHandle(profile?.username ?? username).replaceFirst('@', '');
  if (handle.isNotEmpty) {
    return Uri.https('hazirol.az', '/u/$handle').toString();
  }
  return Uri.https('hazirol.az', '/', {'user': id}).toString();
}

/// Parses a HazırOl profile deep link (`https://hazirol.az/u/<username>` or
/// `https://hazirol.az/?user=<uuid>`) into either a username or userId target.
({String? username, String? userId})? parseProfileDeepLink(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final uri = Uri.tryParse(raw);
  if (uri == null) return null;
  if (uri.hasAuthority &&
      (uri.scheme != 'https' || uri.host != 'hazirol.az')) {
    return null;
  }
  final parts = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (parts.length == 2 && parts.first == 'u') {
    final handle = parts.last.trim().replaceFirst(RegExp('^@'), '');
    if (RegExp(r'^[A-Za-z0-9_.]{3,30}$').hasMatch(handle)) {
      return (username: handle, userId: null);
    }
    return null;
  }
  final userId = uri.queryParameters['user']?.trim();
  if (parts.isEmpty &&
      userId != null &&
      RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(userId)) {
    return (username: null, userId: userId);
  }
  return null;
}

String publicHandle(UserProfile user) => _publicHandle(user.username);

String _publicHandle(String username) {
  final handle = username.trim().replaceFirst(RegExp('^@'), '');
  return handle.isEmpty || handle.contains('@') ? '' : '@$handle';
}

String referralDetails(ReferralInfo info) {
  final remaining = info.rewardsRemaining;
  final tests = info.requiredTests;
  final stats = [
    if (info.invited != null) 'Dəvət edilənlər: ${info.invited}',
    if (info.rewarded != null) 'Mükafat qazandıranlar: ${info.rewarded}',
  ];
  return [
    if (info.code.isNotEmpty) 'Kod: ${info.code}',
    if (remaining != null && remaining <= 0)
      'Dəvət mükafatı limiti bitib.'
    else ...[
      if (tests != null && tests > 0)
        'Dəvət etdiyin dostun $tests test tamamlamalıdır.',
      if (remaining != null &&
          tests != null &&
          tests >= 0 &&
          info.rewardDiamonds > 0)
        'Uyğun dəvətə ${info.rewardDiamonds} almaz',
      if (remaining != null) 'Qalan mükafat sayı: $remaining',
    ],
    if (stats.isNotEmpty) stats.join(' · '),
  ].join('\n');
}

Future<void> showInvite(BuildContext context, UserProfile user) {
  final scope = AppScope.maybeOf(context);
  final fallbackLink = inviteLink(user);
  final handle = publicHandle(user);
  return showIziPanel<void>(
    context,
    (context) => _InvitePanel(
      user: user,
      handle: handle,
      fallbackLink: fallbackLink,
      extras: scope?.extrasRepository,
    ),
  );
}

class _InvitePanel extends StatefulWidget {
  const _InvitePanel({
    required this.user,
    required this.handle,
    required this.fallbackLink,
    this.extras,
  });

  final UserProfile user;
  final String handle;
  final String fallbackLink;
  final ApiExtrasRepository? extras;

  @override
  State<_InvitePanel> createState() => _InvitePanelState();
}

class _InvitePanelState extends State<_InvitePanel> {
  ReferralInfo? _referral;
  late bool _loading = widget.extras != null;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final extras = widget.extras;
    if (extras == null) return;
    if (mounted && (!_loading || _error != null)) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final info = await extras.fetchReferral();
      if (info == null || info.link.isEmpty) {
        throw StateError('Dəvət linki alınmadı');
      }
      if (!mounted) return;
      setState(() {
        _referral = info;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Dəvət linki alınmadı. Yenidən yoxlayın.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final handle = widget.handle;
    final ref = _referral;
    final link =
        (ref?.link.isNotEmpty ?? false) ? ref!.link : widget.fallbackLink;
    final palette = context.palette;
    final direction = MediaQuery.textScalerOf(context).scale(15) > 24
        ? Axis.vertical
        : Axis.horizontal;
    if (_loading) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _CodePanelHeader(
              title: widget.user.fullName,
              handle: handle,
            ),
            const SizedBox(height: 12),
            IziInviteSkeleton(direction: direction),
          ],
        ),
      );
    }
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _CodePanelHeader(
              title: widget.user.fullName,
              handle: handle,
            ),
            const SizedBox(height: 12),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: palette.ink),
            ),
            const SizedBox(height: 16),
            TactileButton(
              label: 'Yenidən yoxla',
              icon: Icons.refresh_rounded,
              onPressed: _load,
            ),
          ],
        ),
      );
    }
    return IziProfileCodePanel(
      userId: widget.user.id,
      displayName: widget.user.fullName,
      handle: handle,
      link: link,
      avatar: widget.user.avatar,
      photoFileId: widget.user.profilePhotoFileId,
      isCurrentUser: true,
      subtitle: ref == null ? null : referralDetails(ref),
      shareHeading: 'Dəvəti paylaş',
      shareTitle: 'HazırOl-da birlikdə hazırlaşaq!',
      shareMessage:
          'HazırOl-da birlikdə hazırlaşaq! $link${handle.isEmpty ? "" : "\nMənim istifadəçi adım: $handle"}',
      copiedMessage: 'Dəvət linki kopyalandı',
    );
  }
}

class _CodePanelHeader extends StatelessWidget {
  const _CodePanelHeader({required this.title, required this.handle});
  final String title;
  final String handle;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return IziCloseHeader(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(height: 1.15, fontWeight: FontWeight.w700),
          ),
          if (handle.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              handle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.muted,
                fontSize: AppFontSize.md,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Canonical İzi-style QR / link sharing panel shared by invites and profile links.
class IziProfileCodePanel extends StatelessWidget {
  const IziProfileCodePanel({
    super.key,
    required this.userId,
    required this.displayName,
    required this.handle,
    required this.link,
    required this.shareHeading,
    required this.shareTitle,
    required this.shareMessage,
    required this.copiedMessage,
    this.avatar,
    this.photoFileId,
    this.isCurrentUser = false,
    this.profile = false,
    this.subtitle,
  });

  final String userId;
  final String displayName;
  final String handle;
  final String link;
  final String shareHeading;
  final String shareTitle;
  final String shareMessage;
  final String copiedMessage;
  final AvatarStyle? avatar;
  final String? photoFileId;
  final bool isCurrentUser;
  final bool profile;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final direction = MediaQuery.textScalerOf(context).scale(15) > 24
        ? Axis.vertical
        : Axis.horizontal;
    final initials =
        displayName.trim().isEmpty ? '?' : displayName.trim().characters.first;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _CodePanelHeader(title: displayName, handle: handle),
          const SizedBox(height: 12),
          _ProfileCode(
            link: link,
            userId: userId,
            initials: initials,
            isCurrentUser: isCurrentUser,
            avatar: avatar,
            photoFileId: photoFileId,
            profile: profile,
          ),
          const SizedBox(height: 10),
          Text(
            'HazırOl',
            style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  color: AppColors.iziOrange,
                  fontSize: AppFontSize.xl,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.palette.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Flex(
            direction: direction,
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                fit: FlexFit.loose,
                child: Builder(
                  builder: (buttonContext) => _Action(
                    PhosphorIconsBold.export,
                    'Paylaş',
                    () => showIziShare(
                      buttonContext,
                      heading: shareHeading,
                      title: shareTitle,
                      detail: handle.isEmpty ? null : handle,
                      art: inviteShareCode(link),
                      message: shareMessage,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8, height: 10),
              Flexible(
                fit: FlexFit.loose,
                child: _Action(
                  PhosphorIconsBold.link,
                  'Kopyala',
                  () async {
                    final overlayContext =
                        Navigator.of(context, rootNavigator: true)
                            .overlay
                            ?.context;
                    try {
                      await Clipboard.setData(ClipboardData(text: link));
                    } catch (_) {
                      if (context.mounted) {
                        showIziNotice(context, 'Linki kopyalamaq alınmadı.');
                      }
                      return;
                    }
                    if (!context.mounted) return;
                    Navigator.pop(context);
                    if (overlayContext != null && overlayContext.mounted) {
                      showIziNotice(
                        overlayContext,
                        copiedMessage,
                        success: true,
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TactileIconButton(
            icon: icon,
            tooltip: label,
            onPressed: onTap,
            size: 60,
            iconSize: 28,
            borderRadius: 16,
            backgroundColor: context.palette.surfaceElevated,
          ),
          ExcludeSemantics(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 2),
                child: Text(label,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: context.palette.muted,
                        fontWeight: FontWeight.w600)),
              ),
            ),
          ),
        ]),
      );
}

class _ProfileCode extends StatelessWidget {
  const _ProfileCode({
    required this.link,
    required this.userId,
    required this.initials,
    this.isCurrentUser = false,
    this.avatar,
    this.photoFileId,
    this.profile = false,
  });

  final bool profile;
  final String link;
  final String userId;
  final String initials;
  final bool isCurrentUser;
  final AvatarStyle? avatar;
  final String? photoFileId;

  @override
  Widget build(BuildContext context) {
    final code = QrImage(
        QrCode.fromData(data: link, errorCorrectLevel: QrErrorCorrectLevel.H));
    return Semantics(
      image: true,
      excludeSemantics: true,
      label: profile
          ? 'Profili açmaq üçün QR kodu skan et'
          : 'Dəvət linkini açmaq üçün QR kodu skan et',
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300),
        child: AspectRatio(
          aspectRatio: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: CustomPaint(
              painter: _InviteCode(code, dotted: true),
              child: Center(
                child: FractionallySizedBox(
                  widthFactor: .24,
                  heightFactor: .24,
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: FittedBox(
                        child: MemberAvatar(
                          userId: userId,
                          initials: initials,
                          isCurrentUser: isCurrentUser,
                          avatar: avatar,
                          photoFileId: photoFileId,
                          initialsWhileLoading: true,
                          fallbackColor: AppColors.primaryLight,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget inviteShareCode(String link) => CustomPaint(
      size: const Size.square(156),
      painter: _InviteCode(QrImage(QrCode.fromData(
          data: link, errorCorrectLevel: QrErrorCorrectLevel.H))),
    );

class _InviteCode extends CustomPainter {
  const _InviteCode(this.code, {this.dotted = false});
  final QrImage code;
  final bool dotted;
  @override
  void paint(Canvas canvas, Size size) {
    // Keep the four-module quiet zone clear on every side.
    final unit = size.shortestSide / (code.moduleCount + 8);
    final ink = Paint()
      ..color = AppColors.darkBackground
      ..isAntiAlias = dotted;
    final far = code.moduleCount - 7;
    if (dotted) {
      // Keep the three finder patterns solid at the standard 7:5:3 sizes.
      for (final (x, y) in [(0, 0), (far, 0), (0, far)]) {
        final bounds =
            Rect.fromLTWH((x + 4) * unit, (y + 4) * unit, 7 * unit, 7 * unit);
        final outer =
            RRect.fromRectAndRadius(bounds, Radius.circular(2 * unit));
        canvas.drawDRRect(outer, outer.deflate(unit), ink);
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                bounds.deflate(2 * unit), Radius.circular(.65 * unit)),
            ink);
      }
    }
    for (var row = 0; row < code.moduleCount; row++) {
      for (var col = 0; col < code.moduleCount; col++) {
        if (!code.isDark(row, col)) continue;
        if (dotted) {
          if ((row < 7 && (col < 7 || col >= far)) || (col < 7 && row >= far)) {
            continue;
          }
          canvas.drawCircle(
              Offset((col + 4.5) * unit, (row + 4.5) * unit), unit * .49, ink);
        } else {
          canvas.drawRect(
              Rect.fromLTWH((col + 4) * unit, (row + 4) * unit, unit, unit),
              ink);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_InviteCode oldDelegate) =>
      oldDelegate.code != code || oldDelegate.dotted != dotted;
}

Future<void> showProfileLink(
    BuildContext context, UserProfile user, ApiSocialRepository? social) async {
  if (social != null) {
    try {
      final config = await social.getSocialConfig();
      if (!config.publicProfileQrEnabled) {
        if (context.mounted) {
          showIziNotice(context, 'Profil QR kodu müvəqqəti deaktiv edilib.');
        }
        return;
      }
    } catch (_) {
      // Fall back to showing the local profile link when offline.
    }
  }
  if (!context.mounted) return;
  Future<PublicUserProfile?> loadProfile() async {
    try {
      return await social?.getPublicProfile(user.id);
    } catch (_) {
      // The same username/id fallback as the public profile works offline.
      return null;
    }
  }

  final profile = loadProfile();
  final handle = publicHandle(user);
  return showIziPanel<void>(
    context,
    (context) => FutureBuilder<PublicUserProfile?>(
      future: profile,
      builder: (context, snapshot) {
        final direction = MediaQuery.textScalerOf(context).scale(15) > 24
            ? Axis.vertical
            : Axis.horizontal;
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _CodePanelHeader(title: user.fullName, handle: handle),
                const SizedBox(height: 12),
                IziInviteSkeleton(direction: direction),
              ],
            ),
          );
        }
        final link = publicShareLink(user.id, user.username, snapshot.data);
        return IziProfileCodePanel(
          userId: user.id,
          displayName: user.fullName,
          handle: handle,
          link: link,
          avatar: user.avatar,
          photoFileId: user.profilePhotoFileId,
          isCurrentUser: true,
          profile: true,
          shareHeading: 'Profili paylaş',
          shareTitle: user.fullName,
          shareMessage: link,
          copiedMessage: 'Profil linki kopyalandı',
        );
      },
    ),
  );
}
