import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/tracks/track_visuals.dart';

enum TrackCardStyle {
  /// Visual tile for the 2-column picker grid.
  tile,

  /// Compact row for sheets / dense lists.
  row,
}

/// Per-track XP + hazırlıq snapshot shown on picker cards.
class TrackCardStats {
  const TrackCardStats({
    this.xp = 0,
    this.prepPercent = 0,
  });

  final int xp;
  final int prepPercent;
}

/// Track picker card — smart-home style tile (icon + XP, title, slider).
class TrackOptionCard extends StatelessWidget {
  const TrackOptionCard({
    super.key,
    required this.title,
    required this.code,
    required this.selected,
    required this.onTap,
    this.style = TrackCardStyle.tile,
    this.badge,
    this.enabled = true,
    this.stats,
    this.showStats = false,
  });

  final String title;
  final String code;
  final bool selected;
  final VoidCallback onTap;
  final TrackCardStyle style;
  final Widget? badge;
  final bool enabled;
  final TrackCardStats? stats;
  final bool showStats;

  @override
  Widget build(BuildContext context) {
    return style == TrackCardStyle.tile
        ? _TrackTile(
            title: title,
            code: code,
            selected: selected,
            onTap: onTap,
            badge: badge,
            enabled: enabled,
            stats: stats,
            showStats: showStats,
          )
        : _TrackRow(
            title: title,
            code: code,
            selected: selected,
            onTap: onTap,
            badge: badge,
            enabled: enabled,
            stats: stats,
            showStats: showStats,
          );
  }
}

class _TrackTile extends StatelessWidget {
  const _TrackTile({
    required this.title,
    required this.code,
    required this.selected,
    required this.onTap,
    required this.enabled,
    required this.showStats,
    this.badge,
    this.stats,
  });

  final String title;
  final String code;
  final bool selected;
  final VoidCallback onTap;
  final bool enabled;
  final Widget? badge;
  final TrackCardStats? stats;
  final bool showStats;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final visual = TrackVisuals.resolve(code: code, name: title);
    const corner = AppSpacing.radiusLg;
    final radius = const BorderRadius.all(Radius.circular(corner));
    final xp = stats?.xp ?? 0;
    final prep = (stats?.prepPercent ?? 0).clamp(0, 100);
    const onColor = Colors.white;
    final onMuted = Colors.white.withValues(alpha: 0.78);

    final borderColor = !enabled
        ? AppColors.border(isDark).withValues(alpha: 0.55)
        : selected
            ? Colors.white.withValues(alpha: 0.9)
            : Colors.transparent;

    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: visual.solidFill(isDark),
        borderRadius: radius,
        border: Border.all(color: borderColor, width: selected ? 1.6 : 0),
        boxShadow: [
          BoxShadow(
            color: visual.deep.withValues(alpha: isDark ? 0.35 : 0.16),
            blurRadius: selected && enabled ? 18 : 12,
            offset: const Offset(0, 6),
            spreadRadius: -4,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                visual.icon,
                size: 26,
                color: enabled ? onColor : onMuted,
              ),
              const Spacer(),
              if (showStats)
                Text(
                  'stats_xp_total'.trParams({'xp': '$xp'}),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: onColor,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                )
              else if (badge != null)
                badge!
              else
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 160),
                  opacity: selected && enabled ? 1 : 0,
                  child: Icon(
                    AppIcons.check,
                    size: 20,
                    color: onColor,
                  ),
                ),
            ],
          ),
          const Spacer(),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: enabled ? onColor : onMuted,
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                  height: 1.1,
                  letterSpacing: -0.45,
                ),
          ),
          if (showStats) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _PrepSlider(value: prep / 100)),
                const SizedBox(width: 8),
                Text(
                  'track_prep_pct'.trParams({'pct': '$prep'}),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: onColor,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ],
            ),
          ],
        ],
      ),
    );

    final child = enabled ? card : Opacity(opacity: 0.55, child: card);
    return RepaintBoundary(
      child: ScalePress(onTap: onTap, child: child),
    );
  }
}

