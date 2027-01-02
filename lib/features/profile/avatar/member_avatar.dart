import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/network_image_view.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/features/profile/avatar/animated_avatar.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_style.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_view.dart';

/// Shared circular avatar renderer for leaderboard rows, friend search, and
/// account summaries: vector [AvatarView] first, remote PNG fallback second,
/// and initials third.
class MemberAvatar extends StatelessWidget {
  const MemberAvatar({
    super.key,
    required this.userId,
    required this.initials,
    required this.fallbackColor,
    this.fallbackTextColor = AppColors.lightText,
    this.size = 54,
    this.avatar,
    this.photoFileId,
    this.isCurrentUser = false,
    this.backdropScale = 1.0,
    this.matchBackdropToSize = false,
    this.initialsWhileLoading = false,
    this.animatedGaze,
  });

  final String userId;
  final String initials;
  final Color fallbackColor;
  final Color fallbackTextColor;
  final double size;
  final AvatarStyle? avatar;
  final String? photoFileId;
  final bool isCurrentUser;
  final double backdropScale;
  final bool matchBackdropToSize;
  final bool initialsWhileLoading;

  /// When supplied, animate the vector avatar facing this direction.
  final Offset? animatedGaze;

  @override
  Widget build(BuildContext context) {
    if (isCurrentUser) {
      final deps = AppScope.maybeOf(context);
      final store = deps?.avatars;
      if (store != null) {
        return ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final effectiveId = deps?.authRepository.currentUser?.id ?? userId;
            final effectivePhotoId =
                (photoFileId != null && photoFileId!.isNotEmpty)
                    ? photoFileId
                    : deps?.authRepository.currentUser?.profilePhotoFileId;
            if (!store.hasSaved(effectiveId) &&
                effectivePhotoId != null &&
                effectivePhotoId.isNotEmpty) {
              return _photoOrInitials(context, effectivePhotoId);
            }
            return _vectorCircle(store.read(effectiveId));
          },
        );
      }
    }

    if (avatar != null) {
      return _vectorCircle(avatar!);
    }

    if (photoFileId != null && photoFileId!.isNotEmpty) {
      return _photoOrInitials(context, photoFileId!);
    }

    return _initialsCircle(context);
  }

  Widget _vectorCircle(AvatarStyle style) {
    final face = animatedGaze == null
        ? AvatarView(style)
        : AnimatedAvatar(style, gaze: animatedGaze);
    final scale = backdropScale.clamp(0.4, 1.0);
    if (scale >= 1.0) {
      return ClipOval(
        child: ColoredBox(
          color: style.color(Feature.backdrop),
          child: SizedBox.square(
            dimension: size,
            child: face,
          ),
        ),
      );
    }
    final backdropSize = matchBackdropToSize ? size : size * scale;
    final avatarSize = matchBackdropToSize ? size / scale : size;
    final popped = SizedBox.square(
      dimension: avatarSize,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          Container(
            width: backdropSize,
            height: backdropSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: style.color(Feature.backdrop),
            ),
          ),
          ClipPath(
            clipper: _PopOutAvatarClipper(scale),
            child: SizedBox.square(
              dimension: avatarSize,
              child: face,
            ),
          ),
        ],
      ),
    );
    if (!matchBackdropToSize) return popped;
    return SizedBox.square(
      dimension: size,
      child: OverflowBox(
        minWidth: avatarSize,
        maxWidth: avatarSize,
        minHeight: avatarSize,
        maxHeight: avatarSize,
        alignment: Alignment.bottomCenter,
        child: popped,
      ),
    );
  }

  Widget _photoOrInitials(BuildContext context, String fileId) {
    final uri = NetworkImageView.resolveUri(ApiConstants.fileDownload(fileId));
    if (uri == null) return _initialsCircle(context);
    final headers = NetworkImageView.headersFor(context, uri);
    final cachePx = (size * MediaQuery.devicePixelRatioOf(context)).round();
    return ClipOval(
      child: SizedBox.square(
        dimension: size,
        child: Image.network(
          uri.toString(),
          headers: headers,
          fit: BoxFit.cover,
          cacheWidth: cachePx > 0 ? cachePx : null,
          cacheHeight: cachePx > 0 ? cachePx : null,
          frameBuilder: initialsWhileLoading
              ? (_, child, frame, __) =>
                  frame == null ? _initialsCircle(context) : child
              : IziImageSkeleton.avatarFrame,
          errorBuilder: (_, __, ___) => _initialsCircle(context),
        ),
      ),
    );
  }

  Widget _initialsCircle(BuildContext context) {
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: fallbackColor,
      child: Text(
        initials,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: fallbackTextColor,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _PopOutAvatarClipper extends CustomClipper<Path> {
  const _PopOutAvatarClipper(this.backdropScale);

  final double backdropScale;

  @override
  Path getClip(Size size) {
    final d = size.width * backdropScale;
    final r = d / 2;
    final cx = size.width / 2;
    final cy = size.height - r;
    return Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, cy)
      ..lineTo(cx + r, cy)
      ..arcTo(
        Rect.fromCircle(center: Offset(cx, cy), radius: r),
        0,
        math.pi,
        false,
      )
      ..lineTo(0, cy)
      ..close();
  }

  @override
  bool shouldReclip(_PopOutAvatarClipper oldClipper) =>
      oldClipper.backdropScale != backdropScale;
}
