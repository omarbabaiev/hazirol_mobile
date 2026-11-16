import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/xp_level.dart';
import 'package:hazirol_mobile/core/widgets/fade_image.dart';
import 'package:hazirol_mobile/services/avatar_service.dart';

/// Instagram-style profile photo expand:
/// dimmed + blurred backdrop, large centered circular photo.
/// Tap backdrop to dismiss. Long-press / bottom CTA to change photo.
Future<void> showProfilePhotoDetail(
  BuildContext context, {
  required String? fileId,
  required String initial,
  required int xp,
  VoidCallback? onEditPhoto,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (ctx, animation, secondaryAnimation) {
      return _ProfilePhotoExpandDialog(
        animation: animation,
        fileId: fileId,
        initial: initial,
        xp: xp,
        onEditPhoto: onEditPhoto,
      );
    },
  );
}

class _ProfilePhotoExpandDialog extends StatelessWidget {
  const _ProfilePhotoExpandDialog({
    required this.animation,
    required this.fileId,
    required this.initial,
    required this.xp,
    this.onEditPhoto,
  });

  final Animation<double> animation;
  final String? fileId;
  final String initial;
  final int xp;
  final VoidCallback? onEditPhoto;

  void _edit(BuildContext context) {
    if (onEditPhoto == null) return;
    HapticHelper.selection();
    Navigator.of(context).maybePop().then((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        onEditPhoto?.call();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final scale = Tween<double>(begin: 0.84, end: 1).animate(curved);
    final shortest = MediaQuery.sizeOf(context).shortestSide;
    final photoSize = (shortest * 0.72).clamp(220.0, 340.0);
    final bottom = MediaQuery.paddingOf(context).bottom;

    return GestureDetector(
      onTap: () => Navigator.of(context).maybePop(),
      behavior: HitTestBehavior.opaque,
      child: AnimatedBuilder(
        animation: curved,
        builder: (context, child) {
          return Stack(
            fit: StackFit.expand,
            children: [
              Opacity(
                opacity: curved.value,
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: 16 * curved.value,
                    sigmaY: 16 * curved.value,
                  ),
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: 0.58 * curved.value),
                  ),
                ),
              ),
              Center(
                child: ScaleTransition(
                  scale: scale,
                  child: FadeTransition(
                    opacity: curved,
                    child: child,
                  ),
                ),
              ),
              if (onEditPhoto != null)
                Positioned(
                  left: AppSpacing.screenHorizontal,
                  right: AppSpacing.screenHorizontal,
                  bottom: bottom + AppSpacing.lg,
                  child: FadeTransition(
                    opacity: curved,
                    child: Center(
                      child: _EditPhotoChip(onTap: () => _edit(context)),
                    ),
                  ),
                ),
            ],
          );
        },
        child: GestureDetector(
          onTap: () {},
          onLongPress: onEditPhoto == null ? null : () => _edit(context),
          child: _ExpandedProfileCircle(
            size: photoSize,
            fileId: fileId,
            initial: initial,
            xp: xp,
          ),
        ),
      ),
    );
  }
}

class _EditPhotoChip extends StatelessWidget {
  const _EditPhotoChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(AppIcons.edit, size: 18, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                'edit_avatar'.tr,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExpandedProfileCircle extends StatefulWidget {
  const _ExpandedProfileCircle({
    required this.size,
    required this.fileId,
    required this.initial,
    required this.xp,
  });

  final double size;
  final String? fileId;
  final String initial;
  final int xp;

  @override
  State<_ExpandedProfileCircle> createState() => _ExpandedProfileCircleState();
}

class _ExpandedProfileCircleState extends State<_ExpandedProfileCircle> {
  ImageProvider? _image;
  bool _loading = false;

  AvatarService? get _avatars =>
      Get.isRegistered<AvatarService>() ? Get.find<AvatarService>() : null;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant _ExpandedProfileCircle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fileId != widget.fileId) _resolve();
  }

  Future<void> _resolve() async {
    final fileId = widget.fileId;
    final service = _avatars;
    if (fileId == null || fileId.isEmpty || service == null) {
      setState(() {
        _image = null;
        _loading = false;
      });
      return;
    }

    final cached = service.cachedImage(fileId);
    if (cached != null) {
      setState(() {
        _image = cached;
        _loading = false;
      });
      return;
    }

    setState(() => _loading = true);
    final resolved = await service.resolveImage(fileId);
    if (!mounted || widget.fileId != fileId) return;
    setState(() {
      _image = resolved;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final accent = XpLevel.paletteForXp(widget.xp).deep;
    final trimmed = widget.initial.trim();
    final letter = trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();

    return Material(
      type: MaterialType.transparency,
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 32,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.16),
              width: 1.5,
            ),
          ),
          child: ClipOval(
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        accent.withValues(alpha: 0.45),
                        accent.withValues(alpha: 0.16),
                      ],
                    ),
                  ),
                  child: Center(
                    child: Text(
                      letter,
                      style: TextStyle(
                        color: accent,
                        fontSize: widget.size * 0.34,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                  ),
                ),
                if (_image != null)
                  Image(
                    image: _image!,
                    fit: BoxFit.cover,
                    frameBuilder: fadeImageFrame,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                if (_loading && _image == null)
                  Center(
                    child: SizedBox(
                      width: widget.size * 0.14,
                      height: widget.size * 0.14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: AppColors.primary.withValues(alpha: 0.9),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
