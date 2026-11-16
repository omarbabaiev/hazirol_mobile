import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/constants/api_constants.dart';
import 'package:hazirol_mobile/data/models/api_error.dart';
import 'package:hazirol_mobile/data/models/auth_models.dart';
import 'package:hazirol_mobile/data/models/billing_models.dart';
import 'package:hazirol_mobile/data/models/catalog_models.dart';
import 'package:hazirol_mobile/data/models/content_models.dart';
import 'package:hazirol_mobile/data/models/entitlement_models.dart';
import 'package:hazirol_mobile/data/models/exam_models.dart';
import 'package:hazirol_mobile/data/models/file_storage_models.dart';
import 'package:hazirol_mobile/data/models/gamification_models.dart';
import 'package:hazirol_mobile/data/models/mobile_models.dart';
import 'package:hazirol_mobile/data/models/progress_api_models.dart';
import 'package:hazirol_mobile/data/models/support_models.dart';

/// Verifies the mobile client against `api-docs.json` (backend swagger).
void main() {
  final spec = jsonDecode(File('api-docs.json').readAsStringSync())
      as Map<String, dynamic>;
  final paths = (spec['paths'] as Map<String, dynamic>);
  final schemas = (spec['components'] as Map<String, dynamic>)['schemas']
      as Map<String, dynamic>;

  String normalize(String path) =>
      path.replaceAll(RegExp(r'\{[^}]+\}'), '{}').replaceAll('/X', '/{}');

  final specPaths = <String, Set<String>>{
    for (final e in paths.entries)
      normalize(e.key): (e.value as Map<String, dynamic>)
          .keys
          .map((m) => m.toUpperCase())
          .toSet(),
  };

  const x = 'X';
  final constants = <String, String>{
    'register': ApiConstants.register,
    'verifyOtp': ApiConstants.verifyOtp,
    'checkOtp': ApiConstants.checkOtp,
    'resendOtp': ApiConstants.resendOtp,
    'login': ApiConstants.login,
    'refresh': ApiConstants.refresh,
    'logout': ApiConstants.logout,
    'forgotPassword': ApiConstants.forgotPassword,
    'changePassword': ApiConstants.changePassword,
    'setPassword': ApiConstants.setPassword,
    'googleMobile': ApiConstants.googleMobile,
    'updateUser': ApiConstants.updateUser,
    'fileImageUpload': ApiConstants.fileImageUpload,
    'fileUrl': ApiConstants.fileUrl(x),
    'fileDownload': ApiConstants.fileDownload(x),
    'fileDelete': ApiConstants.fileDelete(x),
    'catalogTracks': ApiConstants.catalogTracks,
    'myTracks': ApiConstants.myTracks,
    'myTrack': ApiConstants.myTrack(x),
    'myTrackActive': ApiConstants.myTrackActive(x),
    'subjects': ApiConstants.subjects,
    'subjectTopics': ApiConstants.subjectTopics(x),
    'subjectMocks': ApiConstants.subjectMocks(x),
    'topicQuizzes': ApiConstants.topicQuizzes(x),
    'generalMocks': ApiConstants.generalMocks,
    'attempts': ApiConstants.attempts,
    'attemptsHistory': ApiConstants.attemptsHistory,
    'attemptsInProgress': ApiConstants.attemptsInProgress,
    'attempt': ApiConstants.attempt(x),
    'attemptFinish': ApiConstants.attemptFinish(x),
    'attemptResult': ApiConstants.attemptResult(x),
    'attemptAnswer': ApiConstants.attemptAnswer(x, x),
    'attemptFlag': ApiConstants.attemptFlag(x, x),
    'mistakes': ApiConstants.mistakes,
    'mistakesSummary': ApiConstants.mistakesSummary,
    'mistakesReplay': ApiConstants.mistakesReplay,
    'weakTopicsReview': ApiConstants.weakTopicsReview,
    'progressOverview': ApiConstants.progressOverview,
    'progressStatistics': ApiConstants.progressStatistics,
    'progressAnalytics': ApiConstants.progressAnalytics,
    'progressPrediction': ApiConstants.progressPrediction,
    'progressDailyPlan': ApiConstants.progressDailyPlan,
    'progressExamPrep': ApiConstants.progressExamPrep,
    'progressGoal': ApiConstants.progressGoal,
    'progressSubjectTopics': ApiConstants.progressSubjectTopics(x),
    'gamificationProfile': ApiConstants.gamificationProfile,
    'checkIn': ApiConstants.checkIn,
    'xpHistory': ApiConstants.xpHistory,
    'leaderboardDaily': ApiConstants.leaderboardDaily,
    'leaderboardWeekly': ApiConstants.leaderboardWeekly,
    'leaderboardMonthly': ApiConstants.leaderboardMonthly,
    'leaderboardYearly': ApiConstants.leaderboardYearly,
    'leaderboardAllTime': ApiConstants.leaderboardAllTime,
    'entitlementAccess': ApiConstants.entitlementAccess,
    'billingStore': ApiConstants.billingStore,
    'billingSubscription': ApiConstants.billingSubscription,
    'billingSubscriptionCancel': ApiConstants.billingSubscriptionCancel,
    'billingSubscriptionSubject': ApiConstants.billingSubscriptionSubject,
    'billingPurchases': ApiConstants.billingPurchases,
    'billingPayments': ApiConstants.billingPayments,
    'billingReferral': ApiConstants.billingReferral,
    'billingCoins': ApiConstants.billingCoins,
    'billingCoinTransactions': ApiConstants.billingCoinTransactions,
    'promoRedeem': ApiConstants.promoRedeem,
    'promoQuote': ApiConstants.promoQuote,
    'promoMine': ApiConstants.promoMine,
    'saved': ApiConstants.saved,
    'savedIds': ApiConstants.savedIds,
    'savedItem': ApiConstants.savedItem(x, x),
    'topicNote': ApiConstants.topicNote(x),
    'mobileHome': ApiConstants.mobileHome,
    'mobileBanners': ApiConstants.mobileBanners,
    'notifications': ApiConstants.notifications,
    'notificationPreferences': ApiConstants.notificationPreferences,
    'pushTokens': ApiConstants.pushTokens,
    'faqs': ApiConstants.faqs,
    'legal': ApiConstants.legal(x),
    'supportMessages': ApiConstants.supportMessages,
    'contactUs': ApiConstants.contactUs,
  };

  group('ApiConstants', () {
    for (final e in constants.entries) {
      test('${e.key} exists in swagger', () {
        expect(specPaths.containsKey(normalize(e.value)), isTrue,
            reason: '${e.value} is not in api-docs.json');
      });
    }

    test('no admin endpoints are used', () {
      for (final value in constants.values) {
        expect(value.contains('/admin'), isFalse, reason: value);
      }
    });
  });

  group('Repositories', () {
    final callPattern = RegExp(
      r'_client\s*\.\s*(get|getList|getBytes|post|postRawString|postMultipart|put|patch|delete)\s*\(\s*ApiConstants\.(\w+)',
      multiLine: true,
    );
    final repoFiles = Directory('lib/data/repositories')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));

    for (final file in repoFiles) {
      final name = file.uri.pathSegments.last;
      test('$name calls only documented method + path pairs', () {
        final source = file.readAsStringSync();
        final matches = callPattern.allMatches(source).toList();
        expect(matches, isNotEmpty);
        for (final m in matches) {
          final method = switch (m.group(1)!) {
            'getList' || 'getBytes' => 'GET',
            'postRawString' => 'POST',
            'postMultipart' => 'POST',
            final other => other.toUpperCase(),
          };
          final constant = m.group(2)!;
          final path = constants[constant];
          expect(path, isNotNull, reason: 'ApiConstants.$constant not mapped');
          final methods = specPaths[normalize(path!)];
          expect(methods, isNotNull, reason: path);
          expect(methods!.contains(method), isTrue,
              reason: '$method $path is not in api-docs.json');
        }
      });
    }
  });

  Map<String, dynamic> resolve(Map<String, dynamic> schema) {
    final ref = schema[r'$ref'] as String?;
    if (ref != null) {
      return resolve(schemas[ref.split('/').last] as Map<String, dynamic>);
    }
    for (final key in ['allOf', 'oneOf', 'anyOf']) {
      final list = schema[key] as List?;
      if (list != null && list.isNotEmpty) {
        final merged = <String, dynamic>{'type': 'object', 'properties': {}};
        for (final part in list) {
          final r = resolve(part as Map<String, dynamic>);
          (merged['properties'] as Map).addAll(
            (r['properties'] as Map?) ?? const {},
          );
          if (r['type'] != null && r['type'] != 'object') return r;
        }
        return merged;
      }
    }
    return schema;
  }

  String? typeOf(Map<String, dynamic> schema) {
    final t = schema['type'];
    if (t is String) return t;
    if (t is List) return t.firstWhere((e) => e != 'null', orElse: () => null);
    if (schema['properties'] != null) return 'object';
    return null;
  }

  dynamic sample(Map<String, dynamic> raw, [int depth = 0]) {
    final schema = resolve(raw);
    if (depth > 8) return null;
    final enums = schema['enum'] as List?;
    if (enums != null && enums.isNotEmpty) return enums.first;
    switch (typeOf(schema)) {
      case 'object':
        final props = (schema['properties'] as Map<String, dynamic>?) ?? {};
        final extra = schema['additionalProperties'];
        return {
          for (final p in props.entries)
            p.key: sample(p.value as Map<String, dynamic>, depth + 1),
          if (extra is Map<String, dynamic>) 'key': sample(extra, depth + 1),
        };
      case 'array':
        return [
          sample((schema['items'] as Map<String, dynamic>?) ?? {}, depth + 1),
        ];
      case 'integer':
        return 3;
      case 'number':
        return 2.5;
      case 'boolean':
        return true;
      case 'string':
        return switch (schema['format']) {
          'uuid' => '11111111-2222-3333-4444-555555555555',
          'date-time' => '2026-09-01T10:00:00Z',
          'date' => '2026-09-01',
          _ => 'text',
        };
      default:
        return null;
    }
  }

  Set<String> propertiesOf(String schemaName) {
    final schema = resolve(schemas[schemaName] as Map<String, dynamic>);
    return ((schema['properties'] as Map<String, dynamic>?) ?? {}).keys.toSet();
  }

  String? fromJsonBody(String source, String className) {
    final start = source.indexOf('factory $className.fromJson');
    if (start < 0) return null;
    final rest = source.substring(start + 1);
    final end =
        RegExp(r'\n(  factory |  [A-Z]\w* \w+\(|class |\}\n)').firstMatch(rest);
    return rest.substring(0, end?.start ?? rest.length);
  }

  // class -> (file, candidate swagger schemas, parser)
  final models =
      <String, (String, List<String>, Object Function(Map<String, dynamic>))>{
    'CatalogTrack': (
      'catalog_models',
      ['TrackResponse'],
      CatalogTrack.fromJson
    ),
    'TrackEnrollment': (
      'catalog_models',
      ['TrackEnrollmentView'],
      TrackEnrollment.fromJson
    ),
    'CatalogSubject': (
      'catalog_models',
      ['SubjectResponse'],
      CatalogSubject.fromJson
    ),
    'CatalogTopic': (
      'catalog_models',
      ['TopicResponse'],
      CatalogTopic.fromJson
    ),
    'CatalogQuiz': ('catalog_models', ['QuizResponse'], CatalogQuiz.fromJson),
    'ExamOption': (
      'exam_models',
      ['AttemptOptionResponse', 'OptionResponse'],
      ExamOption.fromJson
    ),
    'AttemptQuestion': (
      'exam_models',
      ['AttemptQuestionResponse'],
      AttemptQuestion.fromJson
    ),
    'ExamAttempt': ('exam_models', ['AttemptResponse'], ExamAttempt.fromJson),
    'AttemptSummary': (
      'exam_models',
      ['AttemptSummaryResponse'],
      AttemptSummary.fromJson
    ),
    'SubjectScore': (
      'exam_models',
      ['SubjectScoreResponse'],
      SubjectScore.fromJson
    ),
    'ResultItem': ('exam_models', ['ResultItemResponse'], ResultItem.fromJson),
    'AttemptResult': (
      'exam_models',
      ['AttemptResultResponse'],
      AttemptResult.fromJson
    ),
    'ExamMistake': ('exam_models', ['MistakeResponse'], ExamMistake.fromJson),
    'MistakeSubjectCount': (
      'exam_models',
      ['SubjectCount'],
      MistakeSubjectCount.fromJson
    ),
    'MistakeSummary': (
      'exam_models',
      ['MistakeSummaryResponse'],
      MistakeSummary.fromJson
    ),
    'SubjectProgressApi': (
      'progress_api_models',
      ['SubjectProgressView'],
      SubjectProgressApi.fromJson
    ),
    'ProgressOverview': (
      'progress_api_models',
      ['ProgressOverviewView'],
      ProgressOverview.fromJson
    ),
    'TopicProgressApi': (
      'progress_api_models',
      ['TopicProgressView'],
      TopicProgressApi.fromJson
    ),
    'DayStat': ('progress_api_models', ['DayStat'], DayStat.fromJson),
    'ProgressStatistics': (
      'progress_api_models',
      ['StatisticsView'],
      ProgressStatistics.fromJson
    ),
    'SubjectAnalytics': (
      'progress_api_models',
      ['SubjectAnalytics'],
      SubjectAnalytics.fromJson
    ),
    'ProgressAnalytics': (
      'progress_api_models',
      ['AnalyticsView'],
      ProgressAnalytics.fromJson
    ),
    'SubjectPrediction': (
      'progress_api_models',
      ['SubjectPrediction'],
      SubjectPrediction.fromJson
    ),
    'TopicRecommendation': (
      'progress_api_models',
      ['TopicRecommendation'],
      TopicRecommendation.fromJson
    ),
    'ScorePrediction': (
      'progress_api_models',
      ['ScorePredictionView'],
      ScorePrediction.fromJson
    ),
    'PlanItem': ('progress_api_models', ['PlanItemView'], PlanItem.fromJson),
    'DailyPlan': ('progress_api_models', ['DailyPlanView'], DailyPlan.fromJson),
    'ExamGoal': ('progress_api_models', ['ExamGoalView'], ExamGoal.fromJson),
    'PrepDay': ('progress_api_models', ['PrepDay'], PrepDay.fromJson),
    'ExamPrep': ('progress_api_models', ['ExamPrepView'], ExamPrep.fromJson),
    'GamificationProfile': (
      'gamification_models',
      ['ProfileView'],
      GamificationProfile.fromJson
    ),
    'CheckInResult': (
      'gamification_models',
      ['CheckInView'],
      CheckInResult.fromJson
    ),
    'LeaderboardApiEntry': (
      'gamification_models',
      ['Entry'],
      LeaderboardApiEntry.fromJson
    ),
    'LeaderboardMe': ('gamification_models', ['Me'], LeaderboardMe.fromJson),
    'LeaderboardBoard': (
      'gamification_models',
      ['LeaderboardView'],
      LeaderboardBoard.fromJson
    ),
    'XpEntry': ('gamification_models', ['XpEntryView'], XpEntry.fromJson),
    'SubscriptionOffer': (
      'billing_models',
      ['SubscriptionOffer'],
      SubscriptionOffer.fromJson
    ),
    'ItemOffer': ('billing_models', ['ItemOffer'], ItemOffer.fromJson),
    'BundleComparison': (
      'billing_models',
      ['BundleComparison'],
      BundleComparison.fromJson
    ),
    'ActiveDiscount': (
      'billing_models',
      ['ActiveDiscount'],
      ActiveDiscount.fromJson
    ),
    'Storefront': ('billing_models', ['StorefrontView'], Storefront.fromJson),
    'SubscriptionChangeOption': (
      'billing_models',
      ['Option'],
      SubscriptionChangeOption.fromJson
    ),
    'BillingSubscription': (
      'billing_models',
      ['SubscriptionView'],
      BillingSubscription.fromJson
    ),
    'RetentionOffer': (
      'billing_models',
      ['RetentionOffer'],
      RetentionOffer.fromJson
    ),
    'CancelSubscriptionResult': (
      'billing_models',
      ['CancelView'],
      CancelSubscriptionResult.fromJson
    ),
    'OwnedItem': ('billing_models', ['Item'], OwnedItem.fromJson),
    'OwnedItems': ('billing_models', ['OwnedItemsView'], OwnedItems.fromJson),
    'BillingPayment': (
      'billing_models',
      ['PaymentView'],
      BillingPayment.fromJson
    ),
    'PromoRedemption': (
      'billing_models',
      ['RedemptionView'],
      PromoRedemption.fromJson
    ),
    'MyPromoCodes': (
      'billing_models',
      ['MyPromoCodesView'],
      MyPromoCodes.fromJson
    ),
    'PromoQuote': ('billing_models', ['PromoQuoteView'], PromoQuote.fromJson),
    'PurchaseResult': (
      'billing_models',
      ['PurchaseResultView'],
      PurchaseResult.fromJson
    ),
    'ReferralInfo': ('billing_models', ['ReferralView'], ReferralInfo.fromJson),
    'CoinWallet': ('billing_models', ['CoinWalletView'], CoinWallet.fromJson),
    'CoinTransaction': (
      'billing_models',
      ['CoinTransactionView'],
      CoinTransaction.fromJson
    ),
    'AppBanner': ('mobile_models', ['BannerView'], AppBanner.fromJson),
    'HomeContinueCard': (
      'mobile_models',
      ['ContinueCard'],
      HomeContinueCard.fromJson
    ),
    'HomeTrack': ('mobile_models', ['Track'], HomeTrack.fromJson),
    'MobileHome': ('mobile_models', ['HomeView'], MobileHome.fromJson),
    'PaywallOffer': (
      'entitlement_models',
      ['OfferResponse', 'Offer'],
      PaywallOffer.fromJson
    ),
    'LimitUsage': (
      'entitlement_models',
      ['LimitUsageResponse', 'LimitUsage'],
      LimitUsage.fromJson
    ),
    'PaywallDecision': (
      'entitlement_models',
      ['EntitlementDecisionResponse', 'EntitlementDecision'],
      PaywallDecision.fromJson
    ),
    'EntitlementSummary': (
      'entitlement_models',
      ['EntitlementSummaryResponse'],
      EntitlementSummary.fromJson
    ),
    'ContentSavedItem': (
      'content_models',
      ['SavedItemResponse'],
      ContentSavedItem.fromJson
    ),
    'FaqItem': ('support_models', ['FaqView'], FaqItem.fromJson),
    'LegalPage': ('support_models', ['LegalPageView'], LegalPage.fromJson),
    'SupportMessage': (
      'support_models',
      ['ContactMessageView'],
      SupportMessage.fromJson
    ),
    'InboxNotification': (
      'support_models',
      ['InboxItemView'],
      InboxNotification.fromJson
    ),
    'NotificationPreferences': (
      'support_models',
      ['PreferenceView'],
      NotificationPreferences.fromJson
    ),
    'AuthenticationResponse': (
      'auth_models',
      ['AuthenticationResponse', 'TokenResponse'],
      AuthenticationResponse.fromJson
    ),
    'RegisteredUser': (
      'auth_models',
      ['UserCreateResponse'],
      RegisteredUser.fromJson
    ),
    'ApiError': ('api_error', ['ApiError'], ApiError.fromJson),
    'UploadedFile': (
      'file_storage_models',
      ['UploadFileResponseDto'],
      UploadedFile.fromJson
    ),
    'FileUrl': (
      'file_storage_models',
      ['FileUrlResponseDto'],
      FileUrl.fromJson
    ),
  };

  group('Models', () {
    final keyPattern = RegExp(r"""json\[['"](\w+)['"]\]""");
    const forwardCompatibleFields = <String, Set<String>>{
      // Mobile uses this only when a backend rollout exposes it. Until then
      // subjects_controller.dart derives the visible progress ring from the
      // documented topic/overview fields.
      'SubjectProgressApi': {'progressPct'},
    };

    for (final e in models.entries) {
      final className = e.key;
      final (file, candidates, parse) = e.value;

      test('$className reads only swagger fields', () {
        final source = File('lib/data/models/$file.dart').readAsStringSync();
        final body = fromJsonBody(source, className);
        expect(body, isNotNull, reason: '$className.fromJson not found');
        final keys =
            keyPattern.allMatches(body!).map((m) => m.group(1)!).toSet();
        expect(keys, isNotEmpty, reason: 'no json[...] reads found');
        final allowed = candidates.expand(propertiesOf).toSet();
        final unknown = keys
            .difference(allowed)
            .difference(forwardCompatibleFields[className] ?? const {});
        expect(unknown, isEmpty,
            reason: '$className reads $unknown, not in $candidates');
      });

      test('$className parses swagger sample and empty object', () {
        for (final schema in candidates) {
          final json = sample({r'$ref': '#/components/schemas/$schema'});
          expect(() => parse(Map<String, dynamic>.from(json as Map)),
              returnsNormally);
        }
        expect(() => parse(<String, dynamic>{}), returnsNormally);
      });
    }
  });
}
