import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/modules/subjects/subjects_controller.dart';
import 'package:hazirol_mobile/modules/subjects/subjects_models.dart';
import 'package:hazirol_mobile/modules/subjects/widgets/subject_progress_header.dart';
import 'package:hazirol_mobile/modules/subjects/widgets/topic_list_tile.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';

/// Fənn mövzuları. Tile növbəti səhifədə quiz siyahısını açır.
class SubjectContentView extends StatefulWidget {
  const SubjectContentView({super.key});

  @override
  State<SubjectContentView> createState() => _SubjectContentViewState();
}

class _SubjectContentViewState extends State<SubjectContentView> {
  late final SubjectsController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.find<SubjectsController>();
    final arg = Get.arguments;
    if (arg is String && arg.isNotEmpty) {
      controller.selectedSubjectId.value = arg;
      controller.expandedQuizId.value = null;
      if (controller.pendingTopicId == null) {
        controller.selectedTopicId.value = null;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.consumePendingTopic();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      final subject = controller.selectedSubject;
      Get.find<SubscriptionService>().state.value;

      final bottomPadding =
          AppSpacing.lg + MediaQuery.paddingOf(context).bottom;

      return Scaffold(
        appBar: AppBar(
          title: Text(subject.title),
          leading: AppBackButton(onPressed: Get.back),
        ),
        body: _TopicsList(
          subject: subject,
          topics: controller.topicsForQuery(subject),
          accent: subject.accentColor,
          bottomPadding: bottomPadding,
          isDark: isDark,
          onTopicTap: controller.openTopic,
        ),
      );
    });
  }
}

class _TopicsList extends StatelessWidget {
  final SubjectsSubjectItem subject;
  final List<SubjectsTopicItem> topics;
  final Color accent;
  final double bottomPadding;
  final bool isDark;
  final ValueChanged<SubjectsTopicItem> onTopicTap;

  const _TopicsList({
    required this.subject,
    required this.topics,
    required this.accent,
    required this.bottomPadding,
    required this.isDark,
    required this.onTopicTap,
  });

  @override
  Widget build(BuildContext context) {
    if (topics.isEmpty) {
      return Center(
        child: Text(
          'subjects_empty_topics'.tr,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary(isDark),
              ),
        ),
      );
    }

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.md,
        AppSpacing.screenHorizontal,
        bottomPadding,
      ),
      itemCount: topics.length + 1,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.xs + 2),
      itemBuilder: (context, index) {
        if (index == 0) {
          return SubjectProgressHeader(subject: subject);
        }
        final topic = topics[index - 1];
        return TopicListTile(
          topic: topic,
          accent: accent,
          onTap: () {
            HapticHelper.selection();
            onTopicTap(topic);
          },
        );
      },
    );
  }
}
