import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_logo.dart';
import 'package:hazirol_mobile/core/widgets/milli_ornament.dart';
import 'package:hazirol_mobile/data/models/profile_models.dart';
import 'package:hazirol_mobile/modules/achievements/widgets/achievement_medal_face.dart';
import 'package:hazirol_mobile/modules/achievements/widgets/achievement_share_sheet.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

String achievementMedalHeroTag(String id) => 'achievement_medal_$id';

class AchievementDetailView extends StatefulWidget {
  const AchievementDetailView({super.key});

  @override
  State<AchievementDetailView> createState() => _AchievementDetailViewState();
}

class _AchievementDetailViewState extends State<AchievementDetailView>
    with SingleTickerProviderStateMixin {
  late final AchievementModel achievement;

  late final AnimationController _spin;

  double _rotateY = 0;
  bool _dragging = false;
  bool _introDone = false;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    if (args is AchievementModel) {
      achievement = args;
    } else if (args is Map && args['id'] is String) {
      final id = args['id'] as String;
      final list = Get.find<UserProgressService>().achievements;
      achievement = list.firstWhere(
        (a) => a.id == id,
        orElse: () => AchievementCatalog.byId(id) ?? list.first,
      );
    } else {
      final list = Get.find<UserProgressService>().achievements;
      achievement = list.isNotEmpty ? list.first : AchievementCatalog.firstTest;
    }

    _spin = AnimationController.unbounded(vsync: this)
      ..addListener(() {
        if (!_dragging) {
          setState(() => _rotateY = _spin.value);
        }
      });

    if (achievement.unlocked) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        Future<void>.delayed(const Duration(milliseconds: 280), _playIntroSpin);
      });
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  void _playIntroSpin() {
    if (!mounted || _introDone) return;
    _introDone = true;

    // 2 tam fırlanma → ön üz (0). Sonda yay kimi momentum azalaraq dayanır.
    const begin = 4 * math.pi;
    const end = 0.0;

    _spin.stop();
    _spin.value = begin;
    setState(() => _rotateY = begin);

    _spin
        .animateWith(_IntroSpinSimulation(begin: begin, end: end))
        .whenComplete(() {
      if (!mounted || _dragging) return;
      _spin.value = end;
      setState(() => _rotateY = end);
    });
  }

  void _animateTo(double target) {
    final begin = _rotateY;
    _spin.stop();
    _spin.value = begin;
    _spin
        .animateWith(
      _SnapSpringSimulation(begin: begin, end: target),
    )
        .whenComplete(() {
      if (!mounted || _dragging) return;
      // Ön/arxa: cüt * π = ön, tək * π = arxa
      final rest = _nearestRest(_spin.value);
      _spin.value = rest;
      setState(() => _rotateY = rest);
    });
  }

  double _nearestRest(double angle) {
    return (angle / math.pi).roundToDouble() * math.pi;
  }

  void _onPanStart(DragStartDetails details) {
    _dragging = true;
    _spin.stop();
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _rotateY += details.delta.dx * 0.012;
      _spin.value = _rotateY;
    });
  }

  void _onPanEnd(DragEndDetails details) {
    _dragging = false;
    final vx = details.velocity.pixelsPerSecond.dx;
    final velocity = (vx * 0.00008).clamp(-0.14, 0.14);

    final predicted = _rotateY + velocity * 10;
    final target = _nearestRest(predicted);

    HapticFeedback.selectionClick();
    _animateTo(target);
  }

  @override
  Widget build(BuildContext context) {
    final accent = achievement.accent;
    final unlocked = achievement.unlocked;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned(
            top: MediaQuery.paddingOf(context).top + 40,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: Container(
                  width: 280,
                  height: 280,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: unlocked ? 0.35 : 0.06),
                        blurRadius: 90,
                        spreadRadius: 10,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      AppBackButton(
                        onPressed: Get.back,
                        color: Colors.white,
                      ),
                      const Spacer(),
                      IconButton(
                        icon: Icon(
                          _shareIconFor(Theme.of(context).platform),
                          color: Colors.white,
                          size: 28,
                        ),
                        iconSize: 28,
                        tooltip: 'achievement_share'.tr,
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          if (!achievement.unlocked) {
                            SnackbarHelper.showInfo(
                              'achievement_share_locked_hint'.tr,
                            );
                            return;
                          }
                          showAchievementShareSheet(
                            context,
                            achievement: achievement,
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const Spacer(flex: 2),
                _MedalStage(
                  achievement: achievement,
                  rotateY: _rotateY,
                  onPanStart: unlocked ? _onPanStart : null,
                  onPanUpdate: unlocked ? _onPanUpdate : null,
                  onPanEnd: unlocked ? _onPanEnd : null,
                ),
                const SizedBox(height: 36),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenHorizontal + 8,
                  ),
                  child: Column(
                    children: [
                      Text(
                        achievement.titleKey.tr,
                        textAlign: TextAlign.center,
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                  height: 1.15,
                                ),
                      ),
                      const SizedBox(height: 8),
                      MilliDivider(
                        color: Colors.white.withValues(alpha: 0.22),
                        starSize: 11,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        achievement.descriptionKey.isEmpty
                            ? achievement.subtitleKey.tr
                            : achievement.descriptionKey.tr,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.62),
                              height: 1.4,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                    ],
                  ),
                ),
                const Spacer(flex: 3),
                if (!unlocked) _UnlockProgress(achievement: achievement),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Açılış: 2 fırlanma + azalan momentumla yay kimi dayanma (ön üzdə).
class _IntroSpinSimulation extends Simulation {
  _IntroSpinSimulation({
    required this.begin,
    required this.end,
  });

  final double begin;
  final double end;

  // Underdamped spring — fırlanır, sonra yellənərək sönür.
  static const double _omega = 2.25;
  static const double _zeta = 0.48;

  double get _wd => _omega * math.sqrt(1 - _zeta * _zeta);

  @override
  double x(double time) {
    final d = begin - end;
    final envelope = math.exp(-_zeta * _omega * time);
    return end + d * envelope * math.cos(_wd * time);
  }

  @override
  double dx(double time) {
    const eps = 1 / 120;
    return (x(time + eps) - x(time)) / eps;
  }

  @override
  bool isDone(double time) {
    return (x(time) - end).abs() < 0.012 && dx(time).abs() < 0.04;
  }
}

/// Sürüşdürmə sonrası ön/arxa üzə yay kimi yapışma.
class _SnapSpringSimulation extends Simulation {
  _SnapSpringSimulation({
    required this.begin,
    required this.end,
  });

  final double begin;
  final double end;

  // Daha yumşaq və uzun sönmə.
  static const double _omega = 4.2;
  static const double _zeta = 0.58;

  double get _wd => _omega * math.sqrt(math.max(0.001, 1 - _zeta * _zeta));

  @override
  double x(double time) {
    final d = begin - end;
    final envelope = math.exp(-_zeta * _omega * time);
    return end + d * envelope * math.cos(_wd * time);
  }

  @override
  double dx(double time) {
    const eps = 1 / 120;
    return (x(time + eps) - x(time)) / eps;
  }

  @override
  bool isDone(double time) {
    return (x(time) - end).abs() < 0.006 && dx(time).abs() < 0.015;
  }
}

IconData _shareIconFor(TargetPlatform platform) {
  switch (platform) {
    case TargetPlatform.iOS:
    case TargetPlatform.macOS:
      return Icons.ios_share;
    default:
      return Icons.share;
  }
}

class _UnlockProgress extends StatelessWidget {
  const _UnlockProgress({required this.achievement});

  final AchievementModel achievement;

  @override
  Widget build(BuildContext context) {
    final target =
        achievement.progressTarget <= 0 ? 1 : achievement.progressTarget;
    final value = (achievement.progressCurrent / target).clamp(0.0, 1.0);
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal + 8,
        8,
        AppSpacing.screenHorizontal + 8,
        16,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'achievement_unlock_cta'.tr,
                  style: textTheme.labelLarge?.copyWith(
                    color: Colors.white.withValues(alpha: 0.62),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                'achievement_progress'.trParams({
                  'current': '${achievement.progressCurrent}',
                  'target': '${achievement.progressTarget}',
                }),
                style: textTheme.labelLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              valueColor: const AlwaysStoppedAnimation(AppColors.secondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _MedalStage extends StatelessWidget {
  const _MedalStage({
    required this.achievement,
    required this.rotateY,
    this.onPanStart,
    this.onPanUpdate,
    this.onPanEnd,
  });

  final AchievementModel achievement;
  final double rotateY;
  final GestureDragStartCallback? onPanStart;
  final GestureDragUpdateCallback? onPanUpdate;
  final GestureDragEndCallback? onPanEnd;

  @override
  Widget build(BuildContext context) {
    final unlocked = achievement.unlocked;

    final medal = Hero(
      tag: achievementMedalHeroTag(achievement.id),
      child: Material(
        type: MaterialType.transparency,
        child: unlocked
            ? Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.00165)
                  ..rotateY(rotateY),
                child: _FitnessMedal(
                  achievement: achievement,
                  rotateY: rotateY,
                ),
              )
            : AchievementMedalFace(
                achievement: achievement,
                size: 280,
                lineColor: Colors.white.withValues(alpha: 0.72),
              ),
      ),
    );

    return SizedBox(
      width: 320,
      height: 320,
      child: unlocked
          ? GestureDetector(
              onPanStart: onPanStart,
              onPanUpdate: onPanUpdate,
              onPanEnd: onPanEnd,
              child: medal,
            )
          : Center(child: medal),
    );
  }
}

class _FitnessMedal extends StatelessWidget {
  const _FitnessMedal({
    required this.achievement,
    required this.rotateY,
  });

  final AchievementModel achievement;
  final double rotateY;

  static const double size = 300;
  static const double thickness = 18;
  static const int edgeLayers = 12;

  @override
  Widget build(BuildContext context) {
    final accent = achievement.unlocked
        ? const Color(0xFFC9A227)
        : const Color(0xFF6B6B6B);
    final edgeHi = achievement.unlocked
        ? const Color(0xFFF0D78A)
        : Color.lerp(accent, Colors.white, 0.35)!;
    final edgeLo = achievement.unlocked
        ? const Color(0xFF7A5A12)
        : Color.lerp(accent, Colors.black, 0.55)!;

    // Backface culling — arxa yazı iç tərəfdən görünməsin.
    final facing = math.cos(rotateY);
    final showFront = facing > 0.015;
    final showBack = facing < -0.015;

    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned(
          bottom: 28,
          child: Container(
            width: 150,
            height: 22,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.55),
                  blurRadius: 28,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
        ),
        for (var i = 0; i < edgeLayers; i++)
          Transform(
            transform: Matrix4.identity()
              ..translate(
                0.0,
                0.0,
                -thickness / 2 + (i * thickness / (edgeLayers - 1)),
              ),
            child: CustomPaint(
              size: const Size(size, size),
              painter: _MedalEdgePainter(
                accent: accent,
                highlight: edgeHi,
                shadow: edgeLo,
              ),
            ),
          ),
        if (showBack)
          Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..translate(0.0, 0.0, -thickness / 2)
              ..rotateY(math.pi),
            child: _MedalFace(
              achievement: achievement,
              isBack: true,
              size: size,
            ),
          ),
        if (showFront)
          Transform(
            transform: Matrix4.identity()
              ..translate(0.0, 0.0, thickness / 2),
            child: _MedalFace(
              achievement: achievement,
              isBack: false,
              size: size,
            ),
          ),
      ],
    );
  }
}

