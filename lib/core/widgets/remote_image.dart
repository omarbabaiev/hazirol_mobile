import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/fade_image.dart';

/// Question or option image from a temporary URL returned by the API.
/// Supports tap-to-zoom fullscreen lightbox with pinch gestures.
class RemoteImage extends StatelessWidget {
  const RemoteImage({
    super.key,
    required this.url,
    this.maxHeight = 180,
    this.enableZoom = true,
  });

  final String? url;
  final double maxHeight;
  final bool enableZoom;

  @override
  Widget build(BuildContext context) {
    final source = url?.trim() ?? '';
    if (source.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final targetCacheHeight = maxHeight > 0 ? (maxHeight * dpr).round() : null;

    final imageWidget = ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        source,
        height: maxHeight,
        width: double.infinity,
        fit: BoxFit.contain,
        cacheHeight: targetCacheHeight,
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
    );

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: enableZoom
          ? GestureDetector(
              onTap: () => showImageLightbox(context, source),
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  imageWidget,
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(AppIcons.search, size: 11, color: Colors.white),
                          SizedBox(width: 3),
                          Text(
                            'Zoom',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            )
          : imageWidget,
    );
  }
}

/// Fullscreen lightbox with InteractiveViewer for smooth pinch-to-zoom.
void showImageLightbox(BuildContext context, String imageUrl) {
  HapticHelper.light();
  showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.92),
    builder: (dialogCtx) => Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Center(
            child: InteractiveViewer(
              minScale: 0.8,
              maxScale: 5.0,
              clipBehavior: Clip.none,
              child: Image.network(
                imageUrl,
                fit: BoxFit.contain,
                frameBuilder: fadeImageFrame,
                errorBuilder: (_, __, ___) => const Icon(
                  AppIcons.close,
                  color: Colors.white54,
                  size: 48,
                ),
              ),
            ),
          ),
          Positioned(
            top: MediaQuery.paddingOf(dialogCtx).top + 10,
            right: 16,
            child: IconButton(
              icon: const Icon(AppIcons.close, color: Colors.white, size: 28),
              onPressed: () => Navigator.of(dialogCtx).pop(),
            ),
          ),
        ],
      ),
    ),
  );
}
