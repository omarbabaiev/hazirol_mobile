import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/models/question.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_share.dart';
import 'package:hazirol_mobile/core/design_system/widgets/network_image_view.dart';
import 'package:hazirol_mobile/features/feed/question_image_card.dart';

/// Keep the answer and explanation private when sharing a challenge.
Future<void> shareQuestion(
  BuildContext context,
  Question question, {
  String? quizTitle,
}) async {
  final header = quizTitle == null || quizTitle.isEmpty
      ? 'İzi · Sual'
      : 'İzi · $quizTitle';
  final optionsText = question.options
      .map((option) => '${option.id}) ${option.text}')
      .join('\n');
  final message = optionsText.isEmpty
      ? '$header\n\n${question.prompt}'
      : '$header\n\n${question.prompt}\n\n$optionsText';
  final images = <ImageProvider>[];
  if (question.imageUrl?.trim().isNotEmpty == true) {
    final uri = NetworkImageView.resolveUri(question.imageUrl!);
    if (uri != null) {
      images.add(NetworkImage(
        uri.toString(),
        headers: NetworkImageView.headersFor(context, uri),
      ));
    }
  }
  for (final option in question.options) {
    if (option.imageUrl?.trim().isNotEmpty == true) {
      final uri = NetworkImageView.resolveUri(option.imageUrl!);
      if (uri != null) {
        images.add(NetworkImage(
          uri.toString(),
          headers: NetworkImageView.headersFor(context, uri),
        ));
      }
    }
  }

  final cardOptions = [
    for (final option in question.options)
      QuestionCardOption(
        label: option.id,
        text: option.text,
        imageUrl: option.imageUrl,
      ),
  ];
  final deps = AppScope.maybeOf(context);
  final social = deps?.socialRepository;
  final canShareToFeed = social != null &&
      deps?.authRepository.currentUser != null &&
      question.id.trim().isNotEmpty;

  Future<void> publishToFeed() async {
    if (social == null) return;
    try {
      await social.shareQuestionToFeed(
        questionId: question.id,
        quizTitle: quizTitle,
      );
      if (context.mounted) {
        showIziNotice(context, 'Sual lentə paylaşıldı!', success: true);
      }
    } on ApiException catch (e) {
      if (context.mounted) showIziNotice(context, e.message);
    } catch (_) {
      if (context.mounted) {
        showIziNotice(context, 'Sual lentə paylaşılmadı. Yenidən cəhd et.');
      }
    }
  }

  await showIziShare(
    context,
    heading: 'Sualı paylaş',
    title: question.prompt,
    message: message,
    images: images,
    squareCard: Container(
      width: 360,
      height: 360,
      color: const Color(0xFFFFF6DF),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: QuestionCardSurface(
          fixedWidth: 360,
          badgeText: quizTitle?.trim().isNotEmpty == true
              ? 'HazırOl · ${quizTitle!.trim()}'
              : 'HazırOl · Sual',
          prompt: question.prompt,
          options: cardOptions,
          imageUrl: question.imageUrl,
        ),
      ),
    ),
    extraAction: canShareToFeed
        ? Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TactileButton(
              label: 'Lentə şəkil kimi paylaş',
              icon: Icons.dynamic_feed_rounded,
              onPressed: () async {
                Navigator.of(context).pop();
                await publishToFeed();
              },
            ),
          )
        : null,
  );
}