class _MedalFace extends StatelessWidget {
  const _MedalFace({
    required this.achievement,
    required this.isBack,
    required this.size,
  });

  final AchievementModel achievement;
  final bool isBack;
  final double size;

  String get _earnedDateLabel {
    final raw = Get.isRegistered<UserProgressService>()
        ? Get.find<UserProgressService>().progress.value.lastActiveDate
        : null;
    final parsed = raw != null ? DateTime.tryParse(raw) : null;
    final d = parsed ?? DateTime.now();
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd.$mm.${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final accent =
        achievement.unlocked ? achievement.accent : const Color(0xFF6B6B6B);
    final mono =
        Colors.white.withValues(alpha: achievement.unlocked ? 0.92 : 0.45);
    final backLabel = achievement.unlocked
        ? 'achievement_earned_on'.trParams({'date': _earnedDateLabel})
        : 'achievement_status_locked'.tr;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (isBack)
            CustomPaint(
              size: Size(size, size),
              painter: AchievementMedalFacePainter(
                accent: accent,
                unlocked: achievement.unlocked,
                isBack: true,
              ),
            )
          else
            AchievementMedalGoldFront(
              size: size,
              assetPath: achievementBadgeAsset(achievement.id),
              unlocked: achievement.unlocked,
            ),
          if (isBack) ...[
            CustomPaint(
              size: Size(size, size),
              painter: _MedalArcTextPainter(
                text: backLabel.toUpperCase(),
                color: Colors.white.withValues(alpha: 1),
                fontSize: size * 0.042,
              ),
            ),
            Positioned(
              // Göy kənarın ortası (0.78…0.965 r) → bottom ≈ 0.064*size − logo/2
              bottom: size * 0.024,
              child: AppLogo(
                size: size * 0.08,
                monochrome: true,
                monochromeColor: mono,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Yuxarı kənar boyunca əyri yazı (Fitness medal üslubu).
class _MedalArcTextPainter extends CustomPainter {
  _MedalArcTextPainter({
    required this.text,
    required this.color,
    required this.fontSize,
  });

  final String text;
  final Color color;
  final double fontSize;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    // Daha kənara yaxın yuxarı qövs (rəngli kənarın iç hissəsi).
    // Göy kənarın ortası: (0.78 + 0.965) / 2 * r = 0.8725 * (size/2) = 0.436 * size
    final radius = size.width * 0.436;
    final chars = text.split('');
    if (chars.isEmpty) return;

    final style = TextStyle(
      color: color,
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      letterSpacing: 0.6,
      height: 1,
    );

    final widths = <double>[];
    var total = 0.0;
    for (final ch in chars) {
      final tp = TextPainter(
        text: TextSpan(text: ch, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      widths.add(tp.width);
      total += tp.width;
    }

    // Yuxarı qövs: -sweep/2 … +sweep/2 ətrafında -π/2 (yuxarı).
    final sweep = (total / radius).clamp(0.55, 2.15);
    var angle = -math.pi / 2 - sweep / 2;

    for (var i = 0; i < chars.length; i++) {
      final tp = TextPainter(
        text: TextSpan(text: chars[i], style: style),
        textDirection: TextDirection.ltr,
      )..layout();

      final charAngle = angle + (widths[i] / radius) / 2;
      final pos = Offset(
        center.dx + radius * math.cos(charAngle),
        center.dy + radius * math.sin(charAngle),
      );

      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      // Tangential orientation along the top arc (readable upright).
      canvas.rotate(charAngle + math.pi / 2);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();

      angle += widths[i] / radius;
    }
  }

  @override
  bool shouldRepaint(covariant _MedalArcTextPainter oldDelegate) =>
      oldDelegate.text != text ||
      oldDelegate.color != color ||
      oldDelegate.fontSize != fontSize;
}

class _MedalEdgePainter extends CustomPainter {
  _MedalEdgePainter({
    required this.accent,
    required this.highlight,
    required this.shadow,
  });

  final Color accent;
  final Color highlight;
  final Color shadow;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final inner = r * 0.78;

    final rimPath = Path()
      ..addOval(Rect.fromCircle(center: c, radius: r))
      ..addOval(Rect.fromCircle(center: c, radius: inner))
      ..fillType = PathFillType.evenOdd;

    final body = Paint()
      ..shader = ui.Gradient.linear(
        Offset(c.dx, c.dy - r),
        Offset(c.dx, c.dy + r),
        [highlight, accent, shadow, accent, highlight],
        const [0, 0.22, 0.5, 0.78, 1],
      );
    canvas.drawPath(rimPath, body);

    final lip = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = const Color(0xFFD8D8D8).withValues(alpha: 0.85);
    canvas.drawCircle(c, r - 1.1, lip);
    canvas.drawCircle(
      c,
      inner,
      lip..color = const Color(0xFF9A9A9A),
    );
  }

  @override
  bool shouldRepaint(covariant _MedalEdgePainter oldDelegate) =>
      oldDelegate.accent != accent;
}
