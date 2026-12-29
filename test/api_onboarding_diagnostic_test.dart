import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/onboarding/onboarding_controller.dart';

void main() {
  test('Public onboarding tracks, diagnostic fetch, and stateless check work end-to-end', () async {
    const trackId = '11111111-1111-1111-1111-111111111111';
    const q1 = '22222222-2222-2222-2222-222222222222';
    const q2 = '33333333-3333-3333-3333-333333333333';
    const q3 = '44444444-4444-4444-4444-444444444444';
    const subjLogic = '55555555-5555-5555-5555-555555555555';
    const subjInfo = '66666666-6666-6666-6666-666666666666';

    final requests = <String>[];
    final client = MockClient((req) async {
      requests.add('${req.method} ${req.url.path}${req.url.hasQuery ? '?${req.url.query}' : ''}');
      if (req.method == 'GET' && req.url.path == '/api/v1/public/onboarding/tracks') {
        expect(req.headers['Authorization'], isNull);
        return http.Response(
          jsonEncode([
            {
              'id': trackId,
              'code': 'MAGISTRATURA',
              'name': 'Magistratura',
              'ordinal': 1,
              'diagnosticQuestionCount': 3,
            }
          ]),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (req.method == 'GET' && req.url.path == '/api/v1/public/onboarding/diagnostic') {
        expect(req.url.queryParameters['trackId'], trackId);
        expect(req.headers['Authorization'], isNull);
        return http.Response(
          jsonEncode({
            'trackId': trackId,
            'questions': [
              {
                'questionId': q1,
                'subjectId': subjLogic,
                'text': 'Sual 1',
                'imageUrl': null,
                'hint': 'İpucu 1',
                'options': [
                  {'label': 'A', 'text': 'Cavab A', 'imageUrl': null},
                  {'label': 'B', 'text': 'Cavab B', 'imageUrl': null},
                ],
              },
              {
                'questionId': q2,
                'subjectId': subjLogic,
                'text': 'Sual 2',
                'imageUrl': null,
                'hint': null,
                'options': [
                  {'label': 'A', 'text': 'Cavab A', 'imageUrl': null},
                  {'label': 'B', 'text': 'Cavab B', 'imageUrl': null},
                ],
              },
              {
                'questionId': q3,
                'subjectId': subjInfo,
                'text': 'Sual 3',
                'imageUrl': null,
                'hint': null,
                'options': [
                  {'label': 'A', 'text': 'Cavab A', 'imageUrl': null},
                  {'label': 'B', 'text': 'Cavab B', 'imageUrl': null},
                ],
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (req.method == 'POST' && req.url.path == '/api/v1/public/onboarding/diagnostic/check') {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(body['trackId'], trackId);
        expect((body['answers'] as List), hasLength(3));
        return http.Response(
          jsonEncode({
            'trackId': trackId,
            'diagnosticScorePercent': 67,
            'correctCount': 2,
            'totalCount': 3,
            'recommendedSubjectId': subjInfo,
            'recommendedTopicId': '77777777-7777-7777-7777-777777777777',
            'results': [
              {
                'questionId': q1,
                'subjectId': subjLogic,
                'correct': true,
                'selectedLabel': 'A',
                'correctLabel': 'A',
                'explanation': 'İzah 1',
              },
              {
                'questionId': q2,
                'subjectId': subjLogic,
                'correct': true,
                'selectedLabel': 'B',
                'correctLabel': 'B',
                'explanation': 'İzah 2',
              },
              {
                'questionId': q3,
                'subjectId': subjInfo,
                'correct': false,
                'selectedLabel': 'A',
                'correctLabel': 'B',
                'explanation': 'İzah 3',
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('Not found', 404);
    });

    final store = MemoryKeyValueStore();
    final auth = ApiAuthRepository(store: store, httpClient: client);
    List<({String questionId, String selectedLabel})>? savedAnswers;

    final controller = OnboardingController()
      ..configureRemoteApi(
        tracksLoader: auth.fetchPublicOnboardingTracks,
        diagnosticLoader: auth.fetchPublicDiagnosticQuestions,
        diagnosticChecker: (tid, ans) =>
            auth.checkPublicDiagnostic(trackId: tid, answers: ans),
        onDiagnosticCompleted: (tid, ans) async {
          savedAnswers = ans;
        },
      );

    await controller.loadTracks();
    expect(controller.tracks, hasLength(1));
    expect(controller.selectedTrack?.id, trackId);
    expect(controller.selectedTrack?.diagnosticQuestionCount, 3);

    controller.continueFromTrack();
    controller.selectLevel(ExperienceLevel.intermediate);
    controller.continueFromLevel();

    await controller.startDiagnostic();
    expect(controller.stage, OnboardingStage.diagnosticQuiz);
    expect(controller.questions, hasLength(3));
    expect(controller.currentQuestion!.hasImmediateAnswer, isFalse);
    expect(controller.currentQuestion!.hint, 'İpucu 1');

    // Q1 -> A (advances immediately without local answer)
    controller.selectOption('A');
    controller.checkAnswer();
    expect(controller.questionIndex, 1);

    // Q2 -> B
    controller.selectOption('B');
    controller.checkAnswer();
    expect(controller.questionIndex, 2);

    // Q3 -> A (triggers server grading)
    controller.selectOption('A');
    controller.checkAnswer();
    await pumpEventQueue();

    expect(controller.stage, OnboardingStage.hookResult);
    expect(controller.correctCount, 2);
    expect(controller.totalCount, 3);
    expect(controller.scorePercent, 67);
    expect(controller.answers[2].question.correctOptionId, 'B');
    expect(controller.answers[2].question.explanation, 'İzah 3');
    expect(savedAnswers, hasLength(3));
    expect(requests, [
      'GET /api/v1/public/onboarding/tracks',
      'GET /api/v1/public/onboarding/diagnostic?trackId=$trackId',
      'POST /api/v1/public/onboarding/diagnostic/check',
    ]);

    controller.dispose();
    auth.dispose();
  });
}
