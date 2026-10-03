import 'package:flutter/material.dart';
import 'package:hazirol_mobile/modules/subjects/subjects_models.dart';

class SubjectsStarsRow extends StatelessWidget {
  const SubjectsStarsRow({
    super.key,
    required this.filled,
    this.size = 14,
    this.max = SubjectsVisuals.maxStars,
  });

  static const assetPath = 'assets/images/star.png';

  /// Grayscale matrix so empty stars don't keep the gold look.
  static const _greyscale = ColorFilter.matrix(<double>[
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ]);

  final int filled;
  final double size;
  final int max;

  @override
  Widget build(BuildContext context) {
    final count = filled.clamp(0, max);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(max, (i) {
        final isOn = i < count;
        final star = Image.asset(
          assetPath,
          width: size,
          height: size,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
        );

        return Padding(
          padding: EdgeInsets.only(left: i == 0 ? 0 : size * 0.18),
          child: isOn
              ? star
              : Opacity(
                  opacity: 0.28,
                  child: ColorFiltered(
                    colorFilter: _greyscale,
                    child: star,
                  ),
                ),
        );
      }),
    );
  }
}
