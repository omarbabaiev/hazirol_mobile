import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/features/games/widgets/game_timer_badge.dart';

/// Duolingo `XP Ramp Up` intro screen (`frame_06–10`):
/// Holds the circular pie-wedge timer paused at full until the user taps `DAVAM ET`.
class GameIntroScreen extends StatelessWidget {
  const GameIntroScreen({
    super.key,
    required this.timeLimit,
    required this.accentColor,
    required this.speechText,
    required this.onContinue,
    required this.onClose,
    this.progressValue = 0,
    this.ctaLabel = 'DAVAM ET',
  });

  final Duration timeLimit;
  final Color accentColor;
  final String speechText;
  final VoidCallback onContinue;
  final VoidCallback onClose;
  final double progressValue;
  final String ctaLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
          child: Column(
            children: [
              Row(
                children: [
                  CloseButton(onPressed: onClose, color: p.muted),
                  Expanded(
                    child: ChunkyProgressBar(
                      value: progressValue,
                      height: 14,
                      color: accentColor,
                      trackColor: p.border,
                      animate: false,
                    ),
                  ),
                  const SizedBox(width: 12),
                  GameTimerBadge(
                    remaining: timeLimit,
                    total: timeLimit,
                    accentColor: accentColor,
                    textColor: p.ink,
                  ),
                ],
              ),
              Expanded(
                child: Center(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: reduced ? 1 : 0, end: 1),
                    duration: reduced
                        ? Duration.zero
                        : const Duration(milliseconds: 420),
                    curve: Curves.easeOutBack,
                    builder: (_, t, child) => Transform.translate(
                      offset: Offset(-36 * (1 - t), 0),
                      child: Opacity(opacity: t.clamp(0.0, 1.0), child: child),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const HazirolMascot(
                          mood: MascotMood.excited,
                          size: 92,
                          showShadowPad: false,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: p.surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: p.borderStrong,
                                width: 2,
                              ),
                            ),
                            child: Text(
                              speechText,
                              style: TextStyle(
                                color: p.ink,
                                fontSize: AppFontSize.md,
                                fontWeight: FontWeight.w700,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              TactileButton(
                label: ctaLabel,
                backgroundColor: AppColors.success,
                foregroundColor: Colors.white,
                shadowColor: AppColors.successShadow,
                onPressed: onContinue,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
