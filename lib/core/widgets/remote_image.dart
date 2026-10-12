import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/widgets/fade_image.dart';

/// Question or option image from a temporary URL returned by the API.
class RemoteImage extends StatelessWidget {
  const RemoteImage({super.key, required this.url, this.maxHeight = 180});

  final String? url;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final source = url?.trim() ?? '';
    if (source.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          source,
          height: maxHeight,
          width: double.infinity,
          fit: BoxFit.contain,
          frameBuilder: fadeImageFrame,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          loadingBuilder: (context, child, progress) {
            return Stack(
              alignment: Alignment.center,
              children: [
                child,
                if (progress != null)
                  SizedBox(
                    height: 72,
                    width: double.infinity,
                    child: Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.primary,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
