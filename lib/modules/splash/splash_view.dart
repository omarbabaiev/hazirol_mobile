import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_logo.dart';
import 'package:hazirol_mobile/modules/auth/widgets/auth_screen.dart';
import 'package:hazirol_mobile/modules/splash/splash_controller.dart';
import 'package:hazirol_mobile/modules/tracks/track_select_view.dart';

enum _FlightDest { login, track }

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with TickerProviderStateMixin {
  late final SplashController _controller;
  late final AnimationController _revealCtrl;
  late final AnimationController _progressCtrl;
  late final AnimationController _flightCtrl;
  final _markKey = GlobalKey();
  final _stageKey = GlobalKey();

  Rect? _fromRect;
  Rect? _toRect;
  var _flying = false;
  _FlightDest _dest = _FlightDest.login;

  @override
  void initState() {
    super.initState();
    _controller = Get.put(SplashController());
    _controller.onFlyToLogin = () => _beginFlight(
          dest: _FlightDest.login,
          target: AuthScreen.markRect(context),
          onComplete: _controller.openLogin,
        );
    _controller.onFlyToTrackSelect = () => _beginFlight(
          dest: _FlightDest.track,
          target: TrackSelectView.markRect(context),
          onComplete: _controller.openTrackSelect,
        );
    _revealCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _flightCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _revealCtrl.forward();
    _progressCtrl.forward();
  }

  @override
  void dispose() {
    _controller.onFlyToLogin = null;
    _controller.onFlyToTrackSelect = null;
    _revealCtrl.dispose();
    _progressCtrl.dispose();
    _flightCtrl.dispose();
    super.dispose();
  }

  void _beginFlight({
    required _FlightDest dest,
    required Rect target,
    required VoidCallback onComplete,
  }) {
    if (!mounted || _flying) {
      onComplete();
      return;
    }

    final markBox = _markKey.currentContext?.findRenderObject() as RenderBox?;
    final stage = _stageKey.currentContext?.findRenderObject() as RenderBox?;
    if (markBox == null ||
        stage == null ||
        !markBox.hasSize ||
        !markBox.attached ||
        !stage.hasSize) {
      onComplete();
      return;
    }

    final from = stage.globalToLocal(markBox.localToGlobal(Offset.zero));
    final to = stage.globalToLocal(target.topLeft);

    setState(() {
      _fromRect = from & markBox.size;
      _toRect = to & target.size;
      _flying = true;
      _dest = dest;
    });

    _flightCtrl.forward().whenComplete(() {
      if (!mounted) return;
      onComplete();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : Colors.white;
    final gradient = isDark
        ? AppColors.homeBackgroundGradientDark
        : AppColors.homeBackgroundGradient;
    final titleColor = isDark ? AppColors.darkText : AppColors.lightText;
    final muted = AppColors.textSecondary(isDark);
    final track =
        isDark ? Colors.white.withValues(alpha: 0.12) : const Color(0xFFE8E8E8);
    final fill = isDark ? AppColors.primaryLight : AppColors.primary;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final topInset = MediaQuery.paddingOf(context).top;

    return AnimatedBuilder(
      animation: Listenable.merge([_revealCtrl, _flightCtrl]),
      builder: (context, _) {
        final raw = _flightCtrl.value;
        final move = Curves.easeInOutCubic.transform(raw);
        final morph = const Interval(
          0.5,
          1,
          curve: Curves.easeOut,
        ).transform(raw);
        final circle = Curves.easeInOutCubic.transform(_revealCtrl.value);
        final contentOpacity = _flying
            ? (1 -
                    const Interval(
                      0,
                      0.42,
                      curve: Curves.easeIn,
                    ).transform(raw))
                .clamp(0.0, 1.0)
            : 1.0;
        final bgBlend = _flying ? move : 0.0;
        final from = _fromRect;
        final to = _toRect;
        final flightRect = _flying && from != null && to != null
            ? Rect.lerp(from, to, move)
            : null;
        final size = MediaQuery.sizeOf(context);
        final radius = size.center(Offset.zero).distance * circle;
        final coversStatus = radius >= topInset;
        final overlay = coversStatus && bg.computeLuminance() > 0.45
            ? SystemUiOverlayStyle.dark
            : SystemUiOverlayStyle.light;

        final revealed = Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: bg),
            Opacity(
              opacity: bgBlend,
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: gradient),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.xl,
                topInset + AppSpacing.lg,
                AppSpacing.xl,
                bottomInset + AppSpacing.xl,
              ),
              child: Column(
                children: [
                  const Spacer(flex: 3),
                  Opacity(
                    opacity: _flying ? 0 : 1,
                    child: AppLogo(
                      size: 112,
                      showRings: true,
                      markKey: _markKey,
                    ),
                  ),
                  Opacity(
                    opacity: contentOpacity,
                    child: Column(
                      children: [
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'app_name'.tr,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: titleColor,
                                letterSpacing: -0.6,
                                fontSize: 34,
                              ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        SizedBox(
                          width: 88,
                          height: 2,
                          child: AnimatedBuilder(
                            animation: _progressCtrl,
                            builder: (context, _) {
                              return ClipRRect(
                                borderRadius: BorderRadius.circular(1),
                                child: LinearProgressIndicator(
                                  value: Curves.easeInOut.transform(
                                    _progressCtrl.value,
                                  ),
                                  minHeight: 2,
                                  backgroundColor: track,
                                  color: fill,
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(flex: 2),
                  Opacity(
                    opacity: contentOpacity,
                    child: Column(
                      children: [
                        Text(
                          _controller.quoteKey.tr,
                          textAlign: TextAlign.center,
                          style:
                              Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: muted,
                                    fontWeight: FontWeight.w500,
                                    fontStyle: FontStyle.italic,
                                    height: 1.5,
                                    fontSize: 17,
                                  ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          '— ${_controller.authorKey.tr}',
                          textAlign: TextAlign.center,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: titleColor,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.1,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(flex: 3),
                ],
              ),
            ),
          ],
        );

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlay,
          child: Scaffold(
            backgroundColor: AppColors.primary,
            body: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _controller.skip,
              child: Stack(
                key: _stageKey,
                clipBehavior: Clip.none,
                children: [
                  const Positioned.fill(
                    child: ColoredBox(color: AppColors.primary),
                  ),
                  Positioned.fill(
                    child: circle >= 1
                        ? revealed
                        : ClipPath(
                            clipper: _CircleRevealClipper(circle),
                            child: revealed,
                          ),
                  ),
                  if (flightRect != null)
                    Positioned(
                      left: flightRect.left,
                      top: flightRect.top,
                      width: flightRect.width,
                      height: flightRect.height,
                      child: _FlightMark(morph: morph, dest: _dest),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CircleRevealClipper extends CustomClipper<Path> {
  const _CircleRevealClipper(this.progress);

  final double progress;

  @override
  Path getClip(Size size) {
    final center = size.center(Offset.zero);
    final radius = center.distance * progress;
    return Path()..addOval(Rect.fromCircle(center: center, radius: radius));
  }

  @override
  bool shouldReclip(covariant _CircleRevealClipper oldClipper) =>
      oldClipper.progress != progress;
}

class _FlightMark extends StatelessWidget {
  const _FlightMark({
    required this.morph,
    required this.dest,
  });

  final double morph;
  final _FlightDest dest;

  @override
  Widget build(BuildContext context) {
    final splashOpacity = (1 - morph).clamp(0.0, 1.0);
    final landOpacity = morph.clamp(0.0, 1.0);

    return IgnorePointer(
      child: SizedBox.expand(
        child: Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            if (splashOpacity > 0)
              Opacity(
                opacity: splashOpacity,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return UnconstrainedBox(
                      child: AppLogo(
                        size: constraints.maxWidth,
                        showRings: true,
                      ),
                    );
                  },
                ),
              ),
            if (landOpacity > 0)
              Opacity(
                opacity: landOpacity,
                child: dest == _FlightDest.login
                    ? const FittedBox(
                        fit: BoxFit.contain,
                        child: AuthMark(),
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          return UnconstrainedBox(
                            child: AppLogo(
                              size: constraints.maxWidth,
                              showRings: true,
                            ),
                          );
                        },
                      ),
              ),
          ],
        ),
      ),
    );
  }
}
