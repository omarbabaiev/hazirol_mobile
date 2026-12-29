import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/data/api/api_quiz_repository.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/quiz/quiz_result_screen.dart';
import 'package:hazirol_mobile/features/quiz/quiz_screen.dart';
import 'package:hazirol_mobile/features/subjects/subjects_screen.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const id = 'existing';
  final calls = <String>[];
  late AppDependencies deps;
  late ApiQuizRepository repo;
  bool active = true, locked = false;
  Map<String, dynamic> attempt() => {
        'attemptId': id,
        'quizId': 'inf_t1_q1',
        'subjectId': 'sub_inf',
        'topicId': 'inf_t1',
        'format': 'TOPIC_QUIZ',
        'status': 'IN_PROGRESS',
        'currentPosition': 1,
        'answeredCount': locked ? 2 : 1,
        'questions': [
          for (int i = 1; i <= 2; i++)
            {
              'position': i,
              'questionId': 'q$i',
              'text': 'Sual №$i',
              'options': [
                {'label': 'A', 'text': 'Bir'},
                {'label': 'B', 'text': 'İki'}
              ],
              if (i == 1 || locked) ...{
                'selectedLabel': 'B',
                'answerLocked': true
              },
            },
        ],
      };
  http.Response json(Object value, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(value)), status,
          headers: {'content-type': 'application/json'});
  setUp(() async {
    calls.clear();
    active = true;
    locked = false;
    final store = MemoryKeyValueStore();
    final auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle();
    final progress = LocalProgressRepository(store: store, auth: auth);
    final catalog = MockCatalogRepository(progressRepository: progress);
    repo = ApiQuizRepository(
        client: ApiClient(
            tokenProvider: () => 'test',
            httpClient: MockClient((request) async {
              final path = request.url.path;
              calls.add('${request.method} $path');
              if (path == ApiConstants.attemptsInProgress) {
                return json([
                  if (active) attempt(),
                  {'attemptId': 'old', 'status': 'COMPLETED'}
                ]);
              }
              if (path == ApiConstants.attempt(id)) return json(attempt());
              if (path == ApiConstants.attempts) {
                return json({'message': 'Conflict'}, 409);
              }
              if (path == ApiConstants.attemptProgress(id)) return json({});
              if (path == ApiConstants.attemptFinish(id)) {
                return json({
                  'correctCount': 3,
                  'wrongCount': 1,
                  'blankCount': 1,
                  'scorePct': 60,
                  'topicScores': [
                    {
                      'topicId': 'other',
                      'title': 'Alqoritmlər',
                      'correctCount': 2,
                      'scorePct': 100
                    },
                    {
                      'topicId': 'inf_t1',
                      'title': 'Say sistemləri',
                      'correctCount': 1,
                      'wrongCount': 1,
                      'blankCount': 1,
                      'scorePct': 33.33
                    },
                  ],
                  'recommendations': [
                    {
                      'topicId': 'inf_t1',
                      'priority': 'HIGH',
                      'reason': 'İkilik sistemi təkrarla',
                      'suggestedQuestionCount': 4
                    },
                  ],
                });
              }
              if (path == ApiConstants.weakTopicsReview) {
                expect(jsonDecode(request.body), {'subjectId': 'sub_inf'});
                return json(attempt());
              }
              throw StateError('Unexpected endpoint $path');
            })));
    deps = AppDependencies(
        rewards:
            LocalRewardRepository(store: store, auth: auth, catalog: catalog),
        authRepository: auth,
        catalogRepository: catalog,
        quizRepository: repo,
        progressRepository: progress,
        themeController: ThemeController(store: store),
        highlightStore: store);
  });

  Future<void> open(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
            theme: AppTheme.dark(),
            builder: (context, page) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: true),
                child: page!),
            home: child)));
    await tester.pumpAndSettle();
  }

  testWidgets('Home does not display an unfinished attempt card', (tester) async {
    await open(tester, const SubjectsScreen());
    expect(find.text('Qaldığın yerdən davam et'), findsNothing);
    expect(calls, isEmpty);
  });

  testWidgets(
      '409 offers the actual blocking test without charging a new attempt',
      (tester) async {
    final subject = (await deps.catalogRepository.getSubjects()).first;
    await open(
        tester,
        QuizScreen(
            quizId: 'different',
            topicId: 'different',
            subject: subject,
            quizTitle: 'Başqa'));
    await tester.tap(find.text('Davam et'));
    await tester.pumpAndSettle();
    expect(find.text('Sual №2'), findsOneWidget);
    expect(calls.where((call) => call.startsWith('POST')), hasLength(1));
  });

  testWidgets('A resumed attempt keeps its place when the exit sheet closes',
      (tester) async {
    final subject = (await deps.catalogRepository.getSubjects()).first;
    await open(
        tester,
        QuizScreen(
            quizId: 'inf_t1_q1',
            topicId: 'inf_t1',
            subject: subject,
            quizTitle: 'Say sistemləri'));
    expect(find.text('Sual №2'), findsOneWidget);
    final callsBeforeExit = calls.length;
    await tester.tap(find.byTooltip('Testdən çıx'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Cavabların saxlanılıb'), findsOneWidget);
    expect(find.byKey(const Key('quiz_exit_fill')), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Sual №2'), findsOneWidget);
    expect(calls, hasLength(callsBeforeExit));
  });

  test(
      'Same-quiz conflict restores the selected labels and detects fully locked answers',
      () async {
    locked = true;
    final session = await repo.startSession('inf_t1_q1');
    expect(session.attemptId, id);
    expect(session.initialAnswers, {'q1': 'B', 'q2': 'B'});
    expect(session.allAnswersLocked, isTrue);
  });

  testWidgets(
      'Topic breakdown ranks weak topics first and starts targeted review',
      (tester) async {
    final result = await repo.finishSession(
        attemptId: id,
        quizId: 'inf_t1_q1',
        topicId: 'inf_t1',
        subjectId: 'sub_inf',
        quizTitle: 'Sınaq',
        questions: const [],
        fallbackElapsed: Duration.zero);
    expect(result.topicScores.first.title, 'Say sistemləri');
    final subject = (await deps.catalogRepository.getSubjects())
        .firstWhere((s) => s.id == 'sub_inf');
    await open(tester, QuizResultScreen(result: result, subject: subject));
    expect(find.text('1/3 düzgün · 33%'), findsOneWidget);
    expect(
        find.text('Say sistemləri · İkilik sistemi təkrarla · 4 sual həll et'),
        findsOneWidget);
    final button = find.text('Zəif mövzuları təkrarla');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Sual №2'), findsOneWidget);
    expect(calls.last, 'POST ${ApiConstants.weakTopicsReview}');
  });
}
