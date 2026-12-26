import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// Maps a subject `iconKey` from the catalog to a Duolingo-style SVG asset.
String subjectSvgFor(String iconKey) {
  return switch (iconKey) {
    'cpu' => AppIconAssets.subjectInformatics,
    'shapes' => AppIconAssets.subjectLogic,
    'book' => AppIconAssets.subjectAzerbaijani,
    'language' => AppIconAssets.subjectEnglish,
    'graduation' || 'general' => AppIconAssets.subjectGeneral,
    _ => AppIconAssets.subjectGeneral,
  };
}

/// Maps a subject `iconKey` from the catalog to a crisp Duotone vector icon.
IconData subjectIconFor(String iconKey) {
  return switch (iconKey) {
    'cpu' => PhosphorIconsDuotone.cpu,
    'shapes' => PhosphorIconsDuotone.shapes,
    'book' => PhosphorIconsDuotone.bookBookmark,
    'language' => PhosphorIconsDuotone.translate,
    'graduation' || 'general' => PhosphorIconsDuotone.graduationCap,
    _ => PhosphorIconsDuotone.graduationCap,
  };
}

class SubjectVisualSpec {
  const SubjectVisualSpec({
    required this.accentKey,
    required this.iconKey,
    required this.description,
  });

  final String accentKey;
  final String iconKey;
  final String description;
}

class TrackVisualSpec {
  const TrackVisualSpec({
    required this.accentKey,
    required this.iconKey,
    required this.subtitle,
  });

  final String accentKey;
  final String iconKey;
  final String subtitle;
}

abstract final class CatalogVisuals {
  static const _accentCycle = ['logic', 'informatics', 'azerbaijani', 'english'];
  static const _iconCycle = ['shapes', 'cpu', 'book', 'language'];

  static SubjectVisualSpec resolveSubject({
    required String code,
    required String name,
    int ordinal = 0,
  }) {
    final hay = '${code}_$name'.toLowerCase();
    if (_hasAny(hay, const ['logic', 'məntiq', 'mentiq', 'riyaz', 'math'])) {
      return const SubjectVisualSpec(
        accentKey: 'logic',
        iconKey: 'shapes',
        description: 'Ardıcıllıqlar, məntiqi nəticələr və sürətli düşüncə',
      );
    }
    if (_hasAny(hay, const ['inform', 'comp', 'kod', 'it'])) {
      return const SubjectVisualSpec(
        accentKey: 'informatics',
        iconKey: 'cpu',
        description: 'Say sistemləri, alqoritmlər, şəbəkə və ofis proqramları',
      );
    }
    if (_hasAny(hay, const ['azer', 'azər', 'qanun', 'law', 'tarix', 'hist'])) {
      return const SubjectVisualSpec(
        accentKey: 'azerbaijani',
        iconKey: 'book',
        description: 'Mətn təhlili, qrammatika və əsas qaydalar',
      );
    }
    if (_hasAny(hay, const ['eng', 'ingilis', 'xarici', 'foreign', 'rus', 'fran'])) {
      return const SubjectVisualSpec(
        accentKey: 'english',
        iconKey: 'language',
        description: 'Söz ehtiyatı, zamanlar və oxuyub-anlama məşqləri',
      );
    }
    final index = ordinal.abs() % _accentCycle.length;
    return SubjectVisualSpec(
      accentKey: _accentCycle[index],
      iconKey: _iconCycle[index],
      description: '$name üzrə mövzuları addım-addım mənimsə.',
    );
  }

  static TrackVisualSpec resolveTrack({
    required String code,
    required String name,
    int ordinal = 0,
  }) {
    final hay = '${code}_$name'.toLowerCase();
    if (_hasAny(hay, const ['magistr', 'master', 'mba'])) {
      return const TrackVisualSpec(
        accentKey: 'general',
        iconKey: 'graduation',
        subtitle: 'Məntiq, İnformatika və Xarici dil üzrə sürətli hazırlıq',
      );
    }
    if (_hasAny(hay, const ['dovlet', 'dövlət', 'qulluq', 'dq', 'civil'])) {
      return const TrackVisualSpec(
        accentKey: 'logic',
        iconKey: 'shapes',
        subtitle: 'Qanunvericilik, məntiq, informatika və Azərbaycan dili',
      );
    }
    if (_hasAny(hay, const ['abitur', 'bakalavr', 'dim', 'bachelor'])) {
      return const TrackVisualSpec(
        accentKey: 'azerbaijani',
        iconKey: 'book',
        subtitle: 'Buraxılış və blok imtahanlarına addım-addım hazırlıq',
      );
    }
    if (_hasAny(hay, const ['miq', 'muellim', 'müəllim', 'teacher'])) {
      return const TrackVisualSpec(
        accentKey: 'english',
        iconKey: 'language',
        subtitle: 'Kurikulum, metodika və məntiqi təfəkkür məşqləri',
      );
    }
    if (_hasAny(hay, const ['suruc', 'sürüc', 'driv', 'neqliyyat'])) {
      return const TrackVisualSpec(
        accentKey: 'azerbaijani',
        iconKey: 'shapes',
        subtitle: 'Yol nişanları, qaydalar və sürücülük imtahanına hazırlıq',
      );
    }
    final index = ordinal.abs() % _accentCycle.length;
    return TrackVisualSpec(
      accentKey: _accentCycle[index],
      iconKey: _iconCycle[index],
      subtitle: '$name istiqaməti üzrə imtahan hazırlığı',
    );
  }

  static bool _hasAny(String hay, List<String> keys) {
    for (final k in keys) {
      if (hay.contains(k)) return true;
    }
    return false;
  }
}
