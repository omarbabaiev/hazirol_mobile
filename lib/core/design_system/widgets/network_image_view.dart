import 'dart:async';

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// Renders a question or option image safely from either a presigned URL or a
/// backend-relative API path, with retry UI, optional lightbox zoom, and
/// same-origin bearer authentication.
class NetworkImageView extends StatefulWidget {
  const NetworkImageView({
    super.key,
    required this.url,
    this.onLoaded,
    this.maxHeight = 200,
    this.borderRadius = AppRadius.md,
    this.enableZoom = true,
    this.semanticLabel = 'Sual şəkli',
  });

  final String? url;
  final VoidCallback? onLoaded;
  final double maxHeight;
  final double borderRadius;
  final bool enableZoom;
  final String semanticLabel;

  /// Resolves relative backend URLs and checks scheme safety (`http`/`https`).
  static Uri? resolveUri(String? rawUrl) {
    final trimmed = rawUrl?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final parsed = Uri.tryParse(trimmed);
    if (parsed == null) return null;

    Uri resolved;
    if (parsed.hasScheme) {
      resolved = parsed;
    } else {
      var base = ApiConstants.baseUrl.trim();
      while (base.endsWith('/')) {
        base = base.substring(0, base.length - 1);
      }
      final baseUri = Uri.tryParse(base);
      if (baseUri == null) return null;
      resolved = baseUri.resolveUri(parsed);
    }

    final scheme = resolved.scheme.toLowerCase();
    if (kReleaseMode) {
      if (scheme != 'https') return null;
    } else if (scheme != 'https' && scheme != 'http') {
      return null;
    }
    if (resolved.host.isEmpty || resolved.userInfo.isNotEmpty) return null;
    return resolved;
  }

  /// Sends `Authorization` ONLY to the trusted API origin (never to S3/CDN URLs).
  static Map<String, String>? headersFor(BuildContext context, Uri uri) {
    final baseUri = Uri.tryParse(ApiConstants.baseUrl.trim());
    if (baseUri == null) return null;
    final sameOrigin = baseUri.scheme.toLowerCase() == uri.scheme.toLowerCase() &&
        baseUri.host.toLowerCase() == uri.host.toLowerCase() &&
        baseUri.port == uri.port;
    if (!sameOrigin) return null;

    final deps = AppScope.maybeOf(context);
    final auth = deps?.authRepository;
    if (auth is ApiAuthRepository) {
      final token = auth.accessToken;
      if (token != null && token.isNotEmpty) {
        return {'Authorization': 'Bearer $token'};
      }
    }
    return null;
  }

  @override
  State<NetworkImageView> createState() => _NetworkImageViewState();
}

class _NetworkImageViewState extends State<NetworkImageView> {
  int _retryCount = 0;
  bool _didAutoRefresh = false;

  Future<void> _retry(Uri uri, Map<String, String>? headers) async {
    PaintingBinding.instance.imageCache.evict(
      NetworkImage(uri.toString(), headers: headers),
    );
    final auth = AppScope.maybeOf(context)?.authRepository;
    if (headers != null && auth is ApiAuthRepository && auth.hasRefreshToken) {
      await auth.ensureValidAccessToken();
    }
    if (!mounted) return;
    setState(() => _retryCount++);
  }

  void _maybeRefreshAndRetry(Uri uri, Map<String, String>? headers) {
    if (_didAutoRefresh || headers == null) return;
    final auth = AppScope.maybeOf(context)?.authRepository;
    if (auth is! ApiAuthRepository ||
        !auth.hasRefreshToken ||
        !auth.isAccessTokenExpiringSoon) {
      return;
    }
    _didAutoRefresh = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(() async {
        final ok = await auth.ensureValidAccessToken();
        if (!mounted || !ok) return;
        PaintingBinding.instance.imageCache.evict(
          NetworkImage(uri.toString(), headers: headers),
        );
        if (!mounted) return;
        setState(() => _retryCount++);
      }());
    });
  }

  @override
  Widget build(BuildContext context) {
    final uri = NetworkImageView.resolveUri(widget.url);
    if (uri == null) {
      if ((widget.url?.trim() ?? '').isEmpty) return const SizedBox.shrink();
      return _brokenBox(context, null, null);
    }

    final headers = NetworkImageView.headersFor(context, uri);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheHeight =
        widget.maxHeight > 0 ? (widget.maxHeight * dpr).round() : null;

    final image = ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: widget.maxHeight),
        child: Image.network(
          uri.toString(),
          key: ValueKey('${uri}_$_retryCount'),
          headers: headers,
          fit: BoxFit.contain,
          cacheHeight: cacheHeight,
          semanticLabel: widget.semanticLabel,
          frameBuilder: (context, child, frame, synchronous) {
            if (frame != null) {
              if (widget.onLoaded != null && frame == 0) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted && NetworkImageView.resolveUri(widget.url) == uri) {
                    widget.onLoaded?.call();
                  }
                });
              }
              return child;
            }
            return IziImageSkeleton(
              height: widget.maxHeight.clamp(64.0, 120.0),
              borderRadius: widget.borderRadius,
            );
          },
          errorBuilder: (_, __, ___) {
            _maybeRefreshAndRetry(uri, headers);
            return _brokenBox(context, uri, headers);
          },
        ),
      ),
    );

    if (!widget.enableZoom) return image;

    return Semantics(
      button: true,
      label: '${widget.semanticLabel}. Böyütmək üçün toxun',
      child: FocusableActionDetector(
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _openLightbox(context, uri, headers);
              return null;
            },
          ),
        },
        child: GestureDetector(
          onTap: () => _openLightbox(context, uri, headers),
          child: ExcludeSemantics(child: image),
        ),
      ),
    );
  }

  Widget _brokenBox(
    BuildContext context,
    Uri? uri,
    Map<String, String>? headers,
  ) {
    final palette = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: palette.canvas,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(color: palette.border, width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          PhosphorIcon(
            PhosphorIconsDuotone.imageBroken,
            size: 18,
            color: palette.muted,
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              'Şəkil yüklənmədi',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: palette.muted),
            ),
          ),
          if (uri != null) ...[
            const SizedBox(width: AppSpacing.sm),
            InkWell(
              onTap: () => _retry(uri, headers),
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Center(
                  widthFactor: 1,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      'Yenidən',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: palette.primary,
                          ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _openLightbox(
    BuildContext context,
    Uri uri,
    Map<String, String>? headers,
  ) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (dialogContext) => Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 5.0,
                child: Image.network(
                  uri.toString(),
                  headers: headers,
                  fit: BoxFit.contain,
                  semanticLabel: widget.semanticLabel,
                  frameBuilder: (_, child, frame, synchronous) => frame == null
                      ? IziImageSkeleton(height: widget.maxHeight)
                      : child,
                  errorBuilder: (_, __, ___) => _brokenBox(context, null, null),
                ),
              ),
            ),
            Positioned(
              top: MediaQuery.paddingOf(dialogContext).top + 12,
              left: 12,
              child: const Material(
                color: Colors.black45,
                shape: CircleBorder(),
                child: IziCloseButton(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
