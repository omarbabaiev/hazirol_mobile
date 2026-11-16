import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/app_empty_state.dart';
import 'package:hazirol_mobile/core/widgets/app_loading_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_logo.dart';
import 'package:hazirol_mobile/core/widgets/app_skeletonizer.dart';
import 'package:hazirol_mobile/data/models/gamification_models.dart';
import 'package:hazirol_mobile/data/models/progress_api_models.dart';
import 'package:hazirol_mobile/data/repositories/gamification_repository.dart';
import 'package:hazirol_mobile/data/repositories/progress_repository.dart';
import 'package:hazirol_mobile/modules/tracks/widgets/track_option_card.dart';
import 'package:hazirol_mobile/services/me_sync_service.dart';
import 'package:hazirol_mobile/services/track_service.dart';

class TrackSelectController extends GetxController {
  final TrackService tracks = Get.find<TrackService>();
  final GamificationRepository _gamification =
      Get.find<GamificationRepository>();
  final ProgressRepository _progress = Get.find<ProgressRepository>();

  final selectedId = RxnString();
  final isLoading = true.obs;
  final isSaving = false.obs;
  final isAdding = false.obs;

  /// Per enrolled track: XP + hazırlıq % (X-Track-Id scoped).
  final trackStats = <String, TrackCardStats>{}.obs;

