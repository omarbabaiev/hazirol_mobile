import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';

enum SavedCategory { questions, tests, mocks }

extension SavedCategoryX on SavedCategory {
  String get labelKey => switch (this) {
        SavedCategory.questions => 'saved_tab_questions',
        SavedCategory.tests => 'saved_tab_tests',
        SavedCategory.mocks => 'saved_tab_mocks',
      };
}

enum SavedItemType { question, test, mock }

class SavedItem {
  final String id;
  final SavedItemType type;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;

  const SavedItem({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
  });

  SavedCategory get category => switch (type) {
        SavedItemType.question => SavedCategory.questions,
        SavedItemType.test => SavedCategory.tests,
        SavedItemType.mock => SavedCategory.mocks,
      };
}

abstract class SavedMockData {
  static const items = <SavedItem>[
    SavedItem(
      id: 'q_logic_42',
      type: SavedItemType.question,
      title: 'Məntiq sualı #42',
      subtitle: 'Analogiyalar • Orta',
      icon: AppIcons.help,
      accent: AppColors.peach,
    ),
    SavedItem(
      id: 'q_eng_17',
      type: SavedItemType.question,
      title: 'İngilis dili sualı #17',
      subtitle: 'Feil zamanları • Asan',
      icon: AppIcons.help,
      accent: AppColors.lavender,
    ),
    SavedItem(
      id: 'test_logic_8',
      type: SavedItemType.test,
      title: 'Məntiq Testi #8',
      subtitle: '20 sual',
      icon: AppIcons.quiz,
      accent: AppColors.sky,
    ),
    SavedItem(
      id: 'test_eng_5',
      type: SavedItemType.test,
      title: 'İngilis dili Testi #5',
      subtitle: '20 sual',
      icon: AppIcons.quiz,
      accent: AppColors.lavender,
    ),
    SavedItem(
      id: 'mock_mag_2',
      type: SavedItemType.mock,
      title: 'Magistratura Sınaq #2',
      subtitle: '90 dəqiqə · 60 sual',
      icon: AppIcons.grid,
      accent: AppColors.lavender,
    ),
  ];
}
