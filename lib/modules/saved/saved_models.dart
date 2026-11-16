import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/data/models/content_models.dart';

enum SavedCategory { questions, tests, mocks }

extension SavedCategoryX on SavedCategory {
  String get labelKey => switch (this) {
        SavedCategory.questions => 'saved_tab_questions',
        SavedCategory.tests => 'saved_tab_tests',
        SavedCategory.mocks => 'saved_tab_mocks',
      };

  /// Backend saved type (`SavedTypes`).
  String get apiType => switch (this) {
        SavedCategory.questions => SavedTypes.question,
        SavedCategory.tests => SavedTypes.topicQuiz,
        SavedCategory.mocks => SavedTypes.mock,
      };

  IconData get icon => switch (this) {
        SavedCategory.questions => AppIcons.help,
        SavedCategory.tests => AppIcons.quiz,
        SavedCategory.mocks => AppIcons.grid,
      };

  Color get accent => switch (this) {
        SavedCategory.questions => AppColors.peach,
        SavedCategory.tests => AppColors.sky,
        SavedCategory.mocks => AppColors.lavender,
      };

  int get titleMaxLines => switch (this) {
        SavedCategory.questions => 3,
        SavedCategory.tests || SavedCategory.mocks => 2,
      };
}
