import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/widgets/remote_avatar.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';

/// Current user's photo (or initial) with an upload progress overlay.
class ProfileAvatar extends GetView<ProfileController> {
  const ProfileAvatar({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      controller.progressRx.value;
      controller.userVersion.value;
      final uploading = controller.isUploadingAvatar.value;
      return Stack(
        alignment: Alignment.center,
        children: [
          RemoteAvatar(
            fileId: controller.photoFileId,
            initial: controller.userInitial,
            xp: controller.energyPoints,
            size: size,
            showProgressRing: false,
            showLevelBadge: false,
          ),
          if (uploading)
            Container(
              width: size * 0.8,
              height: size * 0.8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withValues(alpha: 0.35),
              ),
              alignment: Alignment.center,
              child: SizedBox(
                width: size * 0.3,
                height: size * 0.3,
                child: const CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      );
    });
  }
}
