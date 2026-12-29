import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// Shared theme-aware animated [Skeletonizer] wrapper for all loading states.
class IziSkeleton extends StatelessWidget {
  const IziSkeleton({
    super.key,
    required this.child,
    this.enabled = true,
    this.label = 'Yüklənir',
  });

  final Widget child;
  final bool enabled;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = palette.brightness == Brightness.dark;
    final baseColor = isDark
        ? Color.alphaBlend(
            Colors.white.withValues(alpha: 0.08), palette.surface)
        : Color.alphaBlend(
            Colors.black.withValues(alpha: 0.06), palette.surface);
    final highlightColor = isDark
        ? Color.alphaBlend(
            Colors.white.withValues(alpha: 0.16), palette.surface)
        : Color.alphaBlend(Colors.white.withValues(alpha: 0.72), baseColor);
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final effect = disableAnim
        ? SoldColorEffect(color: baseColor)
        : ShimmerEffect(
            baseColor: baseColor,
            highlightColor: highlightColor,
            duration: const Duration(milliseconds: 1200),
          );

    return IgnorePointer(
        ignoring: enabled,
        child: Skeletonizer(
          enabled: enabled,
          enableSwitchAnimation: !disableAnim,
          effect: effect,
          ignoreContainers: false,
          child: enabled
              ? Semantics(label: label, excludeSemantics: true, child: child)
              : child,
        ));
  }
}

/// Animated shimmer placeholder for remote images while loading.
class IziImageSkeleton extends StatelessWidget {
  const IziImageSkeleton({
    super.key,
    this.height = 120,
    this.borderRadius = 12,
  });

  final double height;
  final double borderRadius;

  // Wait for the first decoded frame, including the time before any bytes arrive.
  static Widget avatarFrame(
    BuildContext context,
    Widget child,
    int? frame,
    bool synchronous,
  ) =>
      frame == null ? const IziImageSkeleton(borderRadius: 0) : child;

  @override
  Widget build(BuildContext context) {
    return IziSkeleton(
      child: Bone(
        width: double.infinity,
        height: height,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// Animated list row skeleton for pickers, courses, friends, and notifications.
class IziListSkeleton extends StatelessWidget {
  const IziListSkeleton({
    super.key,
    this.rows = 4,
    this.compact = false,
    this.padding = const EdgeInsets.symmetric(vertical: 8),
  });

  final int rows;
  final bool compact;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return IziSkeleton(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: padding,
        itemCount: rows,
        separatorBuilder: (_, __) => SizedBox(height: compact ? 8 : 12),
        itemBuilder: (_, __) => Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 14,
            vertical: compact ? 10 : 12,
          ),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.border, width: 1.5),
          ),
          child: Row(
            children: [
              Bone.circle(size: compact ? 38 : 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Bone.text(words: 2, fontSize: 15),
                    const SizedBox(height: 6),
                    Bone.text(words: 3, fontSize: 12),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Bone(
                width: 28,
                height: 28,
                borderRadius: BorderRadius.circular(8),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Animated paragraph skeleton for legal documents and long text sheets.
class IziTextBlockSkeleton extends StatelessWidget {
  const IziTextBlockSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return IziSkeleton(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Bone.text(words: 3, fontSize: 18),
            const SizedBox(height: 14),
            for (var i = 0; i < 4; i++) ...[
              Bone.multiText(lines: 3, fontSize: 14),
              const SizedBox(height: 18),
            ],
          ],
        ),
      ),
    );
  }
}

/// Animated skeleton matching the home learning path (`SubjectsScreen`).
class IziSubjectsSkeleton extends StatelessWidget {
  const IziSubjectsSkeleton({super.key});

  static const _offsets = [0.0, -56.0, -84.0, -36.0, 48.0, 72.0];

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return IziSkeleton(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Bone(
                  width: 44,
                  height: 30,
                  borderRadius: BorderRadius.circular(10),
                ),
                Bone(
                  width: 56,
                  height: 28,
                  borderRadius: BorderRadius.circular(12),
                ),
                Bone(
                  width: 56,
                  height: 28,
                  borderRadius: BorderRadius.circular(12),
                ),
                Bone(
                  width: 56,
                  height: 28,
                  borderRadius: BorderRadius.circular(12),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: palette.border, width: 1.5),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Bone.text(words: 2, fontSize: 12),
                        const SizedBox(height: 8),
                        Bone.text(words: 3, fontSize: 18),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Bone(
                    width: 40,
                    height: 40,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            for (final offset in _offsets) ...[
              Center(
                child: Transform.translate(
                  offset: Offset(offset, 0),
                  child: Bone.circle(size: 68),
                ),
              ),
              const SizedBox(height: 28),
            ],
          ],
        ),
      ),
    );
  }
}

