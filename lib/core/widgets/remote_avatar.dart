import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/widgets/level_avatar.dart';
import 'package:hazirol_mobile/services/avatar_service.dart';

/// [LevelAvatar] whose photo comes from a file-storage id; shows the initial
/// until the image resolves or when it fails.
class RemoteAvatar extends StatefulWidget {
  const RemoteAvatar({
    super.key,
    required this.fileId,
    required this.initial,
    required this.xp,
    this.size = 60,
    this.showProgressRing = true,
    this.showLevelBadge = false,
    this.solidPlaceholder = false,
  });

  final String? fileId;
  final String initial;
  final int xp;
  final double size;
  final bool showProgressRing;
  final bool showLevelBadge;
  final bool solidPlaceholder;

  @override
  State<RemoteAvatar> createState() => _RemoteAvatarState();
}

class _RemoteAvatarState extends State<RemoteAvatar> {
  ImageProvider? _image;

  AvatarService? get _service =>
      Get.isRegistered<AvatarService>() ? Get.find<AvatarService>() : null;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant RemoteAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fileId != widget.fileId) _resolve();
  }

  void _resolve() {
    final fileId = widget.fileId;
    final service = _service;
    if (fileId == null || fileId.isEmpty || service == null) {
      _image = null;
      return;
    }
    _image = service.cachedImage(fileId);
    if (_image != null) return;
    service.resolveImage(fileId).then((image) {
      if (!mounted || widget.fileId != fileId) return;
      setState(() => _image = image);
    });
  }

  @override
  Widget build(BuildContext context) {
    return LevelAvatar(
      initial: widget.initial,
      xp: widget.xp,
      size: widget.size,
      showProgressRing: widget.showProgressRing,
      showLevelBadge: widget.showLevelBadge,
      solidPlaceholder: widget.solidPlaceholder,
      image: _image,
    );
  }
}