/// Shows the question report picker (submitting to backend in API mode,
/// saving locally in local mode, or falling back to share sheet).
Future<void> showQuestionReportSheet(
  BuildContext context, {
  required String quizId,
  required Question question,
  String? attemptId,
  String? quizTitle,
  bool Function()? shouldAbort,
}) async {
  final deps = AppScope.maybeOf(context);
  final progress = deps?.progressRepository;
  if (progress is ApiProgressRepository) {
    const options = <(String, String)>[
      ('Cavab yanlışdır', 'WRONG_ANSWER'),
      ('Sual aydın deyil', 'UNCLEAR_TEXT'),
      ('Yazı xətası var', 'TYPO'),
      ('Şəkil görünmür', 'IMAGE_BROKEN'),
      ('İzah yanlışdır', 'OTHER'),
    ];
    final selected = await showIziPanel<(String, String)>(
      context,
      (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          IziCloseHeader(
            closeButton: const IziCloseButton(tooltip: 'Ləğv et'),
            child: Icon(Icons.outlined_flag_rounded,
                size: 36, color: ctx.palette.warning),
          ),
          const SizedBox(height: 8),
          Text('Sualı bildir', style: Theme.of(ctx).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(question.prompt,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Text('Səbəbi seç. Komandamız yoxlayıb düzəldəcək.',
              style: Theme.of(ctx)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: ctx.palette.muted),
              textAlign: TextAlign.center),
          const SizedBox(height: 8),
          for (final choice in options)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(choice.$1),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.pop(ctx, choice),
            ),
        ]),
      ),
    );
    if (selected == null || (shouldAbort?.call() ?? false)) return;
    try {
      await progress.reportQuestion(
        questionId: question.id,
        quizId: quizId.isEmpty ? null : quizId,
        attemptId: attemptId,
        reason: selected.$2,
        note: selected.$2 == 'OTHER' ? selected.$1 : null,
      );
      if (context.mounted) {
        showIziNotice(context, 'Bildiriş göndərildi. Təşəkkür edirik!',
            success: true);
      }
    } on ApiException catch (e) {
      if (context.mounted) showIziNotice(context, e.message);
    } catch (_) {
      if (context.mounted) {
        showIziNotice(context, 'Bildiriş göndərilmədi. Yenidən cəhd et.');
      }
    }
    return;
  }
  final local = progress;
  if (local is! LocalProgressRepository) {
    _showSupportShareSheet(context, question, quizTitle: quizTitle);
    return;
  }
  final previous = local.reportReason(quizId, question.id);
  final reason = await showIziPanel<String>(
    context,
    (ctx) => Padding(
      padding: const EdgeInsets.all(20),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        IziCloseHeader(
          closeButton: const IziCloseButton(tooltip: 'Ləğv et'),
          child: Icon(Icons.outlined_flag_rounded,
              size: 36, color: ctx.palette.warning),
        ),
        const SizedBox(height: 8),
        Text('Sualı bildir', style: Theme.of(ctx).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(question.prompt,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center),
        const SizedBox(height: 12),
        Text('Səbəbi seç. Bildiriş yalnız bu cihazda saxlanacaq.',
            style: Theme.of(ctx)
                .textTheme
                .bodyMedium
                ?.copyWith(color: ctx.palette.muted),
            textAlign: TextAlign.center),
        const SizedBox(height: 8),
        for (final choice in const [
          'Cavab yanlışdır',
          'Sual aydın deyil',
          'Yazı xətası var',
          'Şəkil görünmür',
          'İzah yanlışdır'
        ])
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(choice),
            trailing: Icon(choice == previous
                ? Icons.check_circle_rounded
                : Icons.chevron_right_rounded),
            onTap: () => Navigator.pop(ctx, choice),
          ),
      ]),
    ),
  );
  if (reason == null || (shouldAbort?.call() ?? false)) return;
  try {
    await local.reportQuestion(quizId, question.id, reason);
    if (context.mounted) {
      showIziNotice(context, 'Bildiriş cihazda saxlanıldı.', success: true);
    }
  } catch (_) {
    if (context.mounted) {
      showIziNotice(context, 'Bildiriş saxlanmadı. Yenidən cəhd et.');
    }
  }
}

void _showSupportShareSheet(
  BuildContext context,
  Question question, {
  String? quizTitle,
}) {
  showIziPanel<void>(
    context,
    (ctx) => Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IziCloseHeader(
            child: PhosphorIcon(
              PhosphorIconsDuotone.flag,
              size: 40,
              color: ctx.palette.warning,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Sualı bildir',
            style: Theme.of(ctx).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Text(
            'Bu sualda xəta və ya anlaşılmazlıq gördünsə, məlumatları dəstək komandası ilə paylaşa bilərsən.',
            style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                  color: ctx.palette.muted,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          TactileButton(
            label: 'Dəstək üçün paylaş',
            onPressed: () async {
              await showIziShare(ctx,
                  heading: 'Dəstək üçün paylaş',
                  title: 'Sual bildirimi',
                  detail:
                      'Test: ${quizTitle ?? 'İlkin yoxlama'}\nSual ID: ${question.id}\n${question.prompt}',
                  message:
                      'İzi · Sual bildirimi\nTest: ${quizTitle ?? 'İlkin yoxlama'}\nSual ID: ${question.id}\nMətn: ${question.prompt}');
            },
          ),
        ],
      ),
    ),
  );
}
