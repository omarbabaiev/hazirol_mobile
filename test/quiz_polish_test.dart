import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_option_card.dart';
import 'package:hazirol_mobile/features/quiz/widgets/answer_streak_overlay.dart';
import 'package:hazirol_mobile/features/quiz/widgets/feedback_banner_sheet.dart';

void main() {
  testWidgets('streak is centered, temporary and passes taps through',
      (tester) async {
    var taps = 0;
    Widget quiz(int run, {bool reduced = false}) => MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => taps++,
                  ),
                  AnswerStreakOverlay(run: run),
                ],
              ),
            ),
          ),
        );

    final message = find.textContaining('ARDICIL DÜZ!');
    for (final run in [0, 1, 2, 4, 6]) {
      await tester.pumpWidget(quiz(run));
      expect(message, findsNothing);
    }
    for (final run in [3, 5, 10, 15]) {
      await tester.pumpWidget(quiz(run));
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.getCenter(find.text('$run ARDICIL DÜZ!').first),
          tester.getCenter(find.byType(Scaffold)));
      await tester.tapAt(tester.getCenter(message.first));
      await tester.pump(const Duration(milliseconds: 1500));
      expect(message, findsNothing);
      await tester.pumpWidget(quiz(run));
      expect(message, findsNothing);
    }
    expect(taps, 4);
    await tester.pumpWidget(quiz(5, reduced: true));
    await tester.pump(const Duration(seconds: 1));
    expect(message, findsWidgets);
    await tester.pumpWidget(quiz(0));
    expect(message, findsNothing);
  });

  testWidgets(
      'FeedbackBannerSheet highlights 3/5/10 combos and fires share/report callbacks without mascot',
      (tester) async {
    var reported = 0;
    var shared = 0;

    Widget wrap(int run, {bool isCorrect = true}) => MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: FeedbackBannerSheet(
              run: run,
              isCorrect: isCorrect,
              correctOptionId: 'A',
              explanation: 'İzah',
              isLastQuestion: false,
              isSubmitting: false,
              onShare: () => shared++,
              onReport: () => reported++,
              onContinue: () {},
            ),
          ),
        );

    await tester.pumpWidget(wrap(3));
    await tester.pumpAndSettle();
    expect(find.text('Ardıcıl 3 düzgün cavab!'), findsOneWidget);
    expect(find.byType(RewardAnimation), findsNothing);
    expect(find.text('DAVAM ET'), findsOneWidget);
    final buttonText = tester.widget<Text>(find.text('DAVAM ET'));
    expect(buttonText.style?.fontWeight, FontWeight.w700);
    expect(buttonText.style?.fontSize, 16);

    await tester.tap(find.byTooltip('Paylaş'));
    await tester.pump();
    expect(shared, 1);

    await tester.tap(find.byTooltip('Sualı bildir'));
    await tester.pump();
    expect(reported, 1);

    await tester.pumpWidget(wrap(0, isCorrect: false));
    await tester.pumpAndSettle();
    expect(find.text('Düzgün cavab A'), findsOneWidget);
    expect(find.textContaining('variantıdır'), findsNothing);
    final titleText = tester.widget<Text>(find.text('Düzgün cavab A'));
    expect(titleText.style?.fontWeight, FontWeight.w700);
    expect(titleText.style?.fontSize, 20);
    final sheetBox = tester.widget<Container>(
      find.ancestor(
        of: find.text('Düzgün cavab A'),
        matching: find.byType(Container),
      ).first,
    );
    expect((sheetBox.decoration as BoxDecoration?)?.borderRadius, isNull);

    await tester.pumpWidget(wrap(5));
    await tester.pumpAndSettle();
    expect(find.text('Ardıcıl 5 düzgün cavab!'), findsOneWidget);

    await tester.pumpWidget(wrap(10));
    await tester.pumpAndSettle();
    expect(find.text('Ardıcıl 10 düzgün cavab!'), findsOneWidget);
  });

  testWidgets('QuizDockLayout keeps button fixed while sheet slides up',
      (tester) async {
    Widget buildDock(bool checked) => MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: QuizDockLayout(
              body: const SizedBox.expand(),
              isChecked: checked,
              actionButton: TactileButton(
                label: checked ? 'DAVAM ET' : 'NÖVBƏTİ',
                fontSize: FeedbackBannerSheet.buttonFontSize,
                fontWeight: FeedbackBannerSheet.buttonFontWeight,
                letterSpacing: FeedbackBannerSheet.buttonLetterSpacing,
                onPressed: () {},
              ),
              feedback: checked
                  ? FeedbackBannerSheet(
                      isCorrect: false,
                      correctOptionId: 'C',
                      explanation: 'İzah',
                      isLastQuestion: false,
                      isSubmitting: false,
                      hideButton: true,
                      onContinue: () {},
                    )
                  : null,
            ),
          ),
        );

    await tester.pumpWidget(buildDock(false));
    final initialY = tester.getCenter(find.text('NÖVBƏTİ')).dy;
    await tester.pumpWidget(buildDock(true));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getCenter(find.text('DAVAM ET')).dy, initialY);
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('DAVAM ET')).dy, initialY);
  });

  testWidgets(
      'ChunkyProgressBar shows streak label and settles particle burst cleanly',
      (tester) async {
    Widget bar(int burst, {String? streak}) => MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 240,
                child: ChunkyProgressBar(
                  value: 0.4,
                  burstTrigger: burst,
                  streakLabel: streak,
                ),
              ),
            ),
          ),
        );

    await tester.pumpWidget(bar(0));
    await tester.pumpAndSettle();
    expect(find.text('2 ardıcıl'), findsNothing);

    await tester.pumpWidget(bar(1, streak: '2 ardıcıl'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('2 ardıcıl'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('TactileOptionCard correct sheen animates and settles cleanly',
      (tester) async {
    Widget card(OptionCardState state) => MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Center(
              child: TactileOptionCard(
                labelId: 'B',
                text: 'Süd',
                state: state,
              ),
            ),
          ),
        );

    await tester.pumpWidget(card(OptionCardState.selected));
    await tester.pumpAndSettle();
    await tester.pumpWidget(card(OptionCardState.correct));
    await tester.pump(const Duration(milliseconds: 180));
    expect(find.text('Süd'), findsOneWidget);
    await tester.pumpAndSettle();
  });
}
