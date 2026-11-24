import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/fade_image.dart';

/// Question or option image from a temporary URL returned by the API.
/// Supports tap-to-zoom fullscreen lightbox with pinch/double-tap gestures
/// and graceful tap-to-retry on network error.
class RemoteImage extends StatefulWidget {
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
  State<RemoteImage> createState() => _RemoteImageState();
}

class _RemoteImageState extends State<RemoteImage> {
  int _retryCount = 0;

  void _retry(String source) {
    HapticHelper.selection();
    PaintingBinding.instance.imageCache.evict(NetworkImage(source));
    setState(() {
      _retryCount++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final source = widget.url?.trim() ?? '';
    if (source.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final targetCacheHeight =
        widget.maxHeight > 0 ? (widget.maxHeight * dpr).round() : null;

    final imageWidget = ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        source,
        key: ValueKey('${source}_$_retryCount'),
        height: widget.maxHeight,
        width: double.infinity,
        fit: BoxFit.contain,
        cacheHeight: targetCacheHeight,
        frameBuilder: fadeImageFrame,
        errorBuilder: (_, __, ___) => Container(
          height: widget.maxHeight,
          width: double.infinity,
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkInput : AppColors.lightInput,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.border(isDark),
              width: 1,
            ),
          ),
          child: Center(
            child: InkWell(
              onTap: () => _retry(source),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.refresh,
                      size: 22,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'image_retry_load'.tr,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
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
      child: widget.enableZoom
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
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(AppIcons.search, size: 12, color: Colors.white),
                          const SizedBox(width: 4),
                          Text(
                            'image_zoom'.tr,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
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

/// Fullscreen lightbox with InteractiveViewer for smooth pinch and double-tap zoom.
void showImageLightbox(BuildContext context, String imageUrl) {
  HapticHelper.light();
  showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.94),
    builder: (dialogCtx) => _ImageLightboxDialog(imageUrl: imageUrl),
  );
}

class _ImageLightboxDialog extends StatefulWidget {
  const _ImageLightboxDialog({required this.imageUrl});

  final String imageUrl;

  @override
  State<_ImageLightboxDialog> createState() => _ImageLightboxDialogState();
}

class _ImageLightboxDialogState extends State<_ImageLightboxDialog> {
  final TransformationController _transformController =
      TransformationController();
  TapDownDetails? _doubleTapDetails;
  int _retryKey = 0;

  void _handleDoubleTap() {
    HapticHelper.selection();
    if (_transformController.value != Matrix4.identity()) {
      _transformController.value = Matrix4.identity();
    } else {
      final position = _doubleTapDetails?.localPosition ?? Offset.zero;
      _transformController.value = Matrix4.identity()
        ..translate(-position.dx * 1.5, -position.dy * 1.5)
        ..scale(2.5);
    }
  }

  void _zoomIn() {
    HapticHelper.selection();
    final currentScale = _transformController.value.getMaxScaleOnAxis();
    final newScale = (currentScale * 1.4).clamp(0.8, 5.0);
    _transformController.value = Matrix4.identity()..scale(newScale);
  }

  void _zoomOut() {
    HapticHelper.selection();
    final currentScale = _transformController.value.getMaxScaleOnAxis();
    final newScale = (currentScale / 1.4).clamp(0.8, 5.0);
    _transformController.value = Matrix4.identity()..scale(newScale);
  }

  void _resetZoom() {
    HapticHelper.selection();
    _transformController.value = Matrix4.identity();
  }

  void _retry() {
    HapticHelper.selection();
    PaintingBinding.instance.imageCache.evict(NetworkImage(widget.imageUrl));
    setState(() {
      _retryKey++;
    });
  }

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          GestureDetector(
            onDoubleTapDown: (d) => _doubleTapDetails = d,
            onDoubleTap: _handleDoubleTap,
            child: Center(
              child: InteractiveViewer(
                transformationController: _transformController,
                minScale: 0.8,
                maxScale: 5.0,
                clipBehavior: Clip.none,
                child: Image.network(
                  widget.imageUrl,
                  key: ValueKey('${widget.imageUrl}_$_retryKey'),
                  fit: BoxFit.contain,
                  frameBuilder: fadeImageFrame,
                  errorBuilder: (_, __, ___) => Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          AppIcons.danger,
                          color: Colors.white70,
                          size: 44,
                        ),
                        const SizedBox(height: 12),
                        TextButton.icon(
                          onPressed: _retry,
                          icon: const Icon(Icons.refresh, color: Colors.white),
                          label: Text(
                            'image_retry_load'.tr,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 10,
            right: 16,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(AppIcons.close, color: Colors.white, size: 26),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
          Positioned(
            bottom: MediaQuery.paddingOf(context).bottom + 20,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.zoom_out, color: Colors.white, size: 22),
                      tooltip: 'Zoom Out',
                      onPressed: _zoomOut,
                    ),
                    IconButton(
                      icon: const Icon(Icons.restart_alt, color: Colors.white, size: 20),
                      tooltip: 'Reset',
                      onPressed: _resetZoom,
                    ),
                    IconButton(
                      icon: const Icon(Icons.zoom_in, color: Colors.white, size: 22),
                      tooltip: 'Zoom In',
                      onPressed: _zoomIn,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
