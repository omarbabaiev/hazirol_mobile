import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:flutter/services.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/data/api/api_extras_repository.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:qr/qr.dart';
import 'package:share_plus/share_plus.dart';

String inviteLink(UserProfile user) =>
    Uri.https('hazirol.az', '/', {'ref': user.id}).toString();

String publicHandle(UserProfile user) {
  final handle = user.username.trim().replaceFirst(RegExp('^@'), '');
  return handle.isEmpty || handle.contains('@') ? '' : '@$handle';
}

Future<void> showInvite(BuildContext context, UserProfile user) {
  final extras = AppScope.maybeOf(context)?.extrasRepository;
  final fallbackLink = inviteLink(user);
  final handle = publicHandle(user);
  return showIziPanel<void>(
    context,
    (context) => _InvitePanel(
      user: user,
      handle: handle,
      fallbackLink: fallbackLink,
      extras: extras,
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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final extras = widget.extras;
    if (extras == null) return;
    try {
      final info = await extras.fetchReferral();
      if (mounted && info != null) setState(() => _referral = info);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final link = (_referral?.link.isNotEmpty ?? false)
        ? _referral!.link
        : widget.fallbackLink;
    final code = QrImage(
      QrCode.fromData(data: link, errorCorrectLevel: QrErrorCorrectLevel.H),
    );
    final handle = widget.handle;
    final ref = _referral;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        IziCloseHeader(
          child: Text(widget.user.fullName,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w500,
                  color: context.palette.ink)),
        ),
        if (handle.isNotEmpty)
          Text(handle, style: TextStyle(color: context.palette.muted)),
        AspectRatio(
          aspectRatio: 1,
          child: ColoredBox(
              color: Colors.white,
              child: CustomPaint(
                  painter: _InviteCode(code),
                  child: Center(
                      child: FractionallySizedBox(
                          widthFactor: .17,
                          heightFactor: .17,
                          child: DecoratedBox(
                              decoration: BoxDecoration(
                                  color: AppColors.iziOrange,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: Colors.white, width: 2)),
                              child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Image.asset(
                                      'assets/images/izi_face.png'))))))),
        ),
        Text('İzi',
            style: TextStyle(
                color: context.palette.brightness == Brightness.dark
                    ? AppColors.iziOrange
                    : const Color(0xFF9C4900),
                fontSize: 26,
                fontWeight: FontWeight.w500)),
        Text('Dəvət linkini açmaq üçün QR kodu skan et',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.palette.ink)),
        if (ref != null && ref.code.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            'Kod: ${ref.code}${ref.rewardDiamonds > 0 ? ' · +${ref.rewardDiamonds} almaz' : ''}',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.palette.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 16),
        Flex(
            direction: MediaQuery.textScalerOf(context).scale(16) > 19 ||
                    MediaQuery.sizeOf(context).width < 360
                ? Axis.vertical
                : Axis.horizontal,
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                  fit: FlexFit.loose,
                  child: Builder(
                      builder: (buttonContext) => _Action(
                              Icons.ios_share_rounded, 'Paylaş', () async {
                            final box =
                                buttonContext.findRenderObject()! as RenderBox;
                            try {
                              await Share.share(
                                  'İzi-də birlikdə hazırlaşaq! $link${handle.isEmpty ? "" : "\nMənim istifadəçi adım: $handle"}',
                                  sharePositionOrigin:
                                      box.localToGlobal(Offset.zero) &
                                          box.size);
                            } catch (_) {
                              if (context.mounted) {
                                showIziNotice(context,
                                    'Paylaşmaq alınmadı. Linki kopyala.');
                              }
                            }
                          }))),
              const SizedBox(width: 8, height: 10),
              Flexible(
                  fit: FlexFit.loose,
                  child: _Action(Icons.link_rounded, 'Kopyala', () async {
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
  Widget build(BuildContext context) => TactileButton(
      label: label,
      onPressed: onTap,
      icon: icon,
      variant: icon == Icons.link_rounded
          ? TactileButtonVariant.neutral
          : TactileButtonVariant.primary);
}

class _InviteCode extends CustomPainter {
  const _InviteCode(this.code);
  final QrImage code;
  @override
  void paint(Canvas canvas, Size size) {
    // Keep the four-module quiet zone clear on every side.
    final unit = size.shortestSide / (code.moduleCount + 8);
    final ink = Paint()
      ..color = AppColors.darkBackground
      ..isAntiAlias = false;
    for (var row = 0; row < code.moduleCount; row++) {
      for (var col = 0; col < code.moduleCount; col++) {
        if (code.isDark(row, col)) {
          canvas.drawRect(
              Rect.fromLTWH((col + 4) * unit, (row + 4) * unit, unit, unit),
              ink);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_InviteCode oldDelegate) => oldDelegate.code != code;
}
