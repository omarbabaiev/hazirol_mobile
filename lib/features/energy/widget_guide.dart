import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/data/api/api_energy_controller.dart';
import 'package:hazirol_mobile/features/energy/energy_art.dart';
import 'package:hazirol_mobile/features/energy/energy_controller.dart';
import 'package:hazirol_mobile/features/energy/widget_phone.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

Future<void> showWidgetGuide(BuildContext context, EnergyController energy) =>
    Navigator.of(context).push(MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/energy/widget'),
        builder: (_) => WidgetGuide(energy: energy)));

class WidgetGuide extends StatefulWidget {
  const WidgetGuide({super.key, required this.energy});
  final EnergyController energy;
  @override
  State<WidgetGuide> createState() => _WidgetGuideState();
}

class _WidgetGuideState extends State<WidgetGuide>
    with SingleTickerProviderStateMixin {
  static const _channel = MethodChannel('com.hazirol.mobile/widgets');
  late final _motion =
      AnimationController(vsync: this, duration: const Duration(seconds: 8));
  int _step = 0;
  bool _waiting = false;
  bool _busy = false;
  bool _checked = false;
  bool _presented = false;
  bool _android = false;
  bool _reduced = false;
  bool _active = false;

  @override
  void initState() {
    super.initState();
    _active = widget.energy.state.widgetActive;
    widget.energy.addListener(_changed);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _android = defaultTargetPlatform == TargetPlatform.android;
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced) {
      _motion.stop();
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }

  void _changed() {
    final active = widget.energy.state.widgetActive;
    if (active && !_active) {
      _stopGuide();
      AppHaptics.reward();
      Sfx.energyCharge.play();
    }
    setState(() => _active = active);
  }

  Future<void> _stopGuide() async {
    if (_android || !_waiting) return;
    try {
      await _channel.invokeMethod<void>('stopGuide');
    } on Exception {/* Optional PiP */}
  }

  @override
  void dispose() {
    widget.energy.removeListener(_changed);
    _motion.dispose();
    unawaited(_stopGuide());
    super.dispose();
  }

  void _move(int step) {
    if (_waiting) unawaited(_stopGuide());
    setState(() {
      _step = step;
      _waiting = false;
      _checked = false;
      _presented = false;
    });
    _motion.value = 0;
    if (!_reduced) _motion.repeat();
  }

  Future<void> _continue() async {
    if (_busy) return;
    if (_active || !widget.energy.state.widgetOffer) {
      Navigator.pop(context);
      return;
    }
    if (_step < 2) {
      _move(_step + 1);
      return;
    }
    setState(() => _busy = true);
    try {
      if (!_waiting) {
        _waiting = true;
        if (_android || !_reduced) {
          _presented = await _channel.invokeMethod<bool>('showGuide') ?? false;
        }
      } else {
        final energy = widget.energy;
        if (energy is ApiEnergyController) {
          await energy.refreshRemote(force: true);
        } else {
          energy.sync();
        }
        _checked = true;
      }
    } on Exception {
      _presented = false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.energy.state;
    final done = _active || !state.widgetOffer;
    final offer = !done && _step == 0;
    final bonus = state.widgetHourlyBonus;
    final String title;
    final String label;
    String? hint;
    if (done) {
      title = _active ? 'Vidcet aktivdir!' : 'Bonus hazırda bağlıdır';
      if (_active) {
        hint =
            'Hər saat +$bonus enerji qazanacaqsan. İlk bonus bir saat tamam olanda gələcək.';
      }
      label = 'OLDU';
    } else if (offer) {
      title = 'Ana ekrana vidcet əlavə et,';
      label = 'DAVAM ET';
    } else if (_step == 1) {
      title = 'Ana ekranda boş yerə basıb saxla';
      label = 'NÖVBƏTİ';
    } else {
      title = _android
          ? '“Vidcetlər” bölməsindən HazırOl-u seç'
          : '“Düzəliş” → “Vidcet əlavə et” seç və HazırOl-u tap';
      label = _waiting
          ? 'YOXLA'
          : _android
              ? 'VİDCET ƏLAVƏ ET'
              : 'ANA EKRANA KEÇ';
      hint = _checked
          ? 'Vidcet hələ təsdiqlənməyib. Quraşdırmanı və interneti yoxla.'
          : _waiting && _android && _presented
              ? 'Əlavə etməyi təsdiqlə və buraya qayıt.'
              : _waiting
                  ? 'Ana ekrana keç, vidceti əlavə et və HazırOl-a qayıt.'
                  : _android
                      ? null
                      : '“Düzəliş” görünmürsə, “+” düyməsinə toxun.';
    }
    final canGoBack = _step > 0 && !done;
    return PopScope(
        canPop: !canGoBack,
        onPopInvokedWithResult: (popped, _) {
          if (!popped && canGoBack && !_busy) _move(_step - 1);
        },
        child: Scaffold(
            backgroundColor: AppColors.darkBackground,
            body: SafeArea(
                child: Center(
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                            child: Column(children: [
                              SizedBox(
                                  height: 48,
                                  child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: canGoBack
                                          ? BackButton(
                                              onPressed: _busy
                                                  ? null
                                                  : () => _move(_step - 1))
                                          : null)),
                              Expanded(
                                  child: AnimatedSwitcher(
                                duration: _reduced
                                    ? Duration.zero
                                    : const Duration(milliseconds: 290),
                                switchInCurve: Curves.easeOutCubic,
                                transitionBuilder: (child, anim) =>
                                    SlideTransition(
                                        position: Tween(
                                                begin: const Offset(1, 0),
                                                end: Offset.zero)
                                            .animate(anim),
                                        child: child),
                                child: Column(
                                    key: ValueKey(done ? 3 : _step),
                                    children: [
                                      if (offer) const Spacer(),
                                      Flexible(
                                          flex: 4,
                                          fit: FlexFit.loose,
                                          child: Center(
                                              child: SingleChildScrollView(
                                                  child: Column(children: [
                                            Text.rich(
                                                TextSpan(
                                                    text: title,
                                                    children: offer
                                                        ? [
                                                            const TextSpan(
                                                                text:
                                                                    '\nhər saat '),
                                                            TextSpan(
                                                                text:
                                                                    '+$bonus enerji',
                                                                style: const TextStyle(
                                                                    color: EnergyColors
                                                                        .pink)),
                                                            const TextSpan(
                                                                text:
                                                                    ' qazan!'),
                                                          ]
                                                        : null),
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                    fontSize: AppFontSize.xl,
                                                    height: 1.2,
                                                    fontWeight: FontWeight.w700,
                                                    color: Colors.white)),
                                            if (hint != null)
                                              Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                          top: 10),
                                                  child: Text(hint,
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: const TextStyle(
                                                          color:
                                                              Color(0xffc4d6de),
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          fontSize: AppFontSize.md))),
                                          ])))),
                                      Expanded(
                                        flex: offer ? 9 : 13,
                                        child: Padding(
                                            padding: const EdgeInsets.fromLTRB(
                                                20, 8, 20, 24),
                                            child: Center(
                                                child: RepaintBoundary(
                                                    child: AnimatedBuilder(
                                                        animation: _motion,
                                                        builder: (context, _) {
                                                          final time =
                                                              _motion.value * 8;
                                                          return WidgetPhone(
                                                              offer:
                                                                  offer || done,
                                                              android: _android,
                                                              bonus: bonus,
                                                              seconds: _reduced
                                                                  ? (_step == 1
                                                                      ? 0.85
                                                                      : 3.7)
                                                                  : offer ||
                                                                          done
                                                                      ? time
                                                                      : _step ==
                                                                              1
                                                                          ? time %
                                                                              2.6
                                                                          : 2.25 +
                                                                              time % 5.75);
                                                        })))),
                                      ),
                                    ]),
                              )),
                              TactileButton(
                                  label: _busy ? 'GÖZLƏ…' : label,
                                  onPressed: _busy ? null : _continue,
                                  backgroundColor: const Color(0xff48bafa),
                                  foregroundColor: AppColors.darkBackground,
                                  shadowColor: const Color(0xff168ac7)),
                              if (offer || _waiting && !done)
                                Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: TextButton(
                                        onPressed: _busy
                                            ? null
                                            : () => Navigator.pop(context),
                                        child: const Text('İNDİ YOX',
                                            style: TextStyle(
                                                color: Color(0xff65caff),
                                                fontWeight: FontWeight.w700)))),
                            ])))))));
  }
}
