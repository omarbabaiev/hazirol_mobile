import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/utils/jwt_claims.dart';
import 'package:hazirol_mobile/data/models/entitlement_models.dart';
import 'package:hazirol_mobile/data/models/exam_models.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';

String _jwt(Map<String, dynamic> payload) {
  String part(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  return '${part({'alg': 'none'})}.${part(payload)}.sig';
}

void main() {
  group('JwtClaims', () {
    test('reads Keycloak claims', () {
      final claims = JwtClaims.tryParse(_jwt({
        'sub': 'user-1',
        'email': 'a@b.az',
        'preferred_username': 'omar',
        'given_name': 'Ömər',
        'family_name': 'Babayev',
        'exp': 1790000000,
      }))!;

      expect(claims.subject, 'user-1');
      expect(claims.email, 'a@b.az');
      expect(claims.username, 'omar');
      expect(claims.fullName, 'Ömər Babayev');
      expect(claims.expiresAt,
          DateTime.fromMillisecondsSinceEpoch(1790000000 * 1000));
    });

    test('prefers name claim over given/family', () {
      final claims =
          JwtClaims.tryParse(_jwt({'name': 'Full Name', 'given_name': 'X'}))!;
      expect(claims.fullName, 'Full Name');
    });

    test('returns null for malformed tokens', () {
      expect(JwtClaims.tryParse(null), isNull);
      expect(JwtClaims.tryParse(''), isNull);
      expect(JwtClaims.tryParse('abc'), isNull);
      expect(JwtClaims.tryParse('a.%%%.c'), isNull);
    });
  });

  group('Plans and paywall', () {
    test('PlanTier round-trips swagger values', () {
      for (final tier in PlanTier.values) {
        expect(PlanTier.fromApi(tier.api), tier);
      }
      expect(PlanTier.fromApi(null), PlanTier.free);
      expect(
        SubscriptionPlanX.fromTier(PlanTier.full),
        SubscriptionPlan.full,
      );
    });

    test('every swagger paywall reason maps to a specific copy', () {
      const expected = {
        'TOPIC_LOCKED': PaywallReason.lockedTopic,
        'QUIZ_VARIANT_LOCKED': PaywallReason.lockedTopic,
        'SUBJECT_NOT_IN_PLAN': PaywallReason.lockedTopic,
        'GENERAL_MOCK_NOT_IN_PLAN': PaywallReason.fullExamLimit,
        'MONTHLY_LIMIT_REACHED': PaywallReason.subjectExamLimit,
        'DEMO_ALREADY_USED': PaywallReason.fullExamLimit,
        'EXPLANATION_LIMIT_REACHED': PaywallReason.explanationLocked,
        'FULL_PLAN_ONLY': PaywallReason.upgradeToFull,
        'PAID_PLAN_ONLY': PaywallReason.upgradeToFull,
        'NO_CREDITS_LEFT': PaywallReason.subjectExamLimit,
        'NOT_A_SINGLE_SUBJECT_PLAN': PaywallReason.upgradeToFull,
      };
      expected.forEach((api, reason) {
        expect(PaywallReasonApi.fromApi(api), reason, reason: api);
      });
    });

    test('subject codes map to known subjects', () {
      expect(SubjectIdX.fromCode('LOGIC'), SubjectId.logic);
      expect(SubjectIdX.fromCode('informatics'), SubjectId.informatics);
      expect(SubjectIdX.fromCode('ENGLISH'), SubjectId.english);
      expect(SubjectIdX.fromCode(null), isNull);
    });

    test('formatAzn', () {
      expect(formatAzn(9), '9 AZN');
      expect(formatAzn(9.5), '9.50 AZN');
    });
  });

  group('Exam models', () {
    test('attempt questions are ordered by position', () {
      final attempt = ExamAttempt.fromJson({
        'attemptId': 'a1',
        'questions': [
          {'questionId': 'q2', 'position': 2, 'options': []},
          {'questionId': 'q1', 'position': 1, 'options': []},
        ],
      });
      expect(attempt.attemptId, 'a1');
      expect(attempt.questions.map((q) => q.position), [1, 2]);
    });

    test('attempt without questions parses to empty list', () {
      expect(ExamAttempt.fromJson({'attemptId': 'a1'}).questions, isEmpty);
    });
  });
}
