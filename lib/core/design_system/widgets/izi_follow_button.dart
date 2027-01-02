import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_icon_button.dart';

/// Shared label for İzi follow CTAs.
String iziFollowLabel({
  required bool following,
  bool followsMe = false,
}) =>
    following
        ? 'İzlənir'
        : followsMe
            ? 'Qarşılıqlı izlə'
            : 'İzlə';

/// Shared accessible tooltip for compact icon-only follow buttons.
String iziFollowTooltip({
  required bool following,
  bool followsMe = false,
}) =>
    following
        ? 'İzləməni dayandır'
        : followsMe
            ? 'Qarşılıqlı izlə'
            : 'İzlə';

/// Canonical İzi-style follow / following button used across profiles, cards, and feeds.
class IziFollowButton extends StatelessWidget {
  const IziFollowButton({
    super.key,
    required this.following,
    required this.onPressed,
    this.followsMe = false,
    this.busy = false,
    this.isExpanded = true,
    this.compact = false,
    this.height,
    this.showIcon,
  });

  final bool following;
  final VoidCallback? onPressed;
  final bool followsMe;
  final bool busy;
  final bool isExpanded;
  final bool compact;
  final double? height;
  final bool? showIcon;

  @override
  Widget build(BuildContext context) {
    final useIcon = showIcon ?? !compact;
    return TactileButton(
      label: busy
          ? '…'
          : iziFollowLabel(
              following: following,
              followsMe: compact ? false : followsMe,
            ),
      icon: useIcon
          ? (following ? Icons.check_rounded : Icons.person_add_alt_1_rounded)
          : null,
      variant: following
          ? TactileButtonVariant.neutral
          : TactileButtonVariant.primary,
      isExpanded: isExpanded,
      height: height ?? (compact ? 38 : 52),
      fontSize: compact ? AppFontSize.sm : null,
      letterSpacing: compact ? 0.3 : null,
      padding: compact
          ? const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            )
          : null,
      onPressed: busy ? null : onPressed,
    );
  }
}

/// Canonical İzi-style icon-only follow / following button for user list rows.
class IziFollowIconButton extends StatelessWidget {
  const IziFollowIconButton({
    super.key,
    required this.following,
    required this.onPressed,
    this.followsMe = false,
    this.busy = false,
  });

  final bool following;
  final VoidCallback? onPressed;
  final bool followsMe;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    if (busy) {
      return const SizedBox.square(
        dimension: 48,
        child: Center(
          child: SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    final palette = context.palette;
    return TactileIconButton(
      tooltip: iziFollowTooltip(following: following, followsMe: followsMe),
      icon: following ? Icons.check_rounded : Icons.person_add_alt_1_rounded,
      backgroundColor: following ? palette.surface : palette.primary,
      borderColor: following ? palette.borderStrong : Colors.transparent,
      shadowColor: following ? palette.borderStrong : palette.primaryShadow,
      foregroundColor:
          following ? palette.ink : AppColors.onAccent(palette.primary),
      onPressed: onPressed,
    );
  }
}
