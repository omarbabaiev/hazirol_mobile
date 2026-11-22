import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_empty_state.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_skeletonizer.dart';
import 'package:hazirol_mobile/modules/subjects/subjects_controller.dart';
import 'package:hazirol_mobile/modules/subjects/subjects_models.dart';
import 'package:hazirol_mobile/modules/subjects/widgets/subject_progress_header.dart';
import 'package:hazirol_mobile/modules/subjects/widgets/subjects_login_prompt.dart';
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
  late final Future<void> _topicsLoad;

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
    }
    // Start load in initState so the first frame can show skeleton.
    _topicsLoad = controller.ensureSubjectTopics();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _topicsLoad;
      if (!mounted) return;
      controller.consumePendingTopic();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final subject = controller.selectedSubject;
      controller.catalogVersion.value;
      controller.isTopicsLoading.value;
      Get.find<SubscriptionService>().access.value;

      final topics = controller.topicsForQuery(subject);
      final isLoading = (controller.isTopicsLoading.value ||
              (controller.isLoading.value && !controller.hasRemoteCatalog)) &&
          topics.isEmpty;
      final bottomPadding =
          AppSpacing.lg + MediaQuery.paddingOf(context).bottom;

      final isSearching = controller.isSearchOpen.value;

      return Scaffold(
        appBar: AppBar(
          title: isSearching
              ? TextField(
                  autofocus: true,
                  onChanged: (v) => controller.searchQuery.value = v,
                  style: Theme.of(context).textTheme.titleMedium,
                  decoration: InputDecoration(
                    hintText: 'search_hint'.tr,
                    border: InputBorder.none,
                    hintStyle: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.textSecondary(
                            Theme.of(context).brightness == Brightness.dark,
                          ),
                        ),
                  ),
                )
              : Text(subject.title),
          leading: AppBackButton(
            onPressed: () {
              if (controller.isSearchOpen.value) {
                controller.isSearchOpen.value = false;
                controller.searchQuery.value = '';
                return;
              }
              Get.back();
            },
          ),
          actions: [
            IconButton(
              icon: Icon(isSearching ? AppIcons.close : AppIcons.search),
              tooltip: isSearching ? 'cancel'.tr : 'search_hint'.tr,
              onPressed: () {
                HapticHelper.selection();
                controller.isSearchOpen.toggle();
                if (!controller.isSearchOpen.value) {
                  controller.searchQuery.value = '';
                }
              },
            ),
          ],
        ),
        body: controller.requiresLogin
            ? SubjectsLoginPrompt(onLogin: controller.openLogin)
            : AppRefreshIndicator(
                onRefresh: controller.refreshSelectedSubject,
                child: _TopicsList(
                  subject: subject,
                  topics: topics,
                  accent: subject.accentColor,
                  bottomPadding: bottomPadding,
                  isLoading: isLoading,
                  onTopicTap: controller.openTopic,
                ),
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
  final bool isLoading;
  final ValueChanged<SubjectsTopicItem> onTopicTap;

  const _TopicsList({
    required this.subject,
    required this.topics,
    required this.accent,
    required this.bottomPadding,
    required this.isLoading,
    required this.onTopicTap,
  });

  static List<SubjectsTopicItem> _placeholders(Color accent) {
    return List.generate(
      6,
      (i) => SubjectsTopicItem(
        id: 'skel_$i',
        title: 'Mövzu başlığı nümunəsi',
        index: i + 1,
        percent: 35 + (i * 8) % 50,
        quizCount: 3,
        totalQuestions: 30,
        answeredQuestions: 8 + i,
        icon: SubjectsVisuals.topicIcons[i % SubjectsVisuals.topicIcons.length],
        accent: accent,
        bestStars: i.isEven ? 2 : 1,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final search = Get.find<SubjectsController>().searchQuery.value;
    if (!isLoading && topics.isEmpty) {
      if (search.isNotEmpty) {
        return AppEmptyState(
          icon: AppIcons.search,
          title: 'empty_questions_title'.tr,
          message: 'mistakes_empty_filter_desc'.tr,
          actionLabel: 'cancel'.tr,
          onAction: () {
            Get.find<SubjectsController>().searchQuery.value = '';
            Get.find<SubjectsController>().isSearchOpen.value = false;
          },
          bottomPadding: bottomPadding,
        );
      }
      return AppEmptyState(
        icon: AppIcons.book,
        title: 'empty_topics_title'.tr,
        message: 'empty_topics_desc'.tr,
        actionLabel: 'empty_refresh'.tr,
        onAction: Get.find<SubjectsController>().refreshSelectedSubject,
        bottomPadding: bottomPadding,
      );
    }

    final displayTopics = isLoading ? _placeholders(accent) : topics;
    final displaySubject = isLoading
        ? SubjectsSubjectItem(
            id: subject.id,
            title: subject.title,
            percent: 42,
            accentColor: subject.accentColor,
            icon: subject.icon,
            topics: displayTopics,
            completedQuizCount: 4,
            totalQuizCount: 12,
            stars: 2,
            completedTopicCount: 1,
            totalTopicCount: 5,
          )
        : subject;

    return AppSkeletonizer(
      enabled: isLoading,
      child: ListView.separated(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.md,
          AppSpacing.screenHorizontal,
          bottomPadding,
        ),
        itemCount: displayTopics.length + 1,
        separatorBuilder: (_, __) =>
            const SizedBox(height: AppSpacing.xs + 2),
        itemBuilder: (context, index) {
          if (index == 0) {
            return SubjectProgressHeader(subject: displaySubject);
          }
          final topic = displayTopics[index - 1];
          return TopicListTile(
            topic: topic,
            accent: accent,
            onTap: isLoading
                ? () {}
                : () {
                    HapticHelper.selection();
                    onTopicTap(topic);
                  },
          );
        },
      ),
    );
  }
}
