import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/bindings/auth_binding.dart';
import 'package:hazirol_mobile/app/bindings/main_binding.dart';
import 'package:hazirol_mobile/app/bindings/tests_binding.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/widgets/app_screen_background.dart';
import 'package:hazirol_mobile/modules/achievements/achievement_detail_view.dart';
import 'package:hazirol_mobile/modules/achievements/achievements_view.dart';
import 'package:hazirol_mobile/modules/coins/coin_wallet_controller.dart';
import 'package:hazirol_mobile/modules/coins/coin_wallet_view.dart';
import 'package:hazirol_mobile/modules/auth/forgot_password/forgot_password_view.dart';
import 'package:hazirol_mobile/modules/auth/login/login_view.dart';
import 'package:hazirol_mobile/modules/auth/register/register_view.dart';
import 'package:hazirol_mobile/modules/auth/verify_otp/verify_otp_view.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_user_sheet.dart';
import 'package:hazirol_mobile/modules/main/main_view.dart';
import 'package:hazirol_mobile/modules/mistakes/mistakes_controller.dart';
import 'package:hazirol_mobile/modules/mistakes/mistakes_view.dart';
import 'package:hazirol_mobile/modules/mock_exam/mock_exam_controller.dart';
import 'package:hazirol_mobile/modules/mock_exam/mock_exam_view.dart';
import 'package:hazirol_mobile/modules/notifications/notifications_controller.dart';
import 'package:hazirol_mobile/modules/notifications/notifications_view.dart';
import 'package:hazirol_mobile/modules/onboarding/onboarding_view.dart';
import 'package:hazirol_mobile/modules/profile/profile_edit_view.dart';
import 'package:hazirol_mobile/modules/profile/profile_settings_view.dart';
import 'package:hazirol_mobile/modules/profile/profile_view.dart';
import 'package:hazirol_mobile/modules/promo/promo_controller.dart';
import 'package:hazirol_mobile/modules/promo/promo_view.dart';
import 'package:hazirol_mobile/modules/saved/saved_controller.dart';
import 'package:hazirol_mobile/modules/saved/saved_view.dart';
import 'package:hazirol_mobile/modules/splash/splash_view.dart';
import 'package:hazirol_mobile/modules/stats/stats_controller.dart';
import 'package:hazirol_mobile/modules/stats/stats_view.dart';
import 'package:hazirol_mobile/modules/store/store_controller.dart';
import 'package:hazirol_mobile/modules/store/store_view.dart';
import 'package:hazirol_mobile/modules/store/subscription_view.dart';
import 'package:hazirol_mobile/modules/store/vip_view.dart';
import 'package:hazirol_mobile/modules/subjects/subject_content_view.dart';
import 'package:hazirol_mobile/modules/subjects/subjects_controller.dart';
import 'package:hazirol_mobile/modules/subjects/subjects_view.dart';
import 'package:hazirol_mobile/modules/subjects/topic_content_view.dart';
import 'package:hazirol_mobile/modules/support/help_center_controller.dart';
import 'package:hazirol_mobile/modules/support/help_center_view.dart';
import 'package:hazirol_mobile/modules/support/legal_controller.dart';
import 'package:hazirol_mobile/modules/support/legal_view.dart';
import 'package:hazirol_mobile/modules/tests/result/result_view.dart';
import 'package:hazirol_mobile/modules/tests/session/session_view.dart';
import 'package:hazirol_mobile/modules/tests/start_fresh/start_fresh_view.dart';
import 'package:hazirol_mobile/modules/tracks/track_select_view.dart';
import 'package:hazirol_mobile/modules/payments/payments_controller.dart';
import 'package:hazirol_mobile/modules/payments/payments_view.dart';
import 'package:hazirol_mobile/modules/ranks/rank_map_view.dart';
import 'package:hazirol_mobile/modules/referral/referral_controller.dart';
import 'package:hazirol_mobile/modules/referral/referral_view.dart';
import 'package:hazirol_mobile/modules/xp_history/xp_history_controller.dart';
import 'package:hazirol_mobile/modules/xp_history/xp_history_view.dart';

abstract class AppPages {
  static const initial = AppRoutes.splash;

  static final _screenBg = AppScreenBackgroundMiddleware();

  /// Every route paints its own opaque gradient so transitions stay clean.
  static final routes = _pages
      .map(
        (page) => page.copy(
          middlewares: [
            ...?page.middlewares,
            _screenBg,
          ],
        ),
      )
      .toList(growable: false);

