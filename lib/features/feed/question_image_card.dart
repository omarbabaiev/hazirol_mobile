import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/network_image_view.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

/// Tiny question option DTO for rendering auto-generated question image cards.
class QuestionCardOption {
  const QuestionCardOption({
    required this.label,
    required this.text,
    this.imageUrl,
  });

  final String label;
  final String text;
  final String? imageUrl;
}

/// LRU cache holding rasterized question card PNG/image bytes in memory so
/// feed scrolling renders auto-generated API questions like lightweight cached
/// images without re-laying out typography every frame.
class _QuestionCardImageCache {
  static const _maxEntries = 32;
  static final _entries = <String, ui.Image>{};

  static ui.Image? get(String key) {
    final hit = _entries.remove(key);
    if (hit != null) {
      _entries[key] = hit;
    }
    return hit;
  }

  static void put(String key, ui.Image image) {
    final existing = _entries.remove(key);
    if (existing != null && !identical(existing, image)) {
      existing.dispose();
    }
    _entries[key] = image;
    while (_entries.length > _maxEntries) {
      final oldestKey = _entries.keys.first;
      _entries.remove(oldestKey)?.dispose();
    }
  }
}

/// Automatically renders an API question as a non-interactive, HazırOl-branded
/// **image card** (never leaks correct answers or explanations).
///
/// Once laid out (and without pending remote images), the card is rasterized
/// once into an LRU `ui.Image` cache so scrolling stays locked at 60/120fps.
/// Tapping opens a zoomable full-screen image preview — no quiz solving inside
/// the feed.
class QuestionImageCard extends StatefulWidget {
  const QuestionImageCard({
    super.key,
    required this.cacheKey,
    required this.prompt,
    required this.options,
    this.imageUrl,
    this.badgeText,
    this.allowPreview = true,
  });

  final String cacheKey;
  final String prompt;
  final List<QuestionCardOption> options;
  final String? imageUrl;
  final String? badgeText;
  final bool allowPreview;

  @override
  State<QuestionImageCard> createState() => _QuestionImageCardState();
}

class _QuestionImageCardState extends State<QuestionImageCard> {
  final _boundaryKey = GlobalKey();
  ui.Image? _cached;
  bool _capturing = false;
  int _loadedImages = 0;

  int get _expectedImages {
    var count = 0;
    if (widget.imageUrl?.trim().isNotEmpty == true) count++;
    for (final opt in widget.options) {
      if (opt.imageUrl?.trim().isNotEmpty == true) count++;
    }
    return count;
  }

  String get _fullCacheKey =>
      '${widget.cacheKey}|${widget.prompt}|${widget.badgeText ?? ''}|${widget.options.length}';

  @override
  void initState() {
    super.initState();
    _cached = _QuestionCardImageCache.get(_fullCacheKey);
    if (_cached == null && _expectedImages == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _captureOnce());
    }
  }

  @override
  void didUpdateWidget(covariant QuestionImageCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cacheKey != widget.cacheKey ||
        oldWidget.prompt != widget.prompt) {
      _loadedImages = 0;
      _cached = _QuestionCardImageCache.get(_fullCacheKey);
      if (_cached == null && _expectedImages == 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _captureOnce());
      }
    }
  }

  void _onNetworkImageLoaded() {
    _loadedImages++;
    if (_loadedImages >= _expectedImages && _cached == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _captureOnce());
    }
  }

  Future<void> _captureOnce() async {
    if (!mounted || _capturing || _cached != null) return;
    final ctx = _boundaryKey.currentContext;
    if (ctx == null) return;
    final ro = ctx.findRenderObject();
    if (ro is! RenderRepaintBoundary || ro.size.isEmpty) return;
    _capturing = true;
    try {
      final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 2.5);
      final image = await ro.toImage(pixelRatio: dpr);
      if (!mounted) {
        image.dispose();
        return;
      }
      _QuestionCardImageCache.put(_fullCacheKey, image);
      setState(() => _cached = image);
    } catch (_) {
      // Keep the GPU-cached RepaintBoundary card if rasterization fails.
    } finally {
      _capturing = false;
    }
  }

  void _openPreview() {
    if (!widget.allowPreview) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _QuestionImagePreviewScreen(
          cached: _cached,
          cardBuilder: () => QuestionCardSurface(
            prompt: widget.prompt,
            options: widget.options,
            imageUrl: widget.imageUrl,
            badgeText: widget.badgeText,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (_cached != null) {
      body = ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Semantics(
          image: true,
          label: 'Sual şəkli: ${widget.prompt}',
          child: RawImage(
            image: _cached,
            fit: BoxFit.fitWidth,
            width: double.infinity,
            filterQuality: FilterQuality.medium,
          ),
        ),
      );
    } else {
      body = RepaintBoundary(
        key: _boundaryKey,
        child: QuestionCardSurface(
          prompt: widget.prompt,
          options: widget.options,
          imageUrl: widget.imageUrl,
          badgeText: widget.badgeText,
          onImageLoaded: _onNetworkImageLoaded,
        ),
      );
    }

    if (!widget.allowPreview) return body;
    return GestureDetector(
      onTap: _openPreview,
      child: body,
    );
  }
}

