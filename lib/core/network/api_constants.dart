abstract final class ApiConstants {
  /// Production API. Override with `--dart-define=API_BASE_URL=...`
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.hazirol.az',
  );

  static const connectTimeout = Duration(seconds: 20);
  static const receiveTimeout = Duration(seconds: 20);
  static const uploadTimeout = Duration(seconds: 60);

  static const _v1 = '/api/v1';

  // Public onboarding
  static const publicOnboardingTracks = '$_v1/public/onboarding/tracks';
  static const publicOnboardingDiagnostic = '$_v1/public/onboarding/diagnostic';
  static const publicOnboardingDiagnosticCheck =
      '$_v1/public/onboarding/diagnostic/check';

  // Public users
  static const register = '$_v1/public/users/register';
  static const verifyOtp = '$_v1/public/users/verify-otp';
  static const checkOtp = '$_v1/public/users/check-otp';
  static const resendOtp = '$_v1/public/users/resend-otp';

  // Auth
  static const login = '$_v1/auth/login';
  static const refresh = '$_v1/auth/refresh';
  static const logout = '$_v1/auth/logout';
  static const forgotPassword = '$_v1/auth/forgot-password';
  static const changePassword = '$_v1/auth/change-password';
  static const setPassword = '$_v1/auth/set-password';
  static const googleMobile = '$_v1/auth/google/mobile';
  static const appleMobile = '$_v1/auth/apple/mobile';

  /// Web OAuth client ID (hazirol-510816) — must match Keycloak audience.
  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue:
        '928093175391-i6tej1nmp7u3p3qk6mvkngj7dfvgeb2g.apps.googleusercontent.com',
  );

  /// iOS OAuth client ID (hazirol-510816).
  static const googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue:
        '928093175391-b3j7ikip3gshv00vcka1p6und438kvqi.apps.googleusercontent.com',
  );

  // Users
  static const me = '$_v1/users/me';
  static const meOnboarding = '$_v1/users/me/onboarding';
  static const meOnboardingDiagnostic = '$_v1/users/me/onboarding/diagnostic';
  static const mePreferences = '$_v1/users/me/preferences';
  static const updateUser = '$_v1/users/update';
  static const myTracks = '$_v1/users/me/tracks';
  static String myTrack(String trackId) =>
      '$_v1/users/me/tracks/${Uri.encodeComponent(trackId)}';
  static String myTrackActive(String trackId) =>
      '$_v1/users/me/tracks/${Uri.encodeComponent(trackId)}/active';
  static const devices = '$_v1/users/devices';
  static String myDevice(String id) =>
      '$_v1/users/devices/${Uri.encodeComponent(id)}';

  // Catalog
  static const catalogTracks = '$_v1/catalog/tracks';
  static const subjects = '$_v1/catalog/subjects';
  static const freeSamples = '$_v1/catalog/free-samples';
  static String subjectTopics(String subjectId) =>
      '$_v1/catalog/subjects/${Uri.encodeComponent(subjectId)}/topics';
  static String subjectMocks(String subjectId) =>
      '$_v1/catalog/subjects/${Uri.encodeComponent(subjectId)}/mocks';
  static String topicMocks(String topicId) =>
      '$_v1/catalog/topics/${Uri.encodeComponent(topicId)}/mocks';
  static String topicQuizzes(String topicId) =>
      '$_v1/catalog/topics/${Uri.encodeComponent(topicId)}/quizzes';
  static const generalMocks = '$_v1/catalog/general-mocks';

  // Exam
  static const attempts = '$_v1/exam/attempts';
  static const attemptsCustomPractice = '$_v1/exam/attempts/custom-practice';
  static const attemptsHistory = '$_v1/exam/attempts/history';
  static const attemptsInProgress = '$_v1/exam/attempts/in-progress';
  static String attempt(String id) =>
      '$_v1/exam/attempts/${Uri.encodeComponent(id)}';
  static String attemptAbandon(String id) =>
      '$_v1/exam/attempts/${Uri.encodeComponent(id)}/abandon';
  static String attemptFinish(String id) =>
      '$_v1/exam/attempts/${Uri.encodeComponent(id)}/finish';
  static String attemptResult(String id) =>
      '$_v1/exam/attempts/${Uri.encodeComponent(id)}/result';
  static String attemptProgress(String id) =>
      '$_v1/exam/attempts/${Uri.encodeComponent(id)}/progress';
  static String attemptAnswer(String id, String questionId) =>
      '$_v1/exam/attempts/${Uri.encodeComponent(id)}/questions/${Uri.encodeComponent(questionId)}/answer';
  static String attemptFlag(String id, String questionId) =>
      '$_v1/exam/attempts/${Uri.encodeComponent(id)}/questions/${Uri.encodeComponent(questionId)}/flag';
  static const examMistakes = '$_v1/exam/mistakes';
  static const examMistakesSummary = '$_v1/exam/mistakes/summary';
  static const examMistakesReplay = '$_v1/exam/mistakes/replay';
  static String examMistake(String questionId) =>
      '$_v1/exam/mistakes/${Uri.encodeComponent(questionId)}';
  static const weakTopicsReview = '$_v1/exam/weak-topics/review';

  // Content
  static String questionReport(String questionId) =>
      '$_v1/content/questions/${Uri.encodeComponent(questionId)}/report';
  static const contentSaved = '$_v1/content/saved';
  static const contentSavedIds = '$_v1/content/saved/ids';
  static String contentSavedItem(String type, String targetId) =>
      '$_v1/content/saved/${Uri.encodeComponent(type)}/${Uri.encodeComponent(targetId)}';
  static String topicNote(String topicId) =>
      '$_v1/content/topics/${Uri.encodeComponent(topicId)}/note';

  // Energy
  static const energy = '$_v1/energy';
  static const energyClaimDailyFree = '$_v1/energy/claim-daily-free';
  static const energyWidget = '$_v1/energy/widget';
  static const energyConsume = '$_v1/energy/consume';
  static const energyRefill = '$_v1/energy/refill';
  static const energyClaimAdReward = '$_v1/energy/claim-ad-reward';

  // Wallet
  static const wallet = '$_v1/wallet';
  static const walletTransactions = '$_v1/wallet/transactions';

  // Rewards
  static const rewardsState = '$_v1/rewards/state';
  static const rewardsAdsClaim = '$_v1/rewards/ads/claim';
  static const rewardsChestDailyClaim = '$_v1/rewards/chests/daily/claim';
  static const rewardsChestGoalClaim = '$_v1/rewards/chests/goal/claim';
  static const rewardsChestTopicClaim = '$_v1/rewards/chests/topic/claim';
  static const rewardsStreakRepair = '$_v1/rewards/streak/repair';

  // Shop
  static const shopItems = '$_v1/shop/items';
  static const shopPurchase = '$_v1/shop/purchase';
  static const shopHintsConsume = '$_v1/shop/hints/consume';

  // Progress
  static const progressOverview = '$_v1/progress/overview';
  static const progressStatistics = '$_v1/progress/statistics';
  static const progressRecords = '$_v1/progress/records';
  static const progressGoal = '$_v1/progress/goal';
  static const progressAnalytics = '$_v1/progress/analytics';
  static const progressDailyPlan = '$_v1/progress/daily-plan';
  static const progressExamPrep = '$_v1/progress/exam-prep';
  static const progressPrediction = '$_v1/progress/prediction';
  static String progressSubjectTopics(String subjectId) =>
      '$_v1/progress/subjects/${Uri.encodeComponent(subjectId)}/topics';

  // Gamification
  static const gamificationProfile = '$_v1/gamification/profile';
  static const gamificationAchievements = '$_v1/gamification/achievements';
  static const gamificationMedals = '$_v1/gamification/medals';
  static const gamificationXpHistory = '$_v1/gamification/xp-history';
  static const checkIn = '$_v1/gamification/check-in';
  static const pairAttempts = '$_v1/gamification/pair-challenge/attempts';
  static String pairComplete(String id, int level) =>
      '$pairAttempts/${Uri.encodeComponent(id)}/levels/$level/complete';

  // Mini-Games (unified multi-game API)
  static const gamesCatalog = '$_v1/games/catalog';
  static const gamesAttemptsInProgress = '$_v1/games/attempts/in-progress';
  static String gameStartAttempt(String gameCode) =>
      '$_v1/games/${Uri.encodeComponent(gameCode)}/attempts';
  static String gameAttempt(String attemptId) =>
      '$_v1/games/attempts/${Uri.encodeComponent(attemptId)}';
  static String gameAttemptBeginTimer(String attemptId) =>
      '$_v1/games/attempts/${Uri.encodeComponent(attemptId)}/begin-timer';
  static String gameAttemptBatch(String attemptId) =>
      '$_v1/games/attempts/${Uri.encodeComponent(attemptId)}/batch';
  static String gameAttemptStepComplete(String attemptId, int stepNo) =>
      '$_v1/games/attempts/${Uri.encodeComponent(attemptId)}/steps/$stepNo/complete';
  static String gameAttemptTimeBoost(String attemptId) =>
      '$_v1/games/attempts/${Uri.encodeComponent(attemptId)}/time-boost';
  static String gameAttemptFinish(String attemptId) =>
      '$_v1/games/attempts/${Uri.encodeComponent(attemptId)}/finish';
  static String gameAttemptAbandon(String attemptId) =>
      '$_v1/games/attempts/${Uri.encodeComponent(attemptId)}/abandon';

  static const leaguesCurrent = '$_v1/gamification/leagues/current';
  static String leagueResultAcknowledge(String resultId) =>
      '$_v1/gamification/leagues/results/${Uri.encodeComponent(resultId)}/acknowledge';
  static const leagueResultsHistory =
      '$_v1/gamification/leagues/results/history';
  static String publicProfile(String userId) =>
      '$_v1/gamification/users/${Uri.encodeComponent(userId)}/public';
  static String publicProfileByUsername(String username) =>
      '$_v1/gamification/users/by-username/${Uri.encodeComponent(username)}/public';

  // My account phone discoverability
  static const userMePhone = '$_v1/users/me/phone';
  static const userMePhoneDiscoverability =
      '$_v1/users/me/phone/discoverability';

  // Entitlements & Billing
  static const entitlementsAccess = '$_v1/entitlements/access';
  static const billingDiamonds = '$_v1/billing/coins';
  static const billingDiamondsTransactions = '$_v1/billing/coins/transactions';
  static const billingStore = '$_v1/billing/store';
  static const billingSubscription = '$_v1/billing/subscription';
  static const billingSubscriptionCancel = '$_v1/billing/subscription/cancel';
  static const billingSubscriptionSubject =
      '$_v1/billing/subscription/subject';
  static const billingPurchases = '$_v1/billing/purchases';
  static const billingPayments = '$_v1/billing/payments';
  static const billingReferral = '$_v1/billing/referral';
  static const billingReferralApply = '$_v1/billing/referral/apply';
  static String billingExamPackTopic(String topicId) =>
      '$_v1/billing/exam-packs/topics/${Uri.encodeComponent(topicId)}';
  static const billingPromoMine = '$_v1/billing/promo-codes/mine';
  static const billingPromoQuote = '$_v1/billing/promo-codes/quote';
  static const billingPromoRedeem = '$_v1/billing/promo-codes/redeem';

  // Social
  static const socialFeed = '$_v1/social/feed';
  static const socialFeedHead = '$_v1/social/feed/head';
  static const socialPostShareQuestion = '$_v1/social/posts/share-question';
  static String socialPost(String postId) =>
      '$_v1/social/posts/${Uri.encodeComponent(postId)}';
  static const socialStories = '$_v1/social/stories';
  static String socialStorySeen(String storyId) =>
      '$_v1/social/stories/${Uri.encodeComponent(storyId)}/seen';
  static const socialActivity = '$_v1/social/activity';
  static const socialActivityRead = '$_v1/social/activity/read';
  static const socialActivityReadBatch = '$_v1/social/activity/read-batch';
  static String socialPostAnswer(String postId) =>
      '$_v1/social/posts/${Uri.encodeComponent(postId)}/answer';
  static String socialPostKudos(String postId) =>
      '$_v1/social/posts/${Uri.encodeComponent(postId)}/kudos';
  static String socialPostComments(String postId) =>
      '$_v1/social/posts/${Uri.encodeComponent(postId)}/comments';
  static String socialPostComment(String postId, String commentId) =>
      '$_v1/social/posts/${Uri.encodeComponent(postId)}/comments/${Uri.encodeComponent(commentId)}';
  static const socialFriendStreaks = '$_v1/social/friend-streaks';
  static String socialFriendStreakInvite(String userId) =>
      '$_v1/social/friend-streaks/${Uri.encodeComponent(userId)}';
  static String socialFriendStreakAccept(String streakId) =>
      '$_v1/social/friend-streaks/${Uri.encodeComponent(streakId)}/accept';
  static String socialFriendStreak(String streakId) =>
      '$_v1/social/friend-streaks/${Uri.encodeComponent(streakId)}';
  static String socialFriendStreakNudge(String streakId) =>
      '$_v1/social/friend-streaks/${Uri.encodeComponent(streakId)}/nudge';
  static const socialSuggestions = '$_v1/social/suggestions';
  static const socialConfig = '$_v1/social/config';
  static const socialContactsMatch = '$_v1/social/contacts/match';
  static const socialSuggestionsHidden = '$_v1/social/suggestions/hidden';
  static String socialSuggestionHidden(String userId) =>
      '$_v1/social/suggestions/hidden/${Uri.encodeComponent(userId)}';
  static const socialUsersSearch = '$_v1/social/users/search';
  static String socialUserFollow(String userId) =>
      '$_v1/social/users/${Uri.encodeComponent(userId)}/follow';
  static String socialUserFollowers(String userId) =>
      '$_v1/social/users/${Uri.encodeComponent(userId)}/followers';
  static String socialUserFollowing(String userId) =>
      '$_v1/social/users/${Uri.encodeComponent(userId)}/following';
  static const socialBlocks = '$_v1/social/blocks';
  static String socialUserBlock(String userId) =>
      '$_v1/social/users/${Uri.encodeComponent(userId)}/block';
  static const socialMutes = '$_v1/social/mutes';
  static String socialUserMute(String userId) =>
      '$_v1/social/users/${Uri.encodeComponent(userId)}/mute';
  static String socialUserReport(String userId) =>
      '$_v1/social/users/${Uri.encodeComponent(userId)}/report';
  static const socialPreferences = '$_v1/social/preferences';

  // Mobile
  static const mobileHome = '$_v1/mobile/home';
  static const mobileBanners = '$_v1/mobile/banners';
  static const mobileSheets = '$_v1/mobile/sheets';
  static const mobileSheetEvents = '$_v1/mobile/sheets/events';
  static const mobileWidgetSnapshot = '$_v1/mobile/widget-snapshot';

  // Notifications
  static const notifications = '$_v1/notifications';
  static const notificationPreferences = '$_v1/notifications/preferences';
  static const pushTokens = '$_v1/notifications/push-tokens';

  // Support / Legal
  static const publicFaqs = '$_v1/public/support/faqs';
  static String legal(String type) =>
      '$_v1/public/support/legal/${Uri.encodeComponent(type)}';
  static const supportMessages = '$_v1/support/messages';
  static const publicContactUs = '$_v1/support/public/contact-us';

  // File storage
  static const fileImageUpload = '$_v1/file-storage/image/upload';
  static String fileDownload(String fileId) =>
      '$_v1/file-storage/${Uri.encodeComponent(fileId)}/download';
  static String fileUrl(String fileId) =>
      '$_v1/file-storage/${Uri.encodeComponent(fileId)}/url';
}
