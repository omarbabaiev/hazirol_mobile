import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';

/// A missing result is distinct from a connection or service failure.
class LoadStateIllustration extends StatelessWidget {
  const LoadStateIllustration(
      {super.key, required this.error, this.size = 112});

  final ApiException? error;
  final double size;

  @override
  Widget build(BuildContext context) {
    final mood = switch (error) {
      ApiException(isConnectionError: true) => MascotMood.offline,
      ApiException(isServiceUnavailable: true) => MascotMood.maintenance,
      _ => null,
    };
    return mood == null
        ? RewardAnimation(RewardMotion.empty, size: size)
        : HazirolMascot(mood: mood, size: size, showShadowPad: false);
  }
}
