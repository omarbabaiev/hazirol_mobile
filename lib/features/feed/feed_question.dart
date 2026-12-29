import 'package:flutter/material.dart';
import 'package:hazirol_mobile/features/feed/question_image_card.dart';

/// Demo-mode shared question rendered automatically as a non-interactive image card.
class FeedQuestion extends StatelessWidget {
  const FeedQuestion({super.key});

  static const prompt = '2x + 6 = 16 olarsa, x neçədir?';
  static const options = [
    QuestionCardOption(label: 'A', text: '3'),
    QuestionCardOption(label: 'B', text: '4'),
    QuestionCardOption(label: 'C', text: '5'),
    QuestionCardOption(label: 'D', text: '6'),
  ];

  @override
  Widget build(BuildContext context) {
    return const QuestionImageCard(
      cacheKey: 'demo_question_1',
      badgeText: 'Riyaziyyat · Orta',
      prompt: prompt,
      options: options,
    );
  }
}
