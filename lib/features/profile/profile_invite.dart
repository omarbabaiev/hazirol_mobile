import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_icon_button.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_panel_skeletons.dart';
import 'package:flutter/services.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/data/api/api_extras_repository.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:qr/qr.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_share.dart';

String inviteLink(UserProfile user) =>
    Uri.https('hazirol.az', '/', {'ref': user.id}).toString();

String publicHandle(UserProfile user) {
  final handle = user.username.trim().replaceFirst(RegExp('^@'), '');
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        IziCloseHeader(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(widget.user.fullName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(height: 1.15, fontWeight: FontWeight.w700)),
            if (handle.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(handle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: palette.muted,
                      fontSize: 15,
                      fontWeight: FontWeight.w600)),
            ],
          ]),
        ),
        const SizedBox(height: 12),
        if (_loading) ...[
          IziInviteSkeleton(direction: direction),
        ] else if (_error != null) ...[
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
        ] else ...[
          _ProfileCode(link: link, user: widget.user),
          const SizedBox(height: 10),
          Text('HazırOl',
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  color: AppColors.iziOrange,
                  fontSize: 24,
                  height: 1.1,
                  fontWeight: FontWeight.w700)),
          if (ref != null) ...[
            const SizedBox(height: 6),
            Text(
              referralDetails(ref),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.palette.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Flex(direction: direction, mainAxisSize: MainAxisSize.min, children: [
            Flexible(
                fit: FlexFit.loose,
                child: Builder(
                    builder: (buttonContext) =>
                        _Action(PhosphorIconsBold.export, 'Paylaş', () async {
                          await showIziShare(buttonContext,
                              heading: 'Dəvəti paylaş',
                              title: 'HazırOl-da birlikdə hazırlaşaq!',
                              detail: handle.isEmpty ? null : handle,
                              art: inviteShareCode(link),
                              message:
                                  'HazırOl-da birlikdə hazırlaşaq! $link${handle.isEmpty ? "" : "\nMənim istifadəçi adım: $handle"}');
                        }))),
            const SizedBox(width: 8, height: 10),
            Flexible(
                fit: FlexFit.loose,
                child: _Action(PhosphorIconsBold.link, 'Kopyala', () async {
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
                      'Dəvət linki kopyalandı',
                      success: true,
                    );
                  }
                })),
          ]),
        ],
      ]),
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
  const _ProfileCode({required this.link, required this.user});

  final String link;
  final UserProfile user;

  @override
  Widget build(BuildContext context) {
    final code = QrImage(
        QrCode.fromData(data: link, errorCorrectLevel: QrErrorCorrectLevel.H));
    return Semantics(
      image: true,
      excludeSemantics: true,
      label: 'Dəvət linkini açmaq üçün QR kodu skan et',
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
                          userId: user.id,
                          initials: user.fullName.characters.first,
                          isCurrentUser: true,
                          avatar: user.avatar,
                          photoFileId: user.profilePhotoFileId,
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
