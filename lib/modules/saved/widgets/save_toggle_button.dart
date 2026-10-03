import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/auth_navigation.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/saved_service.dart';

/// Bookmark toggle bound to [SavedService.savedIds] (`SavedTypes` + target id).
/// Guests are sent to login.
class SaveToggleButton extends StatefulWidget {
  const SaveToggleButton({
    super.key,
    required this.type,
    required this.targetId,
    this.size = 22,
    this.color,
    this.compact = false,
  });

  final String type;
  final String targetId;
  final double size;

  /// Icon colour when not saved; null inherits the surrounding icon theme.
  final Color? color;
  final bool compact;

  @override
  State<SaveToggleButton> createState() => _SaveToggleButtonState();
}

class _SaveToggleButtonState extends State<SaveToggleButton> {
  bool _busy = false;

  Future<void> _toggle() async {
    if (_busy || widget.targetId.isEmpty) return;
    if (!Get.find<AuthService>().hasAccount) {
      AuthNavigation.toLogin();
      return;
    }

    setState(() => _busy = true);
    try {
      final saved =
          await Get.find<SavedService>().toggle(widget.type, widget.targetId);
      saved ? HapticHelper.medium() : HapticHelper.light();
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final savedService = Get.find<SavedService>();

    return Obx(() {
      savedService.savedIds.length;
      final saved = savedService.isSaved(widget.type, widget.targetId);
      return IconButton(
        tooltip: saved ? 'saved_unsave'.tr : 'saved_add'.tr,
        onPressed: _busy ? null : _toggle,
        visualDensity: widget.compact ? VisualDensity.compact : null,
        padding: widget.compact ? EdgeInsets.zero : null,
        constraints: widget.compact
            ? const BoxConstraints(minWidth: 36, minHeight: 36)
            : null,
        icon: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          transitionBuilder: (child, animation) =>
              ScaleTransition(scale: animation, child: child),
          child: Icon(
            saved ? AppIcons.bookmarkFilled : AppIcons.bookmark,
            key: ValueKey(saved),
            size: widget.size,
            color: saved
                ? (isDark ? AppColors.primaryLight : AppColors.primary)
                : widget.color,
          ),
        ),
      );
    });
  }
}
