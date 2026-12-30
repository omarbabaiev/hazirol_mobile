import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/app_logger.dart';
import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/subject_visuals.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_refresh_scroll_view.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_share.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:hazirol_mobile/core/design_system/widgets/network_image_view.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_icon_button.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_progress_repository.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/data/models/daily_records.dart';
import 'package:hazirol_mobile/features/achievements/achievement_store.dart';
import 'package:hazirol_mobile/features/achievements/medals.dart';
import 'package:hazirol_mobile/features/achievements/widgets/achievement_badge_art.dart';
import 'package:hazirol_mobile/features/achievements/widgets/achievement_detail_sheet.dart';
import 'package:hazirol_mobile/features/achievements/widgets/medal_art.dart';
import 'package:hazirol_mobile/features/feed/social_controls.dart';
import 'package:hazirol_mobile/features/leaderboard/league_header.dart';
import 'package:hazirol_mobile/features/profile/avatar/animated_avatar.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_style.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'package:hazirol_mobile/features/profile/collection_screen.dart';
import 'package:hazirol_mobile/features/profile/medal_detail_screen.dart';
import 'package:hazirol_mobile/features/profile/profile_invite.dart';
import 'package:hazirol_mobile/features/profile/profile_typography.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

String _memberSince(int year) {
  final suffix = switch (year % 10) {
    1 || 2 || 5 || 7 || 8 => 'Cİ',
    3 || 4 => 'CÜ',
    9 => 'CU',
    _ => switch (year % 100) {
        0 => 'CÜ',
        10 || 30 => 'CU',
        20 || 50 || 70 || 80 => 'Cİ',
        _ => 'CI',
      },
  };
  return '$year-$suffix İLDƏN HAZIROL-DADIR';
}

String _formatHandle(String raw) {
  final clean = raw.trim().replaceFirst(RegExp('^@'), '');
  if (clean.isEmpty || clean.contains('@')) return '';
  return '@$clean';
}

String _publicShareLink(SocialPerson person, PublicUserProfile? profile) {
  final path = profile?.sharePath?.trim();
  if (path != null && path.isNotEmpty) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    return Uri.https('hazirol.az', path.startsWith('/') ? path : '/$path')
        .toString();
  }
  final handle = _formatHandle(profile?.username ?? person.username)
      .replaceFirst('@', '');
  if (handle.isNotEmpty) {
    return Uri.https('hazirol.az', '/u/$handle').toString();
  }
  return Uri.https('hazirol.az', '/', {'user': person.userId}).toString();
}

/// Duolingo-parity public profile screen built with HazırOl's existing design
/// system and widgets.
class PublicProfileScreen extends StatefulWidget {
  const PublicProfileScreen({
    super.key,
    required this.social,
    required this.initial,
  });

  final ApiSocialRepository social;
  final SocialPerson initial;

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  PublicUserProfile? _profile;
  bool _loading = true;
  bool _following = false;
  bool _busy = false;
  bool _notFound = false;
  int? _followerCount;
  int? _followingCount;

  @override
  void initState() {
    super.initState();
    _following = widget.initial.isFollowing;
    _load();
  }

