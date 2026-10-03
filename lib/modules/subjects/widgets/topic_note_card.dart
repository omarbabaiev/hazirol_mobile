import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/widgets/app_bottom_sheet.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/saved_service.dart';

/// Opens the note editor for [topicId]; the result lands in
/// [SavedService.topicNotes].
Future<void> showTopicNoteSheet(BuildContext context, String topicId) {
  HapticHelper.light();
  return showAppSheet<String>(
    context: context,
    builder: (_) => TopicNoteSheet(
      topicId: topicId,
      initialText: Get.find<SavedService>().topicNotes[topicId] ?? '',
    ),
  );
}

/// "Mənim qeydim" — personal topic note (`/content/topics/{topicId}/note`).
/// Shown only when the signed-in user has a note; adding one goes through
/// the topic screen's FAB.
class TopicNoteCard extends StatefulWidget {
  const TopicNoteCard({
    super.key,
    required this.topicId,
    required this.accent,
  });

  final String topicId;
  final Color accent;

  @override
  State<TopicNoteCard> createState() => _TopicNoteCardState();
}

class _TopicNoteCardState extends State<TopicNoteCard> {
  SavedService get _saved => Get.find<SavedService>();

  @override
  void initState() {
    super.initState();
    if (Get.find<AuthService>().hasAccount) _load();
  }

  Future<void> _load() async {
    try {
      await _saved.loadTopicNote(widget.topicId);
    } on ApiException {
      // 404 / empty → no note yet.
      _saved.topicNotes.putIfAbsent(widget.topicId, () => '');
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final note = _saved.topicNotes[widget.topicId] ?? '';
      if (!Get.find<AuthService>().hasAccount || note.isEmpty) {
        return const SizedBox.shrink();
      }

      final isDark = Theme.of(context).brightness == Brightness.dark;
      final textTheme = Theme.of(context).textTheme;
      final mutedColor = AppColors.textSecondary(isDark);

      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xs + 2),
        child: PremiumCard(
          onTap: () => showTopicNoteSheet(context, widget.topicId),
          color: AppColors.surface(isDark),
          borderRadius: BorderRadius.circular(20),
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.accentFillStrong(widget.accent, isDark),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(AppIcons.document, size: 20, color: widget.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'topic_note_title'.tr,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      note,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: mutedColor,
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Icon(AppIcons.edit, size: 18, color: mutedColor),
              ),
            ],
          ),
        ),
      );
    });
  }
}

/// FAB for the topic screen: "add note" or "edit note". Hidden for guests.
class TopicNoteFab extends StatelessWidget {
  const TopicNoteFab({super.key, required this.topicId, required this.accent});

  final String topicId;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    if (!Get.find<AuthService>().hasAccount) return const SizedBox.shrink();
    return Obx(() {
      final hasNote =
          (Get.find<SavedService>().topicNotes[topicId] ?? '').isNotEmpty;
      return FloatingActionButton.extended(
        heroTag: 'topic_note_fab',
        onPressed: () => showTopicNoteSheet(context, topicId),
        backgroundColor: accent,
        foregroundColor: Colors.white,
        elevation: 2,
        icon: Icon(hasNote ? AppIcons.edit : AppIcons.add),
        label: Text(
          hasNote ? 'topic_note_edit'.tr : 'topic_note_add'.tr,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      );
    });
  }
}

/// Pops with the saved text (empty when the note was cleared).
class TopicNoteSheet extends StatefulWidget {
  const TopicNoteSheet({
    super.key,
    required this.topicId,
    required this.initialText,
  });

  final String topicId;
  final String initialText;

  @override
  State<TopicNoteSheet> createState() => _TopicNoteSheetState();
}

class _TopicNoteSheetState extends State<TopicNoteSheet> {
  late final TextEditingController _textController;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _textController.text.trim();
    setState(() => _isSubmitting = true);
    try {
      await Get.find<SavedService>().saveTopicNote(widget.topicId, text);
      HapticHelper.success();
      SnackbarHelper.showSuccess(
        text.isEmpty ? 'topic_note_cleared'.tr : 'topic_note_saved'.tr,
      );
      if (mounted) Navigator.of(context).pop(text);
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.md,
          AppSpacing.screenHorizontal,
          AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.lightTextSecondary.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'topic_note_title'.tr,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: _textController,
              autofocus: widget.initialText.isEmpty,
              minLines: 4,
              maxLines: 8,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'topic_note_hint'.tr,
                filled: true,
                fillColor: isDark ? AppColors.darkInput : AppColors.lightInput,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.all(AppSpacing.md),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: 'save'.tr,
              isLoading: _isSubmitting,
              onPressed: _isSubmitting ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
