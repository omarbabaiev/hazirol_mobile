import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';

/// Blocks interaction while authentication is in progress.
class AuthLoadingOverlay extends StatelessWidget {
  const AuthLoadingOverlay(
      {super.key, required this.child, required this.isBusy});

  final Widget child;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !isBusy,
      child: Stack(
        children: [
          child,
          if (isBusy) ...[
            const ModalBarrier(dismissible: false, color: Colors.black54),
            Center(
              child: Semantics(
                liveRegion: true,
                label: 'Daxil olunur, gözlə',
                child: const RewardAnimation(RewardMotion.loading, size: 120),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
