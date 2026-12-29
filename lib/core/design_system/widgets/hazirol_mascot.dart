import 'package:hazirol_mobile/core/sounds.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:lottie/lottie.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

enum MascotMood {
  idle('mascot_fox'),
  happy('mascot_fox'),
  excited('mascot_fox_study'),
  encouraging('mascot_fox'),
  celebrating('mascot_fox_celebrate'),
  welcomeBack('izi_welcome_back', 0.66),
  thinking('izi_thinking', 0.66),
  pleading('izi_pleading', 0.44),
  hint('izi_hint', 0.66),
  wink('izi_wink', 0.44),
  clapping('izi_clapping', 0.66),
  proud('izi_proud', 0.66),
  sleeping('izi_sleeping', 0.66),
  wakeup('izi_wakeup', 0.66),
  love('izi_love', 0.66),
  highFive('izi_high_five', 0.44),
  explaining('izi_explaining', 0.66),
  review('izi_review', 0.66),
  discovery('izi_discovery', 0.66),
  reading('izi_reading', 0.66),
  focus('izi_focus', 0.42),
  perfectQuiz('perfect_quiz', 0.66),
  personalBest('personal_best', 0.66),
  goodMorning('izi_good_morning', 0.66),
  goodNight('izi_good_night', 0.78),
  takeBreak('izi_take_break', 0.5),
  comeback('izi_comeback', 0.66),
  birthday('izi_birthday', 0.66),
  offline('izi_offline', 0.66),
  maintenance('izi_maintenance', 0.66),
  examReady('izi_exam_ready', 0.88),
  graduation('izi_graduation', 0.48),
  journeyComplete('izi_journey_complete', 0.66);

  const MascotMood(this.asset, [this.poster = 0]);
  final String asset;
  final double poster;

  static MascotMood studyGreeting({
    required int hour,
    required bool returningAfterBreak,
    required bool goalReached,
  }) {
    if (goalReached) return takeBreak;
    if (returningAfterBreak) return comeback;
    if (hour >= 5 && hour < 8) return wakeup;
    if (hour >= 8 && hour < 12) return goodMorning;
    if (hour >= 22 || hour < 5) return goodNight;
    return happy;
  }
}

/// Plays a single animation on entry, mood changes and taps.
class HazirolMascot extends StatefulWidget {
  const HazirolMascot({
    super.key,
    this.size = 112,
    this.mood = MascotMood.happy,
    this.accent,
    this.tiltAngle = 0,
    this.showShadowPad = true,
    this.repeat = false,
    this.decorative = false,
    this.idleMotion = false,
    this.artwork,
  });

  final double size;
  final MascotMood mood;
  final SubjectAccent? accent;
  final double tiltAngle;
  final bool showShadowPad;
  final bool repeat;
  final bool decorative;
  final bool idleMotion;

  /// Custom artwork that keeps İzi's tap feedback and entrance animation.
  final Widget? artwork;

  @override
  State<HazirolMascot> createState() => _HazirolMascotState();
}