/// Visual layout shared by the feed's auto-rendered image card and external PNG
/// sharing (`showIziShare`). Never includes answers or explanations.
class QuestionCardSurface extends StatelessWidget {
  const QuestionCardSurface({
    super.key,
    required this.prompt,
    required this.options,
    this.imageUrl,
    this.badgeText,
    this.onImageLoaded,
    this.fixedWidth,
  });

  final String prompt;
  final List<QuestionCardOption> options;
  final String? imageUrl;
  final String? badgeText;
  final VoidCallback? onImageLoaded;
  final double? fixedWidth;

  @override
  Widget build(BuildContext context) {
    final inner = Container(
      width: fixedWidth,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF6DF), Color(0xFFFFEAB8)],
        ),
        border: Border.all(color: const Color(0xFFFFD885), width: 2),
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Image.asset(
                'assets/images/izi_face.png',
                height: 26,
                cacheHeight: 78,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  badgeText?.trim().isNotEmpty == true
                      ? badgeText!.trim()
                      : 'HazırOl · Sual',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFB35E00),
                    fontSize: AppFontSize.sm,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'IziRounded',
                  ),
                ),
              ),
              const Text(
                'İzi',
                style: TextStyle(
                  color: AppColors.iziOrange,
                  fontSize: AppFontSize.lg,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'IziRounded',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFFFDF99), width: 1.8),
              boxShadow: const [
                BoxShadow(color: Color(0x33B37A00), offset: Offset(0, 3)),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  prompt,
                  style: const TextStyle(
                    color: AppColors.lightText,
                    fontSize: AppFontSize.md,
                    height: 1.32,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'IziRounded',
                  ),
                ),
                if (imageUrl?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 10),
                  NetworkImageView(
                    url: imageUrl,
                    maxHeight: 170,
                    borderRadius: 12,
                    onLoaded: onImageLoaded,
                  ),
                ],
                if (options.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  for (final opt in options)
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBF0),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFFFE5B0),
                          width: 1.4,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.primaryLight,
                            ),
                            child: Text(
                              opt.label,
                              style: const TextStyle(
                                color: AppColors.lightText,
                                fontSize: AppFontSize.sm,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'IziRounded',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              opt.text,
                              style: const TextStyle(
                                color: AppColors.lightText,
                                fontSize: AppFontSize.sm,
                                height: 1.25,
                                fontWeight: FontWeight.w600,
                                fontFamily: 'IziRounded',
                              ),
                            ),
                          ),
                          if (opt.imageUrl?.trim().isNotEmpty == true)
                            Flexible(
                              child: NetworkImageView(
                                url: opt.imageUrl,
                                maxHeight: 52,
                                borderRadius: 8,
                                onLoaded: onImageLoaded,
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
    return MediaQuery.withNoTextScaling(child: inner);
  }
}

class _QuestionImagePreviewScreen extends StatelessWidget {
  const _QuestionImagePreviewScreen({
    required this.cached,
    required this.cardBuilder,
  });

  final ui.Image? cached;
  final Widget Function() cardBuilder;

  @override
  Widget build(BuildContext context) {
    final content = cached != null
        ? ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: RawImage(
              image: cached,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
          )
        : cardBuilder();
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        leading: const IziCloseButton(tooltip: 'Bağla'),
        title: const Text('Sual', style: TextStyle(color: Colors.white)),
      ),
      body: SafeArea(
        child: Center(
          child: InteractiveViewer(
            minScale: 1,
            maxScale: 3.5,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}
