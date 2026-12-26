import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:qr/qr.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:share_plus/share_plus.dart';

String publicHandle(UserProfile user) {
  final handle = user.username.trim().replaceFirst(RegExp('^@'), '');
  return handle.isEmpty || handle.contains('@') ? '' : '@$handle';
}

Future<void> showInvite(BuildContext context, UserProfile user) async {
  final auth = AppScope.of(context).authRepository;
  if (auth is! ApiAuthRepository) return;
  String link;
  int? diamonds;
  try {
    final result = await auth.client.get('/billing/referral', auth: true);
    link = result?['link'] as String? ?? '';
    if (link.isEmpty) throw StateError('Dəvət linki alınmadı');
    try {
      final wallet = await auth.client.get('/wallet', auth: true);
      diamonds = (wallet?['balance'] as num?)?.toInt();
    } catch (_) {}
  } catch (_) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Dəvət linki alınmadı. Yenidən yoxlayın.')));
    return;
  }
  if (!context.mounted) return;
  final handle = publicHandle(user);
  final code = QrImage(
      QrCode.fromData(data: link, errorCorrectLevel: QrErrorCorrectLevel.H));
  return showDialog<void>(
      context: context,
      builder: (context) => Dialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Row(children: [
                        const CloseButton(color: AppColors.lightText),
                        Expanded(
                            child: Text(user.fullName,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.lightText))),
                        const SizedBox(width: 48),
                      ]),
                      if (handle.isNotEmpty)
                        Text(handle,
                            style: const TextStyle(
                                color: AppColors.lightSecondaryText)),
                      AspectRatio(
                        aspectRatio: 1,
                        child: CustomPaint(
                            painter: _InviteCode(code),
                            child: Center(
                                child: FractionallySizedBox(
                                    widthFactor: .17,
                                    heightFactor: .17,
                                    child: DecoratedBox(
                                        decoration: BoxDecoration(
                                            color: AppColors.iziOrange,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                                color: Colors.white, width: 2)),
                                        child: Padding(
                                            padding: const EdgeInsets.all(4),
                                            child: Image.asset(
                                                'assets/images/izi_face.png')))))),
                      ),
                      const Text('HazırOl',
                          style: TextStyle(
                              color: AppColors.iziOrange,
                              fontSize: 26,
                              fontWeight: FontWeight.w900)),
                      const Text('Dostunu HazırOl-a dəvət et',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.lightText)),
                      if (diamonds != null) Text('Almaz balansı $diamonds', style: const TextStyle(color: AppColors.lightText)),
                      const SizedBox(height: 16),
                      Row(children: [
                        Expanded(
                            child: Builder(
                                builder: (buttonContext) =>
                                    _Action(Icons.ios_share_rounded, 'Paylaş',
                                        () async {
                                      final box = buttonContext
                                          .findRenderObject()! as RenderBox;
                                      try {
                                        await Share.share(
                                            'HazırOl-da birlikdə hazırlaşaq! $link${handle.isEmpty ? "" : "\nMənim istifadəçi adım: $handle"}',
                                            sharePositionOrigin:
                                                box.localToGlobal(Offset.zero) &
                                                    box.size);
                                      } on PlatformException {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(const SnackBar(
                                                  content: Text(
                                                      'Paylaşmaq alınmadı. Linki kopyala.')));
                                        }
                                      }
                                    }))),
                        Expanded(
                            child: _Action(Icons.link_rounded, 'Kopyala',
                                () async {
                          await Clipboard.setData(
                              ClipboardData(text: link));
                          if (!context.mounted) return;
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Dəvət linki kopyalandı')));
                        })),
                      ]),
                    ]))),
          ));
}

class _Action extends StatelessWidget {
  const _Action(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(foregroundColor: AppColors.lightText),
      child: Column(children: [Icon(icon, size: 28), Text(label)]));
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
