import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_option_card.dart';

class FeedQuestion extends StatefulWidget {
  const FeedQuestion({super.key});

  @override
  State<FeedQuestion> createState() => _FeedQuestionState();
}

class _FeedQuestionState extends State<FeedQuestion> {
  static const answers = ['3', '4', '5', '6'];
  static const correct = 2;
  int? selected;
  bool checked = false;
  bool rewarded = false;
  bool showReward = false;

  void check() {
    setState(() {
      checked = true;
      showReward = selected == correct && !rewarded;
      if (showReward) rewarded = true;
    });
  }

  OptionCardState optionState(int index) {
    if (checked) {
      if (index == correct) return OptionCardState.correct;
      if (index == selected) return OptionCardState.incorrect;
      return OptionCardState.dimmed;
    }
    return index == selected ? OptionCardState.selected : OptionCardState.idle;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final right = selected == correct;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var i = 0; i < answers.length; i++)
        Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TactileOptionCard(
              labelId: 'ABCD'[i],
              text: answers[i],
              state: optionState(i),
              onTap: checked ? null : () => setState(() => selected = i),
            )),
      const SizedBox(height: 12),
      if (!checked)
        TactileButton(
            label: 'Yoxla', onPressed: selected == null ? null : check)
      else ...[
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.75, end: 1),
          curve: Curves.easeOutBack,
          duration: const Duration(milliseconds: 380),
          builder: (_, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: right ? p.successTint : p.errorTint,
                borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(right ? 'Əla, düzdür!' : 'Doğru cavab 5-dir',
                        style: Theme.of(context).textTheme.titleMedium),
                    const Text('x = (16 − 6) ÷ 2 = 5'),
                  ])),
              if (showReward)
                const Chip(
                    label: Text('+5 XP',
                        style: TextStyle(
                            color: AppColors.lightText,
                            fontWeight: FontWeight.bold)),
                    backgroundColor: AppColors.primary,
                    side: BorderSide.none),
            ]),
          ),
        ),
        TextButton(
            style: TextButton.styleFrom(foregroundColor: p.ink),
            onPressed: () => setState(() {
                  selected = null;
                  checked = false;
                }),
            child: const Text('Yenidən həll et')),
      ],
    ]);
  }
}

class FeedQuestionPrompt extends StatelessWidget {
  const FeedQuestionPrompt({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: p.questionBackground, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Riyaziyyat · Orta',
              style:
                  TextStyle(color: p.questionInk, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text('2x + 6 = 16 olarsa, x neçədir?',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: p.questionInk, fontWeight: FontWeight.w700)),
        ])),
        Image.asset('assets/images/mascot_fox_study.png',
            width: 76, height: 76),
      ]),
    );
  }
}