  static final _pages = <GetPage>[
    GetPage(
      name: AppRoutes.splash,
      page: () => const SplashView(),
    ),
    GetPage(
      name: AppRoutes.onboarding,
      page: () => const OnboardingView(),
    ),
    GetPage(
      name: AppRoutes.trackSelect,
      page: () => const TrackSelectView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<TrackSelectController>(() => TrackSelectController());
      }),
    ),
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginView(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: AppRoutes.register,
      page: () => const RegisterView(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: AppRoutes.forgotPassword,
      page: () => const ForgotPasswordView(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: AppRoutes.verifyOtp,
      page: () => const VerifyOtpView(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: AppRoutes.home,
      page: () => const MainView(),
      binding: MainBinding(),
    ),
    GetPage(
      name: AppRoutes.profile,
      page: () => const ProfileView(),
      binding: MainBinding(),
    ),
    GetPage(
      name: AppRoutes.subjects,
      page: () => const SubjectsView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<SubjectsController>(() => SubjectsController());
      }),
    ),
    GetPage(
      name: AppRoutes.subjectContent,
      page: () => const SubjectContentView(),
    ),
    GetPage(
      name: AppRoutes.topicContent,
      page: () => const TopicContentView(),
    ),
    GetPage(
      name: AppRoutes.startFresh,
      page: () => const StartFreshView(),
      binding: StartFreshBinding(),
    ),
    GetPage(
      name: AppRoutes.testSession,
      page: () => const SessionView(),
      binding: SessionBinding(),
    ),
    GetPage(
      name: AppRoutes.testResult,
      page: () => const ResultView(),
      binding: ResultBinding(),
    ),
    GetPage(
      name: AppRoutes.mistakes,
      page: () => const MistakesView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<MistakesController>(() => MistakesController());
      }),
    ),
    GetPage(
      name: AppRoutes.mockExam,
      page: () => const MockExamView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<MockExamController>(() => MockExamController());
      }),
    ),
    GetPage(
      name: AppRoutes.stats,
      page: () => const StatsView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<StatsController>(() => StatsController());
      }),
    ),
    GetPage(
      name: AppRoutes.achievements,
      page: () => const AchievementsView(),
    ),
    GetPage(
      name: AppRoutes.achievementDetail,
      page: () => const AchievementDetailView(),
      transition: Transition.cupertino,
      transitionDuration: const Duration(milliseconds: 380),
      opaque: true,
      popGesture: true,
    ),
    GetPage(
      name: AppRoutes.saved,
      page: () => const SavedView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<SavedController>(() => SavedController());
      }),
    ),
    GetPage(
      name: AppRoutes.promo,
      page: () => const PromoView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<PromoController>(() => PromoController());
      }),
    ),
    GetPage(
      name: AppRoutes.store,
      page: () => const StoreView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<StoreController>(() => StoreController());
      }),
    ),
    GetPage(
      name: AppRoutes.subscription,
      page: () => const SubscriptionView(),
    ),
    GetPage(
      name: AppRoutes.vip,
      page: () => const VipView(),
    ),
    GetPage(
      name: AppRoutes.notifications,
      page: () => const NotificationsView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<NotificationsController>(() => NotificationsController());
      }),
    ),
    GetPage(
      name: AppRoutes.helpCenter,
      page: () => const HelpCenterView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<HelpCenterController>(() => HelpCenterController());
      }),
    ),
    GetPage(
      name: AppRoutes.legal,
      page: () => const LegalView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<LegalController>(() => LegalController());
      }),
    ),
    GetPage(
      name: AppRoutes.xpHistory,
      page: () => const XpHistoryView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<XpHistoryController>(() => XpHistoryController());
      }),
    ),
    GetPage(
      name: AppRoutes.payments,
      page: () => const PaymentsView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<PaymentsController>(() => PaymentsController());
      }),
    ),
    GetPage(
      name: AppRoutes.referral,
      page: () => const ReferralView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<ReferralController>(() => ReferralController());
      }),
    ),
    GetPage(
      name: AppRoutes.coins,
      page: () => const CoinWalletView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<CoinWalletController>(() => CoinWalletController());
      }),
    ),
    GetPage(
      name: AppRoutes.rankMap,
      page: () => const RankMapView(),
    ),
    GetPage(
      name: AppRoutes.leaderboardProfile,
      page: () => const LeaderboardProfileView(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
    ),
    GetPage(
      name: AppRoutes.profileEdit,
      page: () => const ProfileEditView(),
    ),
    GetPage(
      name: AppRoutes.settings,
      page: () => const ProfileSettingsView(),
    ),
  ];
}
