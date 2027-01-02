import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

/// An illustration of the notification, before the user opts in.
class EveningReminderArt extends StatelessWidget {
  const EveningReminderArt({super.key, this.timeLabel = '20:00'});

  final String timeLabel;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: SizedBox(
        height: (MediaQuery.sizeOf(context).height * .39).clamp(190, 340),
        child: FittedBox(
          child: SizedBox(
            width: 320,
            height: 310,
            child: Stack(alignment: Alignment.topCenter, children: [
              Container(
                width: 264,
                height: 276,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(44),
                  border: Border.all(color: const Color(0xff859ee0), width: 6),
                  gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xff546cc7),
                        Color(0xff252958),
                        Color(0xff141b39)
                      ]),
                  boxShadow: const [
                    BoxShadow(color: Color(0xff424d91), offset: Offset(0, 6))
                  ],
                ),
              ),
              const Positioned(
                  top: 18,
                  left: 56,
                  child: Icon(Icons.nightlight_round,
                      color: Color(0xffffdf89), size: 32)),
              for (final point in const [
                Offset(15, 68),
                Offset(270, 17),
                Offset(234, 36),
                Offset(63, 158),
                Offset(246, 181)
              ])
                Positioned(
                    left: point.dx,
                    top: point.dy,
                    child: const Icon(Icons.auto_awesome_rounded,
                        color: Color(0xffffdf89), size: 21)),
              Positioned(
                  top: 20,
                  child: Container(
                      width: 68,
                      height: 9,
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: const Color(0xff242953)))),
              Positioned(
                  top: 64,
                  child: TweenAnimationBuilder<double>(
                      duration: reduced
                          ? Duration.zero
                          : const Duration(milliseconds: 780),
                      tween: Tween(begin: reduced ? 1.0 : 0.0, end: 1.0),
                      curve: Curves.easeOutBack,
                      builder: (_, v, child) => Transform.translate(
                          offset: Offset(0, -26 * (1 - v)),
                          child: Opacity(opacity: v.clamp(0, 1), child: child)),
                      child: Container(
                        width: 234,
                        height: 80,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                            color: const Color(0xffeff3ff),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: const [
                              BoxShadow(
                                  color: Color(0xff95a5e4),
                                  offset: Offset(0, 4))
                            ]),
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(children: [
                              Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(timeLabel,
                                        style: const TextStyle(
                                            color: Color(0xff252958),
                                            fontSize: AppFontSize.xxl,
                                            fontWeight: FontWeight.w700,
                                            height: 1.1,
                                            fontFeatures: [
                                              FontFeature.tabularFigures()
                                            ])),
                                    const Text('İzi ilə məşq vaxtıdır',
                                        style: TextStyle(
                                            color: Color(0xff49568e),
                                            fontSize: AppFontSize.md,
                                            fontWeight: FontWeight.w600)),
                                  ]),
                              const SizedBox(width: 16),
                              const CircleAvatar(
                                  backgroundColor: Color(0xffff9034),
                                  child: Icon(
                                      Icons.notifications_active_rounded,
                                      color: Colors.white)),
                            ])),
                      ))),
              const Positioned(
                  bottom: 0,
                  left: 40,
                  child: HazirolMascot(
                      mood: MascotMood.sleeping,
                      size: 160,
                      showShadowPad: false)),
              const Positioned(
                  bottom: 10,
                  right: 43,
                  child: RewardAnimation(RewardMotion.repair, size: 108)),
            ]),
          ),
        ),
      ),
    );
  }
}