/// Prep progress bar — flat track, no thumb.
class _PrepSlider extends StatelessWidget {
  const _PrepSlider({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: 6,
        backgroundColor: Colors.white.withValues(alpha: 0.28),
        color: Colors.white.withValues(alpha: 0.92),
      ),
    );
  }
}

class _TrackRow extends StatelessWidget {
  const _TrackRow({
    required this.title,
    required this.code,
    required this.selected,
    required this.onTap,
    required this.enabled,
    required this.showStats,
    this.badge,
    this.stats,
  });

  final String title;
  final String code;
  final bool selected;
  final VoidCallback onTap;
  final bool enabled;
  final Widget? badge;
  final TrackCardStats? stats;
  final bool showStats;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final visual = TrackVisuals.resolve(code: code, name: title);
    final xp = stats?.xp ?? 0;
    final prep = (stats?.prepPercent ?? 0).clamp(0, 100);

    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      decoration: BoxDecoration(
        color: selected
            ? AppColors.accentFill(AppColors.primary, isDark)
            : AppColors.surface(isDark),
        borderRadius: const BorderRadius.all(
          Radius.circular(AppSpacing.radiusLg),
        ),
        border: Border.all(
          color: selected
              ? AppColors.primary
              : (isDark
                  ? Colors.white.withValues(alpha: 0.14)
                  : Colors.white.withValues(alpha: 0.9)),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: visual.deep.withValues(alpha: isDark ? 0.2 : 0.08),
            blurRadius: 14,
            offset: const Offset(0, 6),
            spreadRadius: -4,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: visual.solidFill(isDark),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Icon(
              visual.icon,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                      ),
                ),
                const SizedBox(height: 4),
                if (showStats)
                  Row(
                    children: [
                      Text(
                        'stats_xp_total'.trParams({'xp': '$xp'}),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.textSecondary(isDark),
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: prep / 100,
                            minHeight: 4,
                            backgroundColor: visual.deep.withValues(alpha: 0.15),
                            color: visual.deep,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'track_prep_pct'.trParams({'pct': '$prep'}),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.textSecondary(isDark),
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ],
                  )
              ],
            ),
          ),
          if (badge != null) ...[
            const SizedBox(width: AppSpacing.sm),
            badge!,
          ] else
            AnimatedOpacity(
              duration: const Duration(milliseconds: 140),
              opacity: selected ? 1 : 0.35,
              child: Icon(
                selected ? AppIcons.check : AppIcons.chevronRight,
                size: selected ? 20 : 18,
                color: selected
                    ? (isDark ? AppColors.primaryLight : AppColors.primary)
                    : AppColors.textSecondary(isDark),
              ),
            ),
        ],
      ),
    );

    final child = enabled ? card : Opacity(opacity: 0.55, child: card);
    return RepaintBoundary(
      child: ScalePress(onTap: onTap, child: child),
    );
  }
}

/// Soft “add” tile — matches vivid track cards.
class TrackAddTile extends StatelessWidget {
  const TrackAddTile({super.key, required this.onTap, required this.label});

  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const visual = TrackVisuals.fallback;
    const onColor = Colors.white;

    return RepaintBoundary(
      child: ScalePress(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: visual.solidFill(isDark),
            borderRadius: const BorderRadius.all(
              Radius.circular(AppSpacing.radiusLg),
            ),
            boxShadow: [
              BoxShadow(
                color: visual.deep.withValues(alpha: isDark ? 0.35 : 0.14),
                blurRadius: 12,
                offset: const Offset(0, 6),
                spreadRadius: -4,
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(AppIcons.add, color: onColor, size: 26),
              const Spacer(),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: onColor,
                      fontSize: 17,
                      letterSpacing: -0.45,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
