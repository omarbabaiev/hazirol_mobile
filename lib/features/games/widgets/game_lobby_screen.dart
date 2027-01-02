import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/features/energy/energy_art.dart';
import 'package:hazirol_mobile/features/energy/energy_screen.dart';
import 'package:hazirol_mobile/features/games/widgets/game_tier_blocks.dart';

/// Shared Duolingo `XP Ramp Up`-inspired lobby screen body with:
/// - Close button, title, live energy badge
/// - Mascot/emblem + golden XP headline
/// - Stacked 3-level cards with 3 stepped rising blocks
/// - White bottom CTA (`BAŞLA · ⚡ N`) hiding energy chip when resuming
class GameLobbyScaffold extends StatelessWidget {
  const GameLobbyScaffold({
    super.key,
    required this.title,
    required this.backgroundColor,
    required this.accentDarkColor,
    required this.ctaTextColor,
    required this.ctaShadowColor,
    required this.emblem,
    required this.maxXp,
    required this.tierRewards,
    required this.activeTierIndex,
    required this.activeStepInTier,
    required this.energyCost,
    required this.showEnergyChip,
    required this.ctaLabel,
    required this.busy,
    required this.finished,
    required this.earnedXp,
    required this.onStart,
    required this.onClose,
    this.subtitle,
  });

  final String title;
  final Color backgroundColor;
  final Color accentDarkColor;
  final Color ctaTextColor;
  final Color ctaShadowColor;
  final Widget emblem;
  final int maxXp;
  final List<List<int>> tierRewards;
  final int activeTierIndex;
  final int activeStepInTier;
  final int energyCost;
  final bool showEnergyChip;
  final String ctaLabel;
  final bool busy;
  final bool finished;
  final int earnedXp;
  final VoidCallback? onStart;
  final VoidCallback onClose;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final energy = AppScope.of(context).energy;
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        leading: CloseButton(onPressed: onClose),
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        centerTitle: true,
        actions: [
          Center(
            child: ListenableBuilder(
              listenable: energy,
              builder: (_, __) {
                final s = energy.state;
                return EnergyTopBarBadge(
                  buttonKey: const Key('game_lobby_energy'),
                  current: s.current,
                  max: s.max,
                  showDot: false,
                  countColor: Colors.white,
                  onTap: () => showEnergyScreen(context),
                );
              },
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      const SizedBox(height: 6),
                      emblem,
                      const SizedBox(height: 16),
                      Text.rich(
                        TextSpan(
                          children: finished
                              ? [
                                  const TextSpan(text: 'Təbriklər!\n'),
                                  TextSpan(
                                    text: '$earnedXp XP',
                                    style: const TextStyle(
                                      color: Color(0xFFFFEB89),
                                    ),
                                  ),
                                  const TextSpan(text: ' topladın!'),
                                ]
                              : [
                                  TextSpan(
                                    text: '$maxXp XP',
                                    style: const TextStyle(
                                      color: Color(0xFFFFEB89),
                                    ),
                                  ),
                                  const TextSpan(
                                    text: '-yə qədər qazan və reytinqdə yüksəl!',
                                  ),
                                ],
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: AppFontSize.xl,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1.24,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          subtitle!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: AppFontSize.sm,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      for (var i = 0; i < tierRewards.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        GameTierCard(
                          tierNumber: i + 1,
                          rewards: tierRewards[i],
                          isActive: !finished && i == activeTierIndex,
                          isCompleted: finished || i < activeTierIndex,
                          activeStepInTier:
                              i == activeTierIndex ? activeStepInTier : 0,
                          locked: !finished && i > activeTierIndex,
                          surfaceColor: accentDarkColor,
                          accentLabelColor: ctaTextColor,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ListenableBuilder(
                listenable: energy,
                builder: (_, __) {
                  final unlimited = energy.state.unlimited;
                  return TactileButton(
                    label: busy ? 'Gözlə...' : ctaLabel,
                    trailing: showEnergyChip && !busy
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              EnergyBatteryIcon(
                                fraction: 1,
                                width: 22,
                                height: 15,
                                fillColor: ctaTextColor,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                unlimited ? 'PRO' : '$energyCost',
                                semanticsLabel:
                                    unlimited ? 'Limitsiz enerji' : '$energyCost enerji',
                                style: TextStyle(
                                  color: ctaTextColor,
                                  fontSize: AppFontSize.md,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          )
                        : busy
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: ctaTextColor,
                                ),
                              )
                            : null,
                    backgroundColor: Colors.white,
                    foregroundColor: ctaTextColor,
                    shadowColor: ctaShadowColor,
                    fontSize: AppFontSize.sm,
                    onPressed: busy ? null : onStart,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
