import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';

class DailyShopBanner extends StatelessWidget {
  const DailyShopBanner({
    super.key,
    required this.claimed,
    required this.amount,
    required this.onOpen,
    required this.onEarn,
  });

  final bool claimed;
  final int? amount;
  final VoidCallback onOpen;
  final VoidCallback? onEarn;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final action = claimed ? onEarn : onOpen;
    return GestureDetector(
        excludeFromSemantics: true,
        onTap: action,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              colors: [Color(0xff064bad), Color(0xff045ea8), Color(0xff056fc0)],
              stops: [0, .58, 1],
            ),
            boxShadow: const [
              BoxShadow(color: Color(0xff074c9c), offset: Offset(0, 4))
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: LayoutBuilder(builder: (context, size) {
              final stacked =
                  size.maxWidth < MediaQuery.textScalerOf(context).scale(280);
              final width = (size.maxWidth * .43).clamp(110.0, 180.0);
              final art = SizedBox(
                width: width,
                height: width,
                child: FittedBox(
                    child: Stack(clipBehavior: Clip.none, children: [
                  SizedBox.square(
                      dimension: 150,
                      child: Image.asset(
                        claimed
                            ? 'assets/images/izi_map_star.png'
                            : 'assets/images/izi_map_wave.png',
                        excludeFromSemantics: true,
                      )),
                  if (!claimed)
                    const Positioned(
                        bottom: -2,
                        left: -6,
                        child:
                            AppSvgIcon(AppIconAssets.iziDailyChest, size: 73)),
                  const Positioned(
                      top: 13,
                      left: 0,
                      child: AppSvgIcon(AppIconAssets.starFilled, size: 20)),
                  const Positioned(
                      top: 46,
                      right: 7,
                      child: AppSvgIcon(AppIconAssets.diamond, size: 22)),
                ])),
              );
              return CustomPaint(
                painter: _Rays(stacked
                    ? Offset(size.maxWidth / 2, width / 2)
                    : Offset(size.maxWidth - width / 2 - 6, 78)),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                      16, stacked ? 8 : 16, stacked ? 16 : 6, 16),
                  child: Row(children: [
                    Expanded(
                        child: Column(
                      crossAxisAlignment: stacked
                          ? CrossAxisAlignment.center
                          : CrossAxisAlignment.start,
                      children: [
                        if (stacked) art,
                        Text(claimed ? 'Sandıq açıldı!' : 'Gündəlik sandıq',
                            textAlign:
                                stacked ? TextAlign.center : TextAlign.start,
                            style: text.titleLarge?.copyWith(
                                fontSize: 20,
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                height: 1.16)),
                        const SizedBox(height: 6),
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          AppSvgIcon(
                              claimed
                                  ? AppIconAssets.statusCorrect
                                  : AppIconAssets.diamond,
                              size: 23),
                          const SizedBox(width: 5),
                          Flexible(
                              child: Text(
                                  claimed
                                      ? 'Sabah yenə gəl'
                                      : amount == null
                                          ? 'Günün mükafatı'
                                          : '+$amount almaz',
                                  style: text.titleMedium?.copyWith(
                                      color: Colors.white,
                                      height: 1.2,
                                      fontWeight: FontWeight.w600))),
                        ]),
                        if (action != null) ...[
                          const SizedBox(height: 14),
                          TactileButton(
                              label: claimed ? 'Almaz qazan' : 'Sandığı aç',
                              onPressed: action,
                              height: 48,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 8, horizontal: 24),
                              isExpanded: false,
                              backgroundColor: Colors.white,
                              shadowColor: const Color(0xffb4dffd),
                              foregroundColor: const Color(0xff05549f)),
                        ],
                      ],
                    )),
                    if (!stacked) art,
                  ]),
                ),
              );
            }),
          ),
        ));
  }
}

class _Rays extends CustomPainter {
  const _Rays(this.center);
  final Offset center;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0x48ffffff), Color(0x00ffffff)],
      ).createShader(Rect.fromCircle(center: center, radius: 195));
    for (int i = 0; i < 12; i++) {
      canvas.drawArc(Rect.fromCircle(center: center, radius: 195),
          i * math.pi / 6, .21, true, paint);
    }
  }

  @override
  bool shouldRepaint(_Rays oldDelegate) => center != oldDelegate.center;
}

class PlusShopBanner extends StatelessWidget {
  const PlusShopBanner({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xff086d76), Color(0xff243b91), Color(0xff632797)]),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Row(children: [
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('İzi Plus',
                      style: text.headlineSmall?.copyWith(
                          color: Colors.white, fontWeight: FontWeight.w600)),
                  Text('Tezliklə',
                      style: text.titleMedium
                          ?.copyWith(color: const Color(0xff92ffdf))),
                  const SizedBox(height: 6),
                  Text('Limitsiz məşq və əlavə izahlar',
                      style: text.bodyLarge
                          ?.copyWith(color: Colors.white, height: 1.25)),
                ])),
            Image.asset('assets/images/mascot_fox_celebrate.png',
                width:
                    MediaQuery.textScalerOf(context).scale(16) > 22 ? 72 : 110,
                excludeFromSemantics: true),
          ]),
          const SizedBox(height: 14),
          TactileButton(
              label: 'Üstünlüklərə bax',
              height: 48,
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xff172056),
              shadowColor: const Color(0xffcbc5ef),
              onPressed: onTap),
        ]),
      ),
    );
  }
}