/// Animated skeleton matching the topics path (`TopicsScreen`).
class IziTopicsSkeleton extends StatelessWidget {
  const IziTopicsSkeleton({super.key});

  static const _offsets = [0.0, -48.0, -16.0, 48.0, 20.0];

  @override
  Widget build(BuildContext context) {
    return IziSkeleton(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: Column(
          children: [
            for (final offset in _offsets) ...[
              Center(
                child: Transform.translate(
                  offset: Offset(offset, 0),
                  child: Column(
                    children: [
                      Bone.circle(size: 66),
                      const SizedBox(height: 8),
                      Bone.text(words: 2, fontSize: 12),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ],
        ),
      ),
    );
  }
}

/// Animated skeleton matching an active quiz question screen (`QuizScreen`).
class IziQuizSkeleton extends StatelessWidget {
  const IziQuizSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return IziSkeleton(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Bone.circle(size: 32),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Bone(
                      height: 14,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Bone(
                    width: 48,
                    height: 24,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: SingleChildScrollView(
                  physics: const NeverScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Bone.text(words: 2, fontSize: 13),
                      const SizedBox(height: 12),
                      Bone.multiText(lines: 3, fontSize: 20),
                      const SizedBox(height: 20),
                      for (var i = 0; i < 4; i++) ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: palette.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: palette.border,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              Bone(
                                width: 30,
                                height: 30,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                  child: Bone.text(words: 4, fontSize: 15)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Bone(
                width: double.infinity,
                height: 52,
                borderRadius: BorderRadius.circular(16),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Animated skeleton matching the leaderboard screen (`LeaderboardScreen`).
class IziLeaderboardSkeleton extends StatelessWidget {
  const IziLeaderboardSkeleton({
    super.key,
    this.includeHeader = true,
    this.rows = 7,
  });

  final bool includeHeader;
  final int rows;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return IziSkeleton(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          children: [
            if (includeHeader) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < 5; i++) ...[
                    if (i > 0) const SizedBox(width: 12),
                    Bone.circle(size: i == 2 ? 56 : 38),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              Bone.text(words: 2, fontSize: 22),
              const SizedBox(height: 8),
              Bone.text(words: 4, fontSize: 14),
              const SizedBox(height: 20),
            ],
            for (var i = 0; i < rows; i++) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: palette.border, width: 1.5),
                ),
                child: Row(
                  children: [
                    Bone(
                      width: 24,
                      height: 18,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    const SizedBox(width: 12),
                    Bone.circle(size: 42),
                    const SizedBox(width: 12),
                    Expanded(child: Bone.text(words: 2, fontSize: 15)),
                    const SizedBox(width: 12),
                    Bone(
                      width: 56,
                      height: 18,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Animated skeleton matching the social feed (`ApiFeedView`).
class IziFeedSkeleton extends StatelessWidget {
  const IziFeedSkeleton(
      {super.key, this.includeStories = true, this.posts = 3});

  final bool includeStories;
  final int posts;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return IziSkeleton(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (includeStories)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                child: Row(
                  children: [
                    for (var i = 0; i < 5; i++)
                      const SizedBox(
                        width: 80,
                        child: Column(children: [
                          Bone.circle(size: 67),
                          SizedBox(height: 6),
                          Bone(width: 48, height: 11, uniRadius: 6),
                        ]),
                      ),
                  ],
                ),
              ),
            for (var i = 0; i < posts; i++) ...[
              Divider(color: palette.border, height: 28, thickness: 1.5),
              const Row(children: [
                Bone.circle(size: 44),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Bone(width: 126, height: 15, uniRadius: 8),
                      SizedBox(height: 6),
                      Bone(width: 72, height: 12, uniRadius: 6),
                    ],
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              const Row(children: [
                Expanded(child: Bone.multiText(lines: 2, fontSize: 15)),
                SizedBox(width: 12),
                Bone.square(size: 68, uniRadius: 16),
              ]),
              const SizedBox(height: 8),
              const Align(
                alignment: Alignment.centerLeft,
                child: Bone(width: 84, height: 38, uniRadius: 20),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
