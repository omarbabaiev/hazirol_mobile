import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_share.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';

void shareResult(
    BuildContext context, QuizAttemptResult result, String subjectName) {
  final detail =
      '${result.correctCount}/${result.totalCount} düzgün · ${result.scorePercent}%';
  final name =
      AppScope.maybeOf(context)?.authRepository.currentUser?.name ?? '';
  const image = AssetImage('assets/images/izi_map_star.png');
  showIziShare(context,
      heading: 'Nəticəni paylaş',
      title: name.isEmpty ? subjectName : '$name · $subjectName',
      detail: '${result.quizTitle}\n$detail',
      images: const [image],
      art: const Image(image: image, height: 112),
      message: 'HazırOl · $subjectName · $detail');
}
