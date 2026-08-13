import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';

class ResultCelebrationOverlay extends StatefulWidget {
  final bool active;

  const ResultCelebrationOverlay({super.key, required this.active});

  @override
  State<ResultCelebrationOverlay> createState() =>
      _ResultCelebrationOverlayState();
}

class _ResultCelebrationOverlayState extends State<ResultCelebrationOverlay> {
  late final ConfettiController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ConfettiController(duration: const Duration(seconds: 2));
    if (widget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _controller.play();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return const SizedBox.shrink();

    return IgnorePointer(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConfettiWidget(
          confettiController: _controller,
          blastDirectionality: BlastDirectionality.explosive,
          shouldLoop: false,
          numberOfParticles: 28,
          maxBlastForce: 22,
          minBlastForce: 10,
          emissionFrequency: 0.08,
          gravity: 0.18,
          colors: const [
            AppColors.primary,
            AppColors.primaryLight,
            AppColors.secondary,
            AppColors.sandDark,
            AppColors.skyDark,
            AppColors.sageDark,
          ],
          createParticlePath: _drawStar,
        ),
      ),
    );
  }

  Path _drawStar(Size size) {
    final path = Path();
    final halfWidth = size.width / 2;
    final halfHeight = size.height / 2;
    const points = 5;
    const innerRadius = 2.0;
    const outerRadius = 5.0;

    for (var i = 0; i < points * 2; i++) {
      final radius = i.isEven ? outerRadius : innerRadius;
      final angle = (pi / points) * i - pi / 2;
      final x = halfWidth + cos(angle) * radius;
      final y = halfHeight + sin(angle) * radius;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    return path;
  }
}
