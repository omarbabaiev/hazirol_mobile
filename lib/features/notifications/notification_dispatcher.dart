import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_logger.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/core/network/notification_route.dart';
import 'package:hazirol_mobile/core/network/push_notifications.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/features/energy/energy_screen.dart';
import 'package:hazirol_mobile/features/notifications/notification_inbox_tab.dart';
import 'package:hazirol_mobile/features/profile/more_screens.dart';
import 'package:hazirol_mobile/features/profile/profile_friends.dart';
import 'package:hazirol_mobile/features/profile/profile_invite.dart';
import 'package:hazirol_mobile/features/profile/profile_screen.dart';
import 'package:hazirol_mobile/features/profile/public_profile_screen.dart';
import 'package:hazirol_mobile/features/profile/settings/devices_settings.dart';
import 'package:hazirol_mobile/features/shop/diamond_sheet.dart';
import 'package:hazirol_mobile/features/shop/shop_screen.dart';
import 'package:hazirol_mobile/features/streak/streak_screen.dart';
import 'package:hazirol_mobile/core/design_system/widgets/streak_chest.dart';

/// Executes deep-link navigation for any [NotificationRoute] triggered by FCM,
/// local notifications, the Inbox tab, or Activity rows.
class NotificationDispatcher {
  const NotificationDispatcher._();

  static void dispatch(
    NotificationRoute route, {
    required NavigatorState navigator,
    required AppDependencies dependencies,
  }) {
    final context = navigator.context;
    switch (route.target) {
      case NotificationTarget.home:
        navigator.popUntil((r) => r.isFirst);
        AppShell.tabRequest.value = 'subjects';
      case NotificationTarget.dailyStudy:
        navigator.popUntil((r) => r.isFirst);
        AppShell.tabRequest.value = 'subjects';
        PushNotificationCoordinator.studyRequested.value = true;
      case NotificationTarget.weeklyReport:
        PushNotificationCoordinator.weeklyRequested.value = true;
      case NotificationTarget.streak:
        navigator.popUntil((r) => r.isFirst);
        showStreakScreen(context, initialTab: 0);
      case NotificationTarget.streakFriends:
      case NotificationTarget.friendStreakInvite:
        navigator.popUntil((r) => r.isFirst);
        showStreakScreen(context, initialTab: 1);
      case NotificationTarget.streakRepair:
        navigator.popUntil((r) => r.isFirst);
        showStreakChest(context, repair: true);
      case NotificationTarget.feed:
        navigator.popUntil((r) => r.isFirst);
        AppShell.tabRequest.value = 'feed';
      case NotificationTarget.post:
        navigator.popUntil((r) => r.isFirst);
        if (route.postId != null && route.postId!.isNotEmpty) {
          PushNotificationCoordinator.pendingPost.value = (
            postId: route.postId!,
            openComments: route.openComments,
          );
        }
        AppShell.tabRequest.value = 'feed';
      case NotificationTarget.profile:
        final userId = route.userId;
        final social = dependencies.socialRepository;
        if (userId != null && userId.isNotEmpty && social != null) {
          unawaited(_openPublicProfile(navigator, social, userId));
        } else {
          navigator.push(MaterialPageRoute<void>(
            settings: const RouteSettings(name: '/profile'),
            builder: (_) => const ProfileScreen(),
          ));
        }
      case NotificationTarget.findFriends:
        navigator.popUntil((r) => r.isFirst);
        showFriendSearch(context, openFollowing: true);
      case NotificationTarget.leaderboard:
      case NotificationTarget.leagueResult:
        navigator.popUntil((r) => r.isFirst);
        AppShell.tabRequest.value = 'leaderboard';
      case NotificationTarget.exams:
      case NotificationTarget.essayResult:
      case NotificationTarget.resumeAttempt:
      case NotificationTarget.weakTopics:
      case NotificationTarget.mistakes:
        navigator.popUntil((r) => r.isFirst);
        AppShell.tabRequest.value = 'subjects';
      case NotificationTarget.energy:
        showEnergyScreen(context);
      case NotificationTarget.rewards:
        navigator.popUntil((r) => r.isFirst);
        AppShell.tabRequest.value = 'rewards';
      case NotificationTarget.store:
        navigator.push(MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/shop'),
          builder: (_) => const ShopScreen(),
        ));
      case NotificationTarget.promo:
        showDiamondSheet(context, startFree: true);
      case NotificationTarget.referral:
        final user = dependencies.authRepository.currentUser;
        if (user != null) {
          showInvite(context, user);
        }
      case NotificationTarget.subscription:
        navigator.push(MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/subscription'),
          builder: (_) => const SubscriptionScreen(),
        ));
      case NotificationTarget.achievements:
        navigator.push(MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/profile'),
          builder: (_) => const ProfileScreen(),
        ));
      case NotificationTarget.support:
        navigator.push(MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/support'),
          builder: (_) => const SupportScreen(),
        ));
      case NotificationTarget.devices:
        navigator.push(MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/devices'),
          builder: (_) => const ActiveDevicesScreen(),
        ));
      case NotificationTarget.notificationsInbox:
        navigator.push(MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/notifications'),
          builder: (_) => const NotificationInboxScreen(),
        ));
    }
  }

  static Future<void> _openPublicProfile(
    NavigatorState navigator,
    ApiSocialRepository social,
    String userId,
  ) async {
    try {
      final profile = await social.getPublicProfile(userId);
      if (!navigator.mounted) return;
      final person = SocialPerson(
        userId: profile.userId,
        displayName: profile.displayName,
        username: profile.username,
        photoFileId: profile.photoFileId,
        avatar: profile.avatar,
        totalXp: profile.totalXp,
        isFollowing: profile.isFollowing,
        followsMe: profile.followsMe ?? false,
      );
      await navigator.push(MaterialPageRoute<void>(
        builder: (_) => PublicProfileScreen(social: social, initial: person),
      ));
    } catch (e) {
      logIgnoredError('notif.open_profile', e);
    }
  }
}
