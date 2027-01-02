import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import 'package:hazirol_mobile/core/design_system/widgets/izi_tab_title.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';

import 'diamond_art.dart';

class ShopHeader extends StatelessWidget {
  const ShopHeader(this.title,
      {super.key,
      this.onClose,
      this.enabled = true,
      this.tooltip = 'Bağla',
      this.actions = const [],
      this.showClose = true});
  final String title, tooltip;
  final VoidCallback? onClose;
  final bool enabled, showClose;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (showClose)
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: IziCloseButton(
                  color: context.palette.muted,
                  enabled: enabled,
                  tooltip: tooltip,
                  onPressed: onClose),
            ),
          Expanded(
            child: showClose
                ? Semantics(
                    header: true,
                    child: Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.xl),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            title,
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(height: 1.0),
                          ),
                        ),
                      ),
                    ),
                  )
                : IziTabTitle(title, scaleDown: true),
          ),
          ...actions,
        ],
      );
}

/// The mascot sits on the action button, or on the bottom edge in the wallet.
class ShopBanner extends StatelessWidget {
  const ShopBanner({
    super.key,
    required this.title,
    this.value,
    this.action,
    this.detail,
    this.prize,
    this.celebrating = false,
    this.height,
  });

  final String title;
  final Widget? value, action, detail, prize;
  final bool celebrating;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: CustomPaint(
        painter: const DiamondSky(0, focus: Alignment(.58, -.4)),
        child: Container(
          height: height,
          padding: EdgeInsets.fromLTRB(
              16, height == null ? 16 : 0, 16, action == null ? 0 : 16),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF073B79), Color(0xEA064890), Color(0x00064890)],
              stops: [0, .32, .7],
            ),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            LayoutBuilder(builder: (context, constraints) {
              final width = constraints.maxWidth;
              final showFox =
                  width >= MediaQuery.textScalerOf(context).scale(234);
              final size = (width * .46)
                  .clamp(0.0, height == null ? 146.0 : height! * 1.12);
              final summary = Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: showFox
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  Text(title,
                      textAlign: showFox ? TextAlign.start : TextAlign.center,
                      style: text.titleMedium
                          ?.copyWith(color: const Color(0xffc7eeff))),
                  if (value != null) ...[
                    const SizedBox(height: 6),
                    FittedBox(fit: BoxFit.scaleDown, child: value!),
                  ],
                  if (detail != null) ...[
                    const SizedBox(height: 5),
                    DefaultTextStyle.merge(
                      textAlign: showFox ? TextAlign.start : TextAlign.center,
                      child: detail!,
                    ),
                  ],
                ],
              );
              return Stack(children: [
                if (showFox)
                  Positioned(
                    bottom: -size * .24,
                    right: -4,
                    width: size,
                    height: size,
                    child: Stack(clipBehavior: Clip.none, children: [
                      Image.asset(
                        celebrating
                            ? 'assets/images/izi_map_star.png'
                            : 'assets/images/izi_map_wave.png',
                        excludeFromSemantics: true,
                      ),
                      if (!celebrating && prize == null)
                        Positioned(
                          top: size * .24,
                          left: -size * .065,
                          child: Transform.rotate(
                              angle: -.3,
                              child: AppSvgIcon(AppIconAssets.diamond,
                                  size: size * .25)),
                        ),
                      if (prize != null)
                        Positioned(
                          left: -size * .08,
                          bottom: size * .215,
                          width: size * .42,
                          height: size * .35,
                          child: FittedBox(child: prize!),
                        ),
                    ]),
                  ),
                Container(
                  height: height,
                  alignment: showFox ? Alignment.centerLeft : Alignment.center,
                  constraints:
                      BoxConstraints(minHeight: showFox ? size * .76 : 0),
                  padding: EdgeInsets.fromLTRB(
                      6, 6, showFox ? size + 4 : 6, height == null ? 14 : 6),
                  child: height == null
                      ? summary
                      : FittedBox(fit: BoxFit.scaleDown, child: summary),
                ),
              ]);
            }),
            if (action != null) action!,
          ]),
        ),
      ),
    );
  }
}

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
    final action = claimed ? onEarn : onOpen;
    return GestureDetector(
      excludeFromSemantics: true,
      onTap: action,
      child: ShopBanner(
        title: claimed ? 'Sandıq açıldı!' : 'Gündəlik sandıq',
        celebrating: claimed,
        prize: claimed
            ? null
            : const AppSvgIcon(AppIconAssets.iziDailyChest, size: 64),
        value: Row(mainAxisSize: MainAxisSize.min, children: [
          AppSvgIcon(
              claimed ? AppIconAssets.statusCorrect : AppIconAssets.diamond,
              size: 26),
          const SizedBox(width: 6),
          Text(
              claimed
                  ? 'Sabah yenə gəl'
                  : amount == null
                      ? 'Günün mükafatı'
                      : '+$amount almaz',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  )),
        ]),
        action: action == null
            ? null
            : TactileButton(
                label: claimed ? 'Almaz qazan' : 'Sandığı aç',
                icon: claimed
                    ? PhosphorIconsBold.gift
                    : PhosphorIconsBold.lockOpen,
                onPressed: action,
              ),
      ),
    );
  }
}

class ShopSection extends StatelessWidget {
  const ShopSection(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
          child: Row(children: [
            Expanded(
                child: Text(
              title,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: AppFontSize.sm,
                    letterSpacing: .8,
                    fontWeight: FontWeight.w500,
                    color: context.palette.muted,
                  ),
            )),
            if (trailing != null) trailing!,
          ]),
        ),
      );
}

class ShopGroup extends StatelessWidget {
  const ShopGroup({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
        color: context.palette.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: context.palette.border, width: 1.5),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(children: [
            for (final (index, item) in children.indexed) ...[
              if (index > 0)
                Divider(
                    height: 1.5,
                    thickness: 1.5,
                    indent: 72,
                    endIndent: 14,
                    color: context.palette.border),
              item,
            ],
          ]),
        ),
      );
}