  Future<void> _load() async {
    try {
      if (_profile == null && mounted) {
        setState(() => _loading = true);
      }
      final profile =
          await widget.social.getPublicProfile(widget.initial.userId);
      if (!mounted) return;
      widget.social.setBlockedFlagLocally(
        SocialPerson(userId: profile.userId, displayName: profile.displayName),
        profile.isBlocked,
      );
      setState(() {
        _profile = profile;
        _following = profile.isFollowing;
        _followerCount = profile.followerCount;
        _followingCount = profile.followingCount;
        _notFound = false;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _notFound = e.status == 404;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleFollow() async {
    final social = widget.social;
    final id = widget.initial.userId;
    final revision = social.socialRevision;
    if (_busy || _profile == null || social.blockedIds.contains(id)) return;
    AppHaptics.light();
    setState(() => _busy = true);
    try {
      final res =
          _following ? await social.unfollow(id) : await social.follow(id);
      if (identical(social.socialRevision, revision)) {
        social.notifySocialChanged(userId: id, following: res.isFollowing);
      }
      if (!mounted) return;
      setState(() {
        _following = res.isFollowing;
        _followerCount = res.followerCount;
      });
    } on ApiException catch (e) {
      if (mounted) showIziNotice(context, e.message);
    } catch (_) {
      if (mounted) showIziNotice(context, 'İzləmə vəziyyəti dəyişmədi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openConnections({required bool followers}) async {
    final profile = _profile;
    if (profile == null) return;
    AppHaptics.light();
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _PublicConnectionsScreen(
        social: widget.social,
        userId: profile.userId,
        title: followers ? 'İzləyicilər' : 'İzlədikləri',
        followers: followers,
      ),
    ));
  }

  Future<void> _showProfileQr(SocialPerson person) {
    final link = _publicShareLink(person, _profile);
    final handle = _formatHandle(person.username);
    return showIziPanel<void>(
      context,
      (panelContext) {
        final palette = panelContext.palette;
        final direction = MediaQuery.textScalerOf(panelContext).scale(15) > 24
            ? Axis.vertical
            : Axis.horizontal;
        return Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IziCloseHeader(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      person.displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: Theme.of(panelContext)
                          .textTheme
                          .titleLarge
                          ?.copyWith(height: 1.15, fontWeight: FontWeight.w700),
                    ),
                    if (handle.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        handle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.muted,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: inviteShareCode(link),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'HazırOl',
                style: Theme.of(panelContext).textTheme.displayLarge?.copyWith(
                      color: AppColors.iziOrange,
                      fontSize: 22,
                      height: 1.1,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 16),
              Flex(
                direction: direction,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    fit: FlexFit.loose,
                    child: Builder(
                      builder: (buttonContext) => _QrAction(
                        icon: PhosphorIconsBold.export,
                        label: 'Paylaş',
                        onTap: () => showIziShare(
                          buttonContext,
                          heading: 'Profili paylaş',
                          title: '${person.displayName} · HazırOl',
                          detail: handle.isEmpty ? null : handle,
                          art: inviteShareCode(link),
                          message:
                              '${person.displayName} HazırOl profili: $link',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12, height: 10),
                  Flexible(
                    fit: FlexFit.loose,
                    child: _QrAction(
                      icon: PhosphorIconsBold.link,
                      label: 'Kopyala',
                      onTap: () async {
                        final overlayContext =
                            Navigator.of(panelContext, rootNavigator: true)
                                .overlay
                                ?.context;
                        try {
                          await Clipboard.setData(ClipboardData(text: link));
                        } catch (_) {
                          if (panelContext.mounted) {
                            showIziNotice(
                                panelContext, 'Linki kopyalamaq alınmadı.');
                          }
                          return;
                        }
                        if (!panelContext.mounted) return;
                        Navigator.pop(panelContext);
                        if (overlayContext != null && overlayContext.mounted) {
                          showIziNotice(
                            overlayContext,
                            'Profil linki kopyalandı',
                            success: true,
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmToggleBlock(SocialPerson person, bool isBlocked) async {
    if (isBlocked) {
      final ok = await toggleSocialVisibility(
        context,
        widget.social,
        person,
        block: true,
        enabled: false,
      );
      if (ok && mounted) {
        setState(() {});
        showIziNotice(context, 'Blok açıldı.', success: true);
      }
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('${person.displayName} bloklansın?'),
        content: const Text(
          'Bloklama serverdə saxlanılır: hər iki tərəfdə izləmə silinir, bir-birinizin profili, paylaşımları və axtarış nəticələri gizlədilir. İstədiyin vaxt bloku aça bilərsən.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Ləğv et'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Blokla'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await toggleSocialVisibility(
      context,
      widget.social,
      person,
      block: true,
      enabled: true,
      popOnBlock: true,
    );
  }

  Color _heroBackground(SocialPerson person) {
    if (person.avatar != null) {
      return person.avatar!.color(Feature.backdrop);
    }
    const palette = [
      AppColors.info,
      AppColors.iziOrange,
      AppColors.secondary,
      AppColors.premium,
    ];
    return palette[person.userId.hashCode.abs() % palette.length];
  }

  int? _viewerQuestionsThisWeek(AppDependencies? deps) {
    final progress = deps?.progressRepository;
    if (progress == null) return null;
    final now = BakuClock.now();
    final day = now.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
    final records = progress is ApiProgressRepository
        ? progress.historyWeek
        : progress is DailyRecordSource
            ? (progress as DailyRecordSource).dailyRecords.weekly
            : null;
    return records?.current(WeeklyMetric.correct, day);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final deps = AppScope.maybeOf(context);
    final viewer = deps?.authRepository.currentUser;
    final own = viewer?.id == widget.initial.userId;
    final profile = _profile;

    final name = profile?.displayName ?? widget.initial.displayName;
    final username = (profile?.username.isNotEmpty ?? false)
        ? profile!.username
        : widget.initial.username;
    final xp = profile?.totalXp ?? widget.initial.totalXp;
    final avatar = profile?.avatar ?? widget.initial.avatar;
    final photoFileId = profile?.photoFileId ?? widget.initial.photoFileId;
    final rankTier = profile?.rankTier ?? widget.initial.rankTier;
    final rankLabel = profile?.rankLabel ?? widget.initial.rankLabel;
    final followsMe = profile?.followsMe ?? widget.initial.followsMe;
    final isBlocked = (profile?.isBlocked ?? false) ||
        widget.social.blockedIds.contains(widget.initial.userId);
    final isPrivate = !own && (profile?.isPrivate ?? false);
    final canShowQr =
        own || profile == null || (!isPrivate && profile.sharePath != null);

    final person = SocialPerson(
      userId: profile?.userId ?? widget.initial.userId,
      displayName: name,
      username: username,
      photoFileId: photoFileId,
      avatar: avatar,
      isFollowing: _following,
      followsMe: followsMe,
      totalXp: xp,
      rankTier: rankTier,
      rankLabel: rankLabel,
    );

    final background = _heroBackground(person);
    final ink =
        ThemeData.estimateBrightnessForColor(background) == Brightness.dark
            ? Colors.white
            : AppColors.lightText;

    final handle = _formatHandle(username);
    final year = profile?.registeredAt?.toLocal().year;
    final identity = [
      if (handle.isNotEmpty) handle.replaceAll('i', 'İ').toUpperCase(),
      if (year != null) _memberSince(year),
    ].join(' · ');

    final primaryTrack = profile?.primaryTrack;
    final fallbackTrack = viewer != null
        ? deps?.catalogRepository.trackById(viewer.activeTrackId)
        : null;
    final trackIcon = subjectSvgFor(
        primaryTrack?.iconKey ?? fallbackTrack?.iconKey ?? 'graduation');
    final trackLabel = primaryTrack?.name ?? fallbackTrack?.name ?? 'İstiqamət';

    final league = League.fromTier(rankTier) ?? League.bronze;
    final leagueText = (rankLabel != null && rankLabel.trim().isNotEmpty)
        ? rankLabel.trim()
        : '${league.name} liqası';

    final report = AchievementEvaluator.evaluate(
      completedTopicsCount: profile?.completedTopics ?? 0,
      fallbackTests: profile?.testsCompleted ?? 0,
      fallbackXp: xp,
      fallbackStreak: math.max(
        profile?.currentStreak ?? 0,
        profile?.longestStreak ?? 0,
      ),
    );
    final earnedMedals = Medal.earned(
      report,
      profile?.medals.toSet() ?? const <String>{},
    );

    final photoUri = (avatar == null &&
            photoFileId != null &&
            photoFileId.isNotEmpty)
        ? NetworkImageView.resolveUri(ApiConstants.fileDownload(photoFileId))
        : null;

    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: ink,
        iconTheme: IconThemeData(color: ink),
        actionsIconTheme: IconThemeData(color: ink),
        scrolledUnderElevation: 0,
        leading: const IziCloseButton(tooltip: 'Profili bağla'),
        centerTitle: true,
        title: Text(
          name,
          style: TextStyle(color: ink),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (!own && viewer != null)
            IconButton(
              tooltip: 'Profil seçimləri',
              icon: const Icon(Icons.more_horiz_rounded),
              onPressed: () =>
                  showSocialControls(context, widget.social, person: person),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: IziRefreshScrollView.single(
          onRefresh: _load,
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              // Duolingo-style full-width colored avatar hero banner
              Container(
                width: double.infinity,
                color: background,
                alignment: Alignment.center,
                padding: const EdgeInsets.only(top: 6, bottom: 8),
                child: SizedBox(
                  height: 192,
                  width: 214,
                  child: avatar != null
                      ? AnimatedAvatar(avatar, gaze: Offset.zero)
                      : photoUri != null
                          ? Center(
                              child: ClipOval(
                                child: SizedBox.square(
                                  dimension: 168,
                                  child: Image.network(
                                    photoUri.toString(),
                                    headers: NetworkImageView.headersFor(
                                      context,
                                      photoUri,
                                    ),
                                    fit: BoxFit.cover,
                                    frameBuilder: IziImageSkeleton.avatarFrame,
                                    errorBuilder: (_, __, ___) => Center(
                                      child: MemberAvatar(
                                        userId: person.userId,
                                        initials: person.initials,
                                        fallbackColor: Color.alphaBlend(
                                          Colors.white.withValues(alpha: .22),
                                          background,
                                        ),
                                        fallbackTextColor: ink,
                                        size: 132,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            )
                          : Center(
                              child: MemberAvatar(
                                userId: person.userId,
                                initials: person.initials,
                                fallbackColor: Color.alphaBlend(
                                  Colors.white.withValues(alpha: .22),
                                  background,
                                ),
                                fallbackTextColor: ink,
                                size: 132,
                              ),
                            ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (identity.isNotEmpty) ...[
                      Text(identity, style: profileHeading(context)),
                      const SizedBox(height: 16),
                    ],

                    // 3-column summary row: Track | Following | Followers
                    IziSkeleton(
                      enabled: _loading && profile == null,
                      child: Row(
                        children: [
                          _SummaryColumn(
                            value: AppSvgIcon(trackIcon),
                            label: trackLabel,
                          ),
                          _SummaryColumn(
                            value: Text(
                              _followingCount?.toString() ??
                                  profile?.followingCount.toString() ??
                                  '—',
                            ),
                            label: 'İzlədikləri',
                            onTap: (_followingCount ??
                                        profile?.followingCount ??
                                        0) >
                                    0
                                ? () => _openConnections(followers: false)
                                : null,
                          ),
                          _SummaryColumn(
                            value: Text(
                              _followerCount?.toString() ??
                                  profile?.followerCount.toString() ??
                                  '—',
                            ),
                            label: 'İzləyicilər',
                            onTap: (_followerCount ??
                                        profile?.followerCount ??
                                        0) >
                                    0
                                ? () => _openConnections(followers: true)
                                : null,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (!_loading && profile == null) ...[
                      Center(
                        child: Column(
                          children: [
                            Text(
                              _notFound
                                  ? 'Bu profil mövcud deyil.'
                                  : 'Profil yüklənmədi.',
                              style: TextStyle(color: palette.muted),
                            ),
                            if (!_notFound)
                              TextButton.icon(
                                onPressed: _load,
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Yenidən cəhd et'),
                              ),
                          ],
                        ),
                      ),
                    ] else if (!own) ...[
                      // Primary Follow CTA + QR code button
                      Row(
                        children: [
                          Expanded(
                            child: isBlocked
                                ? TactileButton(
                                    label: 'Bloku aç',
                                    icon: Icons.lock_open_rounded,
                                    variant: TactileButtonVariant.neutral,
                                    onPressed: () =>
                                        _confirmToggleBlock(person, true),
                                  )
                                : TactileButton(
                                    label: _following
                                        ? 'İzlənir'
                                        : followsMe
                                            ? 'Qarşılıqlı izlə'
                                            : 'İzlə',
                                    icon: _following
                                        ? Icons.check_rounded
                                        : Icons.person_add_alt_1_rounded,
                                    variant: _following
                                        ? TactileButtonVariant.neutral
                                        : TactileButtonVariant.primary,
                                    onPressed:
                                        _loading || _busy ? null : _toggleFollow,
                                  ),
                          ),
                          if (!isBlocked && _following && followsMe) ...[
                            const SizedBox(width: 12),
                            IconButton(
                              tooltip: 'Ortaq seriya başlat',
                              onPressed: _busy
                                  ? null
                                  : () async {
                                      setState(() => _busy = true);
                                      try {
                                        final res = await widget.social
                                            .inviteFriendStreak(person.userId);
                                        if (!context.mounted) return;
                                        showIziNotice(
                                          context,
                                          res.isActive
                                              ? 'Ortaq seriyanız artıq aktivdir! 🔥'
                                              : 'Ortaq seriya dəvəti göndərildi! 🔥',
                                          success: true,
                                        );
                                      } on ApiException catch (e) {
                                        if (context.mounted) {
                                          showIziNotice(context, e.message);
                                        }
                                      } catch (_) {
                                        if (context.mounted) {
                                          showIziNotice(context,
                                              'Dəvət göndərilmədi. Yenidən cəhd et.');
                                        }
                                      } finally {
                                        if (mounted) {
                                          setState(() => _busy = false);
                                        }
                                      }
                                    },
                              icon: const Icon(
                                Icons.local_fire_department_rounded,
                                size: 28,
                                color: AppColors.iziOrange,
                              ),
                              style: IconButton.styleFrom(
                                minimumSize: const Size.square(54),
                                backgroundColor: palette.surface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: BorderSide(
                                    color: AppColors.iziOrange
                                        .withValues(alpha: 0.6),
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          if (canShowQr) ...[
                            const SizedBox(width: 12),
                            IconButton(
                              tooltip: 'Profil QR kodu',
                              onPressed: () => _showProfileQr(person),
                              icon: const Icon(Icons.qr_code_rounded, size: 28),
                              style: IconButton.styleFrom(
                                minimumSize: const Size.square(54),
                                foregroundColor: palette.ink,
                                backgroundColor: palette.surface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: BorderSide(
                                    color: palette.border,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],

                    if (isPrivate) ...[
                      const SizedBox(height: 30),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: palette.border, width: 2),
                        ),
                        child: Column(
                          children: [
                            Icon(Icons.lock_outline_rounded,
                                size: 32, color: palette.muted),
                            const SizedBox(height: 8),
                            Text(
                              'Bu profil gizlidir',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Statistika, nailiyyətlər və həftəlik qrafik bu istifadəçi tərəfindən gizlədilib.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: palette.muted),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                    // Weekly Progress section (full 7-day dual-line chart when
                    // backend supplies weeklyProgress; honest weekly comparison
                    // fallback using real questionsThisWeek today)
                    if (!own &&
                        (profile?.weeklyProgress?.isValid == true ||
                            (profile != null &&
                                profile.questionsThisWeek > 0))) ...[
                      const SizedBox(height: 30),
                      Text('HƏFTƏLİK İRƏLİLƏYİŞ',
                          style: profileHeading(context)),
                      const SizedBox(height: 12),
                      if (profile!.weeklyProgress?.isValid == true)
                        _WeeklyComparisonChart(
                          data: profile.weeklyProgress!,
                          targetName: name,
                        )
                      else
                        _WeeklyFallbackComparison(
                          targetName: name,
                          targetQuestions: profile.questionsThisWeek,
                          viewerQuestions: _viewerQuestionsThisWeek(deps),
                        ),
                    ],

                    // Overview 2x2 grid (same icons & layout as ProfileScreen)
                    const SizedBox(height: 30),
                    Text('ÜMUMİ BAXIŞ', style: profileHeading(context)),
                    const SizedBox(height: 14),
                    IziSkeleton(
                      enabled: _loading && profile == null,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              _OverviewStat(
                                icon: const AppSvgIcon(
                                    AppIconAssets.streakFlame),
                                value: '${profile?.currentStreak ?? 0} gün',
                                label: 'Seriya',
                              ),
                              _OverviewStat(
                                icon: primaryTrack?.readinessScore != null
                                    ? AppSvgIcon(trackIcon)
                                    : const AppSvgIcon(AppIconAssets.nodeBook),
                                value: primaryTrack?.readinessScore != null
                                    ? '${primaryTrack!.readinessScore}'
                                    : '${profile?.testsCompleted ?? 0} test',
                                label: primaryTrack?.readinessScore != null
                                    ? primaryTrack!.name
                                    : 'Test',
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              _OverviewStat(
                                icon: LeagueCup(league),
                                value: leagueText,
                                label: 'Liqa',
                              ),
                              _OverviewStat(
                                icon: const AppSvgIcon(AppIconAssets.xpBolt),
                                value: '$xp XP',
                                label: 'Ümumi XP',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Achievements / Medals strip (4 badges + '>' chevron)
                    const SizedBox(height: 30),
                    _PublicAchievementsStrip(
                      report: report,
                      earnedMedals: earnedMedals,
                      unlockedOverride: profile?.achievementsUnlocked,
                      totalOverride: profile?.achievementsTotal,
                    ),
                    ],

                    // Open Report & Block actions at bottom (like Duolingo)
                    if (!own && viewer != null) ...[
                      const SizedBox(height: 32),
                      Center(
                        child: Column(
                          children: [
                            TextButton.icon(
                              onPressed: () =>
                                  reportSocialUser(context, widget.social, person),
                                icon: const Icon(Icons.flag_outlined, size: 20),
                                label: const Text('ŞİKAYƏT ET'),
                                style: TextButton.styleFrom(
                                  foregroundColor: palette.muted,
                                  textStyle: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: .6,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 4),
                            TextButton.icon(
                              onPressed: () =>
                                  _confirmToggleBlock(person, isBlocked),
                              icon: Icon(
                                isBlocked
                                    ? Icons.lock_open_rounded
                                    : Icons.block_rounded,
                                size: 20,
                              ),
                              label: Text(isBlocked ? 'BLOKU AÇ' : 'BLOKLA'),
                              style: TextButton.styleFrom(
                                foregroundColor: isBlocked
                                    ? palette.primary
                                    : palette.muted,
                                textStyle: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: .6,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryColumn extends StatelessWidget {
  const _SummaryColumn({
    required this.value,
    required this.label,
    this.onTap,
  });

  final Widget value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 26,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: DefaultTextStyle.merge(
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                      color: p.ink,
                    ),
                    child: value,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: p.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OverviewStat extends StatelessWidget {
  const _OverviewStat({
    required this.icon,
    required this.value,
    required this.label,
  });

  final Widget icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Expanded(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            SizedBox.square(dimension: 26, child: icon),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: palette.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PublicAchievementsStrip extends StatelessWidget {
  const _PublicAchievementsStrip({
    required this.report,
    required this.earnedMedals,
    this.unlockedOverride,
    this.totalOverride,
  });

  final AchievementReport report;
  final Set<Medal> earnedMedals;
  final int? unlockedOverride;
  final int? totalOverride;

  void _openCollection(BuildContext context) {
    AppHaptics.light();
    if (earnedMedals.isNotEmpty) {
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => CollectionScreen(
          title: 'Medallar',
          earned: earnedMedals.length,
          total: Medal.values.length,
          itemCount: Medal.values.length,
          itemBuilder: (context, index, size) {
            final medal = Medal.values[index];
            final won = earnedMedals.contains(medal);
            return CollectionTile(
              title: medal.title,
              status: won ? 'Qazanılıb' : 'Kilidlidir',
              earned: won,
              art: MedalArt(medal, size: size, locked: !won),
              onTap: () {
                AppHaptics.light();
                Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => MedalDetailScreen(
                    medal: medal,
                    earned: won,
                    report: report,
                  ),
                ));
              },
            );
          },
        ),
      ));
      return;
    }
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => CollectionScreen(
        title: 'Nailiyyətlər',
        earned: report.unlockedCount,
        total: report.items.length,
        itemCount: report.items.length,
        itemBuilder: (context, index, size) {
          final item = report.items[index];
          return CollectionTile(
            title: item.displayTitle,
            status:
                '${item.tierLabel}, ${item.isMaxed ? "Tamamlandı" : item.progressText}',
            earned: item.isUnlocked,
            art: AchievementBadgeArt.collection(progress: item, size: size),
            onTap: () => showAchievementDetail(context, item),
          );
        },
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final showMedals = earnedMedals.isNotEmpty;
    final medalPreview = [
      ...earnedMedals.toList().reversed,
      ...Medal.values.where((m) => !earnedMedals.contains(m)),
    ].take(4).toList();
    final achPreview = report.previewSelection(4);
    final countText = showMedals
        ? '${earnedMedals.length} / ${Medal.values.length}'
        : unlockedOverride != null && totalOverride != null
            ? '$unlockedOverride / $totalOverride'
            : '${report.unlockedCount} / ${report.items.length}';

    return InkWell(
      onTap: () => _openCollection(context),
      borderRadius: BorderRadius.circular(12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  showMedals ? 'MEDALLAR' : 'NAİLİYYƏTLƏR',
                  style: profileHeading(context),
                ),
              ),
              Text(countText, style: profileHeading(context)),
              Icon(Icons.chevron_right_rounded, color: palette.muted),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (showMedals)
                for (final m in medalPreview)
                  Expanded(
                    child: Semantics(
                      label:
                          '${m.title}, ${earnedMedals.contains(m) ? "qazanılıb" : "kilidlidir"}',
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: MedalArt(
                            m,
                            size: 84,
                            locked: !earnedMedals.contains(m),
                          ),
                        ),
                      ),
                    ),
                  )
              else
                for (final item in achPreview)
                  Expanded(
                    child: Semantics(
                      label: '${item.displayTitle}, ${item.tierLabel}',
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: AchievementBadgeArt.collection(
                            progress: item,
                            size: 84,
                          ),
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeeklyComparisonChart extends StatelessWidget {
  const _WeeklyComparisonChart({
    required this.data,
    required this.targetName,
  });

  final PublicWeeklyProgress data;
  final String targetName;

  static const _weekdays = ['B.e', 'Ç.a', 'Ç', 'C.a', 'C', 'Ş', 'B'];

  String _dayLabel(String isoDate) {
    final dt = DateTime.tryParse(isoDate);
    if (dt == null) return '';
    return _weekdays[(dt.weekday - 1).clamp(0, 6)];
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final maxVal = [
      ...data.targetDailyXp,
      ...data.viewerDailyXp,
      10,
    ].reduce(math.max);
    final ceilStep = maxVal <= 60 ? 20 : ((maxVal / 3) / 10).ceil() * 10;
    final topY = ceilStep * 3;
    final labels = [for (final d in data.days) _dayLabel(d)];

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border, width: 1.5),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 154,
            child: CustomPaint(
              size: const Size(double.infinity, 154),
              painter: _DualLineChartPainter(
                targetValues: data.targetDailyXp,
                viewerValues: data.viewerDailyXp,
                topY: topY,
                dayLabels: labels,
                targetColor: AppColors.info,
                viewerColor: palette.muted,
                gridColor: palette.border,
                labelColor: palette.muted,
              ),
            ),
          ),
          const SizedBox(height: 14),
          _LegendRow(
            color: AppColors.info,
            name: targetName,
            value: '${data.targetTotalXp} XP',
          ),
          const SizedBox(height: 8),
          _LegendRow(
            color: palette.muted,
            name: 'Sən',
            value: '${data.viewerTotalXp} XP',
          ),
        ],
      ),
    );
  }
}

class _DualLineChartPainter extends CustomPainter {
  const _DualLineChartPainter({
    required this.targetValues,
    required this.viewerValues,
    required this.topY,
    required this.dayLabels,
    required this.targetColor,
    required this.viewerColor,
    required this.gridColor,
    required this.labelColor,
  });

  final List<int> targetValues;
  final List<int> viewerValues;
  final int topY;
  final List<String> dayLabels;
  final Color targetColor;
  final Color viewerColor;
  final Color gridColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 34.0;
    const rightPad = 10.0;
    const topPad = 8.0;
    const bottomPad = 24.0;

    final chartWidth = size.width - leftPad - rightPad;
    final chartHeight = size.height - topPad - bottomPad;
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.2;

    // 4 horizontal gridlines (0, 1/3, 2/3, 3/3)
    for (var i = 0; i <= 3; i++) {
      final y = topPad + chartHeight * (1 - i / 3);
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(size.width - rightPad, y),
        gridPaint,
      );
      final labelVal = (topY * i / 3).round();
      final tp = TextPainter(
        text: TextSpan(
          text: '$labelVal',
          style: TextStyle(
            color: labelColor,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(leftPad - tp.width - 8, y - tp.height / 2));
    }

    Offset pointAt(int index, int value) {
      final x = leftPad + (chartWidth * index / 6);
      final ratio = topY <= 0 ? 0.0 : (value / topY).clamp(0.0, 1.0);
      final y = topPad + chartHeight * (1 - ratio);
      return Offset(x, y);
    }

    void drawSeries(List<int> values, Color color, double strokeWidth) {
      final linePaint = Paint()
        ..color = color
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final dotPaint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;

      final path = Path();
      for (var i = 0; i < values.length; i++) {
        final pt = pointAt(i, values[i]);
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      canvas.drawPath(path, linePaint);
      for (var i = 0; i < values.length; i++) {
        canvas.drawCircle(pointAt(i, values[i]), 4.5, dotPaint);
      }
    }

    // Draw viewer first (behind), target second (on top)
    drawSeries(viewerValues, viewerColor.withValues(alpha: .7), 2.2);
    drawSeries(targetValues, targetColor, 2.8);

    // Day labels along bottom
    for (var i = 0; i < dayLabels.length; i++) {
      final x = leftPad + (chartWidth * i / 6);
      final tp = TextPainter(
        text: TextSpan(
          text: dayLabels[i],
          style: TextStyle(
            color: labelColor,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, size.height - bottomPad + 6));
    }
  }

  @override
  bool shouldRepaint(_DualLineChartPainter oldDelegate) =>
      oldDelegate.targetValues != targetValues ||
      oldDelegate.viewerValues != viewerValues ||
      oldDelegate.topY != topY;
}

class _WeeklyFallbackComparison extends StatelessWidget {
  const _WeeklyFallbackComparison({
    required this.targetName,
    required this.targetQuestions,
    required this.viewerQuestions,
  });

  final String targetName;
  final int targetQuestions;
  final int? viewerQuestions;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final maxVal = math.max(1, math.max(targetQuestions, viewerQuestions ?? 0));
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border, width: 1.5),
      ),
      child: Column(
        children: [
          _LegendRow(
            color: AppColors.info,
            name: targetName,
            value: '$targetQuestions sual',
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (targetQuestions / maxVal).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: palette.border,
              valueColor: const AlwaysStoppedAnimation(AppColors.info),
            ),
          ),
          if (viewerQuestions != null) ...[
            const SizedBox(height: 12),
            _LegendRow(
              color: palette.muted,
              name: 'Sən',
              value: '$viewerQuestions sual',
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (viewerQuestions! / maxVal).clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: palette.border,
                valueColor: AlwaysStoppedAnimation(palette.muted),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.color,
    required this.name,
    required this.value,
  });

  final Color color;
  final String name;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            color: palette.muted,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _QrAction extends StatelessWidget {
  const _QrAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TactileIconButton(
              icon: icon,
              tooltip: label,
              onPressed: onTap,
              size: 60,
              iconSize: 28,
              borderRadius: 16,
              backgroundColor: context.palette.surfaceElevated,
            ),
            ExcludeSemantics(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 2),
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: context.palette.muted,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}

class _PublicConnectionsScreen extends StatefulWidget {
  const _PublicConnectionsScreen({
    required this.social,
    required this.userId,
    required this.title,
    required this.followers,
  });

  final ApiSocialRepository social;
  final String userId;
  final String title;
  final bool followers;

  @override
  State<_PublicConnectionsScreen> createState() =>
      _PublicConnectionsScreenState();
}

class _PublicConnectionsScreenState extends State<_PublicConnectionsScreen> {
  static const _pageSize = 20;
  final _items = <String, SocialPerson>{};
  int _page = 0;
  bool _loading = true;
  bool _loadingMore = false;
  bool _failed = false;
  bool _more = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({bool reset = false}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _loadingMore = false;
        _failed = false;
        _more = false;
        _page = 0;
        _errorMessage = null;
        _items.clear();
      });
    } else {
      if (_loading || _loadingMore || !_more) return;
      setState(() {
        _loadingMore = true;
        _failed = false;
        _errorMessage = null;
      });
    }
    try {
      final list = widget.followers
          ? await widget.social.getFollowers(
              widget.userId,
              page: _page,
              size: _pageSize,
            )
          : await widget.social.getFollowing(
              widget.userId,
              page: _page,
              size: _pageSize,
            );
      if (!mounted) return;
      final before = _items.length;
      for (final person in list) {
        if (person.userId.isNotEmpty) {
          _items[person.userId] = person;
        }
      }
      setState(() {
        _more = list.length >= _pageSize && _items.length > before;
        _page++;
        _loading = false;
        _loadingMore = false;
      });
    } on ApiException catch (e) {
      logIgnoredError('public_profile.connections', e);
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
          _failed = true;
          _errorMessage = e.message;
        });
      }
    } catch (e) {
      logIgnoredError('public_profile.connections', e);
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
          _failed = true;
          _errorMessage = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final viewerId = AppScope.maybeOf(context)?.authRepository.currentUser?.id;
    final people = _items.values.toList();
    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: AppBar(
        leading: const IziCloseButton(tooltip: 'Bağla'),
        title: Text(widget.title),
        centerTitle: true,
      ),
      body: _loading
          ? const Padding(
              padding: EdgeInsets.all(20),
              child: IziListSkeleton(rows: 5, compact: true),
            )
          : _failed && people.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton.icon(
                          onPressed: () => _load(reset: true),
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Siyahı yüklənmədi. Yenidən cəhd et'),
                        ),
                        if (_errorMessage case final msg?)
                          Text(
                            msg,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: palette.muted),
                          ),
                      ],
                    ),
                  ),
                )
              : people.isEmpty
                  ? Center(
                      child: Text(
                        widget.followers
                            ? 'Hələ izləyici yoxdur.'
                            : 'Hələ heç kimi izləmir.',
                        style: TextStyle(color: palette.muted),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      itemCount: people.length + (_more || _loadingMore || _failed ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index >= people.length) {
                          if (_loadingMore) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Center(
                                child: SizedBox.square(
                                  dimension: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                            );
                          }
                          if (_failed) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Column(
                                children: [
                                  if (_errorMessage case final msg?)
                                    Text(
                                      msg,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: palette.muted),
                                    ),
                                  TextButton.icon(
                                    onPressed: _load,
                                    icon: const Icon(Icons.refresh_rounded),
                                    label: const Text('Yenidən cəhd et'),
                                  ),
                                ],
                              ),
                            );
                          }
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Center(
                              child: TextButton(
                                onPressed: _load,
                                child: const Text('Daha çox göstər'),
                              ),
                            ),
                          );
                        }
                        final person = people[index];
                        final handle = _formatHandle(person.username);
                        final isMe = person.userId == viewerId;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          onTap: isMe || person.userId.isEmpty
                              ? null
                              : () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => PublicProfileScreen(
                                        social: widget.social,
                                        initial: person,
                                      ),
                                    ),
                                  ),
                          leading: MemberAvatar(
                            userId: person.userId,
                            initials: person.initials,
                            fallbackColor: palette.surfaceElevated,
                            fallbackTextColor: palette.ink,
                            size: 44,
                            avatar: person.avatar,
                            photoFileId: person.photoFileId,
                            isCurrentUser: isMe,
                          ),
                          title: Text(person.displayName),
                          subtitle: Text([
                            if (handle.isNotEmpty) handle,
                            '${person.totalXp} XP',
                          ].join(' · ')),
                          trailing: isMe
                              ? null
                              : const Icon(Icons.chevron_right_rounded),
                        );
                      },
                    ),
    );
  }
}