class _HazirolMascotState extends State<HazirolMascot>
    with TickerProviderStateMixin {
  late final _pose = AnimationController(vsync: this);
  late final _breath = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2400));

  void _syncBreath() {
    if (widget.idleMotion &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.of(context) &&
        WidgetsBinding.instance is WidgetsFlutterBinding) {
      if (!_breath.isAnimating) _breath.repeat(reverse: true);
    } else {
      _breath.stop();
      _breath.value = 0;
    }
  }

  late final AnimationController _boingController;
  late final Animation<double> _boingScale;

  @override
  void initState() {
    super.initState();
    _boingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _boingScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.88)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.88, end: 1.08)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.08, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 30,
      ),
    ]).animate(_boingController);
  }

  bool get _shouldLoop =>
      widget.repeat && WidgetsBinding.instance is WidgetsFlutterBinding;

  bool _lastReduced = false;

  void _syncPose({required bool restart}) {
    if (_pose.duration == null) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pose.stop();
      _pose.value = widget.mood.poster;
      _boingController.reset();
      return;
    }
    if (_shouldLoop) {
      if (restart || !_pose.isAnimating) {
        _pose.repeat();
      }
    } else if (restart) {
      _pose.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(covariant HazirolMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.idleMotion != widget.idleMotion) _syncBreath();
    if (oldWidget.mood != widget.mood || oldWidget.repeat != widget.repeat) {
      _syncPose(restart: true);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    _syncBreath();
    if (reduced) {
      _pose.stop();
      _pose.value = widget.mood.poster;
      _boingController.reset();
    } else if (_lastReduced) {
      _syncPose(restart: true);
    }
    _lastReduced = reduced;
  }

  @override
  void dispose() {
    _pose.dispose();
    _breath.dispose();
    _boingController.dispose();
    super.dispose();
  }

  void _triggerBoing() {
    Sfx.iziWhistle.play();
    AppHaptics.light();
    if (MediaQuery.disableAnimationsOf(context)) return;
    _boingController.forward(from: 0);
    if (_pose.duration != null && !_shouldLoop) {
      _pose.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette =
        Theme.of(context).extension<AppPalette>() ?? AppPalette.dark;
    final activeColor = widget.accent?.primary ?? palette.primary;
    final isDark = palette.brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final asset = widget.mood.asset;
    final hasShadow = !asset.startsWith('mascot_fox');
    final fallback = hasShadow ? 'mascot_fox' : asset;

    final double baseRotation = switch (widget.mood) {
      MascotMood.encouraging =>
        widget.tiltAngle == 0 ? -0.10 : widget.tiltAngle,
      MascotMood.excited => 0.04,
      _ => widget.tiltAngle,
    };

    final content = TweenAnimationBuilder<double>(
      key: ValueKey(widget.mood),
      tween: Tween<double>(begin: reduceMotion ? 1.0 : 0.80, end: 1.0),
      duration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 520),
      curve: Curves.elasticOut,
      builder: (context, springScale, child) {
        return ScaleTransition(
          scale: _boingScale,
          child: Transform.scale(
            scale: springScale,
            child: child,
          ),
        );
      },
      child: widget.artwork ??
          SizedBox(
            width: widget.size * 1.18,
            height: widget.size * (widget.showShadowPad ? 1.12 : 1.0),
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                if (widget.showShadowPad && !hasShadow)
                  Positioned(
                    bottom: 2,
                    child: Container(
                      width: widget.size * 0.78,
                      height: widget.size * 0.12,
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.12)
                            : activeColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                Transform.rotate(
                  angle: baseRotation,
                  child: Lottie.asset(
                    'assets/animations/$asset.json',
                    key: ValueKey<String>(asset),
                    controller: _pose,
                    onLoaded: (composition) {
                      _pose.duration = composition.duration;
                      if (reduceMotion) return;
                      if (_shouldLoop) {
                        _pose.repeat();
                      } else {
                        _pose.forward(from: 0);
                      }
                    },
                    width: widget.size * 1.18,
                    height: widget.size,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Image.asset(
                      'assets/images/$fallback.png',
                      width: widget.size,
                      height: widget.size,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => PhosphorIcon(
                        PhosphorIconsDuotone.medal,
                        size: widget.size * 0.48,
                        color: activeColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
    );

    final animatedContent = widget.idleMotion
        ? AnimatedBuilder(
            animation: _breath,
            child: content,
            builder: (_, child) => Transform.scale(
              alignment: Alignment.bottomCenter,
              scaleY: 1 + .025 * Curves.easeInOut.transform(_breath.value),
              child: child,
            ),
          )
        : content;
    if (widget.decorative || widget.size < 48) {
      return ExcludeSemantics(child: animatedContent);
    }

    return Semantics(
      label: 'İzi, ağıllı tülkü',
      button: true,
      child: FocusableActionDetector(
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _triggerBoing();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _triggerBoing,
          child: animatedContent,
        ),
      ),
    );
  }
}