  /// Bumps when content should re-run entrance motion.
  final entranceKey = 0.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    try {
      await Future.wait([
        tracks.refresh(),
        tracks.loadCatalog(),
      ]);
      if (tracks.enrollments.isEmpty) {
        isAdding.value = false;
      }
      entranceKey.value++;
      // Stats load in background so the grid appears immediately.
      unawaited(_loadTrackStats());
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _loadTrackStats() async {
    final mine = List.of(tracks.enrollments);
    if (mine.isEmpty) {
      trackStats.clear();
      return;
    }

    await Future.wait(
      mine.map((item) async {
        try {
          final results = await Future.wait([
            _gamification.getProfile(trackId: item.trackId),
            _progress.getOverview(trackId: item.trackId),
          ]);
          final profile = results[0] as GamificationProfile;
          final overview = results[1] as ProgressOverview;
          final total = overview.totalTopics;
          final done = overview.completedTopics;
          final prep = total <= 0 ? 0 : (done * 100 ~/ total).clamp(0, 100);
          trackStats[item.trackId] = TrackCardStats(
            xp: profile.totalXp,
            prepPercent: prep,
          );
        } catch (_) {
          trackStats.putIfAbsent(
            item.trackId,
            () => const TrackCardStats(),
          );
        }
      }),
    );
    trackStats.refresh();
  }

  TrackCardStats? statsFor(String trackId) => trackStats[trackId];

  void select(String id) {
    HapticHelper.selection();
    selectedId.value = id;
  }

  void openAdd() {
    HapticHelper.selection();
    isAdding.value = true;
    entranceKey.value++;
  }

  void closeAdd() {
    HapticHelper.selection();
    isAdding.value = false;
    entranceKey.value++;
  }

  Future<void> enterTrack(String trackId) async {
    if (isSaving.value) return;
    isSaving.value = true;
    try {
      await tracks.setActive(trackId);
      try {
        await Get.find<MeSyncService>().syncAll();
      } catch (_) {}
      Get.offAllNamed(AppRoutes.home);
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> enrollAndEnter(String trackId) async {
    if (isSaving.value) return;
    isSaving.value = true;
    try {
      await tracks.enroll(trackId);
      try {
        await Get.find<MeSyncService>().syncAll();
      } catch (_) {}
      Get.offAllNamed(AppRoutes.home);
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> confirm() async {
    final id = selectedId.value;
    if (id == null) return;
    await enrollAndEnter(id);
  }
}

class TrackSelectView extends GetView<TrackSelectController> {
  const TrackSelectView({super.key});

  /// Inner mark size (matches [AppLogo] `size` with rings).
  static const logoMarkSize = 56.0;

  /// Padding below status bar before the logo outer box.
  static const logoTopPadding = AppSpacing.lg;

  /// Screen rect of the logo mark — used by splash flight (same idea as
  /// [AuthScreen.markRect]).
  static Rect markRect(BuildContext context) {
    final mq = MediaQuery.of(context);
    const mark = logoMarkSize;
    final outer = mark * 1.72;
    final top = mq.padding.top + logoTopPadding + (outer - mark) / 2;
    final left = (mq.size.width - mark) / 2;
    return Rect.fromLTWH(left, top, mark, mark);
  }

  bool get _fromSplash => Get.arguments == AppRoutes.splashTrackHandoff;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final topInset = MediaQuery.paddingOf(context).top;
    final fromSplash = _fromSplash;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
          children: [
            Column(
              children: [
                SizedBox(height: topInset + logoTopPadding),
                if (fromSplash)
                  const AppLogo(size: logoMarkSize, showRings: true)
                else
                  const _LogoHero(size: logoMarkSize),
                Expanded(
                  child: Obx(() {
                    if (controller.isLoading.value) {
                      return const _TrackSelectSkeleton();
                    }

                    final mine = controller.tracks.enrollments;
                    final showWhoPicker =
                        mine.isNotEmpty && !controller.isAdding.value;
                    final modeKey = showWhoPicker
                        ? 'who_${controller.entranceKey.value}'
                        : controller.isAdding.value && mine.isNotEmpty
                            ? 'add_${controller.entranceKey.value}'
                            : 'first_${controller.entranceKey.value}';

                    final body = AnimatedSwitcher(
                      duration: const Duration(milliseconds: 420),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) {
                        final slide = Tween<Offset>(
                          begin: const Offset(0, 0.04),
                          end: Offset.zero,
                        ).animate(animation);
                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(position: slide, child: child),
                        );
                      },
                      child: KeyedSubtree(
                        key: ValueKey(modeKey),
                        child: showWhoPicker
                            ? _WhoPickerBody(
                                controller: controller,
                                fromSplash: fromSplash,
                              )
                            : controller.isAdding.value && mine.isNotEmpty
                                ? _AddTrackBody(controller: controller)
                                : _FirstEnrollBody(
                                    controller: controller,
                                    fromSplash: fromSplash,
                                  ),
                      ),
                    );

                    if (!fromSplash) return body;
                    return _HandoffReveal(child: body);
                  }),
                ),
              ],
            ),
            Obx(() {
              return Positioned.fill(
                child: IgnorePointer(
                  ignoring: !controller.isSaving.value,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 220),
                    opacity: controller.isSaving.value ? 1 : 0,
                    child: ColoredBox(
                      color: (isDark
                              ? AppColors.darkBackground
                              : AppColors.lightBackground)
                          .withValues(alpha: 0.65),
                      child: const Center(
                        child: AppLoadingIndicator(size: 32),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
      ),
    );
  }
}

class _TrackSelectSkeleton extends StatelessWidget {
  const _TrackSelectSkeleton();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppSkeletonizer(
      enabled: true,
      child: CustomScrollView(
        physics: const NeverScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.md,
                AppSpacing.screenHorizontal,
                AppSpacing.lg,
              ),
              child: Text(
                'track_who_title'.tr,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              0,
              AppSpacing.screenHorizontal,
              AppSpacing.xl,
            ),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.05,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) => _TrackCardBone(isDark: isDark),
                childCount: 4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackCardBone extends StatelessWidget {
  const _TrackCardBone({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: const BorderRadius.all(
          Radius.circular(AppSpacing.radiusLg),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                AppIcons.teacher,
                size: 26,
                color: isDark ? AppColors.darkText : AppColors.lightText,
              ),
              const Spacer(),
              Text(
                '1200 XP',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            'Magistratura',
            maxLines: 1,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: AppColors.border(isDark),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '42%',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HandoffReveal extends StatelessWidget {
  const _HandoffReveal({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, value, child) {
        return IgnorePointer(
          ignoring: value < 0.85,
          child: Opacity(
            opacity: value,
            child: Transform.translate(
              offset: Offset(0, (1 - value) * 18),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

class _WhoPickerBody extends StatelessWidget {
  const _WhoPickerBody({
    required this.controller,
    required this.fromSplash,
  });

  final TrackSelectController controller;
  final bool fromSplash;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final mine = controller.tracks.enrollments;
    final canAdd = controller.tracks.availableToAdd.isNotEmpty;
    final tileCount = mine.length + (canAdd ? 1 : 0);

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.md,
              AppSpacing.screenHorizontal,
              AppSpacing.lg,
            ),
            child: _OnceIn(
              delayMs: fromSplash ? 0 : 40,
              child: Text(
                'track_who_title'.tr,
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            0,
            AppSpacing.screenHorizontal,
            AppSpacing.xl,
          ),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.05,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                if (index < mine.length) {
                  final item = mine[index];
                  return _OnceIn(
                    key: ValueKey('who_${item.trackId}'),
                    delayMs: fromSplash ? 0 : 60 + index * 55,
                    child: Obx(
                      () => TrackOptionCard(
                        title: item.name,
                        code: item.code,
                        selected: false,
                        showStats: true,
                        stats: controller.statsFor(item.trackId) ??
                            const TrackCardStats(),
                        onTap: () {
                          HapticHelper.selection();
                          controller.enterTrack(item.trackId);
                        },
                      ),
                    ),
                  );
                }
                return _OnceIn(
                  key: const ValueKey('who_add'),
                  delayMs: fromSplash ? 0 : 60 + index * 55,
                  child: TrackAddTile(
                    label: 'track_add_profile'.tr,
                    onTap: controller.openAdd,
                  ),
                );
              },
              childCount: tileCount,
            ),
          ),
        ),
      ],
    );
  }
}

class _AddTrackBody extends StatelessWidget {
  const _AddTrackBody({required this.controller});

  final TrackSelectController controller;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final extra = controller.tracks.availableToAdd;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _OnceIn(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.sm,
              AppSpacing.screenHorizontal,
              AppSpacing.md,
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: controller.closeAdd,
                  icon: const Icon(AppIcons.back),
                ),
                Expanded(
                  child: Text(
                    'track_add_profile'.tr,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: extra.isEmpty
              ? AppEmptyState(
                  icon: AppIcons.teacher,
                  title: 'track_empty'.tr,
                  message: 'track_empty_desc'.tr,
                  scrollable: false,
                )
              : GridView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenHorizontal,
                    0,
                    AppSpacing.screenHorizontal,
                    AppSpacing.xl,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.05,
                  ),
                  itemCount: extra.length,
                  itemBuilder: (_, index) {
                    final track = extra[index];
                    return _OnceIn(
                      key: ValueKey('add_${track.id}'),
                      delayMs: 50 + index * 50,
                      child: TrackOptionCard(
                        title: track.name,
                        code: track.code,
                        selected: false,
                        onTap: () {
                          HapticHelper.selection();
                          controller.enrollAndEnter(track.id);
                        },
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _FirstEnrollBody extends StatelessWidget {
  const _FirstEnrollBody({
    required this.controller,
    required this.fromSplash,
  });

  final TrackSelectController controller;
  final bool fromSplash;

  @override
  Widget build(BuildContext context) {
    final options = controller.tracks.catalog;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.md,
            AppSpacing.screenHorizontal,
            AppSpacing.lg,
          ),
          child: _OnceIn(
            delayMs: fromSplash ? 0 : 40,
            child: Text(
              'track_select_title'.tr,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
            ),
          ),
        ),
        Expanded(
          child: options.isEmpty
              ? AppEmptyState(
                  icon: AppIcons.teacher,
                  title: 'track_empty'.tr,
                  message: 'track_empty_desc'.tr,
                  actionLabel: 'retry'.tr,
                  onAction: controller.load,
                  scrollable: false,
                )
              : GridView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenHorizontal,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.05,
                  ),
                  itemCount: options.length,
                  itemBuilder: (_, index) {
                    final track = options[index];
                    return _OnceIn(
                      key: ValueKey('track_${track.id}'),
                      delayMs: fromSplash ? 0 : 60 + index * 55,
                      child: Obx(
                        () => TrackOptionCard(
                          title: track.name,
                          code: track.code,
                          selected: controller.selectedId.value == track.id,
                          onTap: () => controller.select(track.id),
                        ),
                      ),
                    );
                  },
                ),
        ),
        Obx(() {
          final hasSelection = controller.selectedId.value != null;
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.md,
              AppSpacing.screenHorizontal,
              AppSpacing.lg,
            ),
            child: AppButton(
              label: 'track_select_continue'.tr,
              isLoading: controller.isSaving.value,
              onPressed: hasSelection ? controller.confirm : null,
            ),
          );
        }),
      ],
    );
  }
}

class _LogoHero extends StatefulWidget {
  const _LogoHero({this.size = 56});

  final double size;

  @override
  State<_LogoHero> createState() => _LogoHeroState();
}

class _LogoHeroState extends State<_LogoHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.72, end: 1.06)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 70,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.06, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 30,
      ),
    ]).animate(_controller);
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.45, curve: Curves.easeOut),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: ScaleTransition(
        scale: _scale,
        child: Center(child: AppLogo(size: widget.size, showRings: true)),
      ),
    );
  }
}

/// One-shot entrance — stable [key] keeps state across selection rebuilds.
class _OnceIn extends StatefulWidget {
  const _OnceIn({
    super.key,
    required this.child,
    this.delayMs = 0,
  });

  final Widget child;
  final int delayMs;

  @override
  State<_OnceIn> createState() => _OnceInState();
}

class _OnceInState extends State<_OnceIn> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;
  var _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
      value: widget.delayMs <= 0 ? 1 : 0,
    );
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _opacity = curve;
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(curve);

    if (widget.delayMs > 0) {
      Future<void>.delayed(Duration(milliseconds: widget.delayMs), () {
        if (!mounted || _started) return;
        _started = true;
        _controller.forward();
      });
    } else {
      _started = true;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: widget.child,
      ),
    );
  }
}
