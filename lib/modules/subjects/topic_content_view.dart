import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_empty_state.dart';
import 'package:hazirol_mobile/modules/subjects/subjects_controller.dart';
import 'package:hazirol_mobile/modules/subjects/subjects_models.dart';
import 'package:hazirol_mobile/modules/subjects/widgets/quiz_expand_tile.dart';
import 'package:hazirol_mobile/modules/subjects/widgets/topic_note_card.dart';
import 'package:hazirol_mobile/modules/subjects/widgets/topic_progress_gauge.dart';
import 'package:hazirol_mobile/services/mistakes_service.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';

class TopicContentView extends StatefulWidget {
  const TopicContentView({super.key});

  @override
  State<TopicContentView> createState() => _TopicContentViewState();
}

class _TopicContentViewState extends State<TopicContentView> {
  late final SubjectsController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.find<SubjectsController>();
    final arg = Get.arguments;
    if (arg is String && arg.isNotEmpty) {
      controller.selectedTopicId.value = arg;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final subject = controller.selectedSubject;
      final topic = controller.selectedTopic;
      Get.find<SubscriptionService>().access.value;
      controller.catalogVersion.value;
      if (Get.isRegistered<MistakesService>()) {
        Get.find<MistakesService>().mistakes.length;
      }

      if (topic == null) {
        return Scaffold(
          appBar: AppBar(
            leading: AppBackButton(onPressed: Get.back),
          ),
          body: const SizedBox.shrink(),
        );
      }

      // Extra room so the note FAB never covers the last quiz tile.
      final bottomPadding =
          AppSpacing.lg + 72 + MediaQuery.paddingOf(context).bottom;

      return Scaffold(
        appBar: AppBar(
          title: Text(topic.title),
          leading: AppBackButton(onPressed: Get.back),
        ),
        floatingActionButton: TopicNoteFab(
          topicId: topic.id,
          accent: subject.accentColor,
        ),
        body: _QuizzesList(
          topic: topic,
          accent: subject.accentColor,
          bottomPadding: bottomPadding,
          onStart: controller.onQuizTap,
        ),
      );
    });
  }
}

class _QuizzesList extends StatelessWidget {
  final SubjectsTopicItem topic;
  final Color accent;
  final double bottomPadding;
  final ValueChanged<SubjectsQuizItem> onStart;

  const _QuizzesList({
    required this.topic,
    required this.accent,
    required this.bottomPadding,
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    if (topic.quizzes.isEmpty) {
      return AppEmptyState(
        icon: AppIcons.quiz,
        title: 'empty_quizzes_title'.tr,
        message: 'empty_quizzes_desc'.tr,
        actionLabel: 'empty_refresh'.tr,
        onAction: Get.find<SubjectsController>().refreshSelectedSubject,
        bottomPadding: bottomPadding,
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
      itemCount: topic.quizzes.length + 1,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.xs + 2),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            children: [
              TopicProgressGauge(topic: topic, accent: accent),
              TopicNoteCard(
                key: ValueKey('note_${topic.id}'),
                topicId: topic.id,
                accent: accent,
              ),
            ],
          );
        }
        final quiz = topic.quizzes[index - 1];
        return QuizExpandTile(
          quiz: quiz,
          accent: accent,
          onStart: () => onStart(quiz),
        );
      },
    );
  }
}
