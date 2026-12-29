import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_logger.dart';
import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';

/// Returning through system Back and the close control has the same result.
/// Wait for the individual seen receipts before the caller refreshes the rings.
Future<void> showSocialStories(
  BuildContext context,
  ApiSocialRepository social,
  SocialStoryGroup group,
) async {
  if (group.stories.isEmpty) return;
  final receipts = <String, Future<void>>{};
  void viewed(SocialStoryItem story) {
    if (story.seen || story.id.isEmpty) return;
    receipts.putIfAbsent(story.id, () async {
      try {
        await social.markStorySeen(story.id);
      } catch (error) {
        // Keep the server's unread ring. Reopening the story retries the write.
        logIgnoredError('social_stories.mark_seen', error);
      }
    });
  }

  await Navigator.of(context).push(MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) => _StoryViewer(group: group, onViewed: viewed),
  ));
  await Future.wait(receipts.values);
}

class _StoryViewer extends StatefulWidget {
  const _StoryViewer({required this.group, required this.onViewed});
  final SocialStoryGroup group;
  final ValueChanged<SocialStoryItem> onViewed;

  @override
  State<_StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<_StoryViewer>
    with SingleTickerProviderStateMixin {
  List<SocialStoryItem> get stories => widget.group.stories;
  late int index;
  late final PageController pages;
  late final AnimationController progress;
  late final AppLifecycleListener lifecycle;
  bool playing = true;

  @override
  void initState() {
    super.initState();
    final firstUnread =
        widget.group.allSeen ? -1 : stories.indexWhere((s) => !s.seen);
    index = firstUnread < 0 ? 0 : firstUnread;
    pages = PageController(initialPage: index);
    progress = AnimationController(
      vsync: this,
      // The duration is a reading timer, independent of reduced motion.
      animationBehavior: AnimationBehavior.preserve,
      duration: const Duration(seconds: 7),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) move(1);
      });
    lifecycle = AppLifecycleListener(onInactive: pause, onResume: resume);
    widget.onViewed(stories[index]);
    progress.forward();
  }

  @override
  void dispose() {
    lifecycle.dispose();
    pages.dispose();
    progress.dispose();
    super.dispose();
  }

  void pause() {
    if (!playing) return;
    progress.stop();
    playing = false;
  }

  void resume() {
    if (playing || !mounted || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    playing = true;
    progress.forward();
  }

  void move(int delta) {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    final next = index + delta;
    if (next < 0) {
      progress.reset();
      if (playing) progress.forward();
      return;
    }
    if (next >= stories.length) {
      Navigator.of(context).pop();
    } else if (MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context)) {
      pages.jumpToPage(next);
    } else {
      pages.animateToPage(next,
          duration: const Duration(milliseconds: 210), curve: Curves.easeOut);
    }
  }

  void select(int value) {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    setState(() => index = value);
    widget.onViewed(stories[value]);
    progress.reset();
    if (playing) progress.forward();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final author = widget.group.author;
    final created = stories[index].createdAt;
    final date = created == null ? null : BakuClock.calendar(created);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: ExcludeSemantics(
              child: AnimatedBuilder(
                  animation: progress,
                  builder: (_, child) => Row(children: [
                        for (var i = 0; i < stories.length; i++)
                          Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 2),
                              child: LinearProgressIndicator(
                                borderRadius: BorderRadius.circular(6),
                                color: i == index
                                    ? AppColors.iziOrange
                                    : p.primary,
                                backgroundColor: p.border,
                                value: i == index
                                    ? progress.value
                                    : i < index
                                        ? 1
                                        : 0,
                              ),
                            ),
                          ),
                      ])),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 4, right: 16),
            child: Row(children: [
              const IziCloseButton(key: Key('story_close_button')),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(author.displayName,
                        style: text.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    if (date != null)
                      Text(
                          '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}',
                          style: text.bodySmall?.copyWith(color: p.muted)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ExcludeSemantics(
                child: MemberAvatar(
                    userId: author.userId,
                    initials: author.initials,
                    fallbackColor: p.surfaceElevated,
                    fallbackTextColor: p.ink,
                    photoFileId: author.photoFileId,
                    avatar: author.avatar,
                    size: 42),
              ),
            ]),
          ),
          Expanded(
            child: GestureDetector(
              excludeFromSemantics: true,
              onLongPressStart: (_) => pause(),
              onLongPressEnd: (_) => resume(),
              onLongPressCancel: resume,
              onTapUp: (details) => move(details.localPosition.dx <
                      MediaQuery.sizeOf(context).width * .35
                  ? -1
                  : 1),
              child: PageView.builder(
                controller: pages,
                onPageChanged: select,
                itemCount: stories.length,
                itemBuilder: (_, i) => _StoryContent(stories[i]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _StoryContent extends StatelessWidget {
  const _StoryContent(this.story);
  final SocialStoryItem story;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final (asset, color) = switch (story.type) {
      'STREAK_MILESTONE' => (AppIconAssets.streakFlame, AppColors.streak),
      'WEEKLY_XP' => (AppIconAssets.xpBolt, AppColors.xp),
      'PERFECT_QUIZ' => (AppIconAssets.achPerfect, AppColors.success),
      'LEAGUE_PROMOTION' => (
          AppIconAssets.navLeaderboardActive,
          AppColors.premium
        ),
      'MEDAL_EARNED' => (AppIconAssets.crown, AppColors.primary),
      'DAILY_QUESTION' => (AppIconAssets.quizTopic, AppColors.info),
      _ => (AppIconAssets.iziGoal, AppColors.iziOrange),
    };
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(color.withValues(alpha: .17), p.surface),
            p.surface
          ],
        ),
      ),
      child: LayoutBuilder(builder: (context, bounds) {
        final icon = (bounds.maxHeight * .32).clamp(52.0, 150.0);
        return Center(
          child: SingleChildScrollView(
            primary: false,
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AppSvgIcon(asset, size: icon),
              const SizedBox(height: 20),
              Text(story.title,
                  textAlign: TextAlign.center, style: text.headlineSmall),
              if (story.subject?.trim().isNotEmpty == true) ...[
                const SizedBox(height: 10),
                Text(story.subject!,
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(color: p.muted)),
              ],
            ]),
          ),
        );
      }),
    );
  }
}
