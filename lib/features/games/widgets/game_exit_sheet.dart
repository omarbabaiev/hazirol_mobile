import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/features/games/widgets/game_tier_blocks.dart';

/// Duolingo `XP Ramp Up`-inspired exit sheet with 3 dimmed stepped XP blocks,
/// blue `GERİ QAYIT` CTA, and red `ÇIX` link.
Future<bool> showGameExitSheet(
  BuildContext context, {
  required int levelNumber,
  required List<int> tierRewards,
  required int completedInTier,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0xAD000000),
    isScrollControlled: true,
    builder: (_) => _GameExitSheet(
      levelNumber: levelNumber,
      tierRewards: tierRewards,
      completedInTier: completedInTier,
    ),
  );
  return result == true;
}

class _GameExitSheet extends StatelessWidget {
  const _GameExitSheet({
    required this.levelNumber,
    required this.tierRewards,
    required this.completedInTier,
  });

  final int levelNumber;
  final List<int> tierRewards;
  final int completedInTier;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.canvas,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 16),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 5,
                decoration: BoxDecoration(
                  color: p.borderStrong,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: 210,
                child: GameSteppedXpBlocks(
                  rewards: tierRewards,
                  completedCount: completedInTier,
                  dimmed: true,
                  height: 76,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'İndi çıxsan, Səviyyə $levelNumber-i yenidən başlamalı olacaqsan!',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: p.ink,
                      fontSize: AppFontSize.lg,
                      fontWeight: FontWeight.w800,
                      height: 1.32,
                    ),
              ),
              const SizedBox(height: 24),
              TactileButton(
                label: 'GERİ QAYIT',
                backgroundColor: AppColors.info,
                foregroundColor: AppColors.darkBackground,
                shadowColor: const Color(0xFF0888C8),
                onPressed: () => Navigator.of(context).pop(false),
              ),
              const SizedBox(height: 6),
              TactileButton(
                variant: TactileButtonVariant.ghost,
                foregroundColor: p.error,
                label: 'ÇIX',
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
