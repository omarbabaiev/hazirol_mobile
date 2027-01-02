import '../../data/api/api_auth_repository.dart';
import '../../data/api/api_reward_repository.dart';
import '../streak/streak_screen.dart';
import 'package:hazirol_mobile/features/shop/diamond_sheet.dart';
import 'package:hazirol_mobile/core/design_system/widgets/diamond_count.dart';
import 'package:hazirol_mobile/features/auth/register_screen.dart';
import 'package:hazirol_mobile/data/api/api_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_refresh_scroll_view.dart';
import 'package:hazirol_mobile/core/design_system/subject_visuals.dart';
import 'package:hazirol_mobile/core/design_system/widgets/network_image_view.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/data/models/exam_track.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';

import '../leaderboard/league_header.dart';
import 'profile_typography.dart';
import 'avatar/avatar_editor.dart';
import 'avatar/avatar_style.dart';
import 'avatar/animated_avatar.dart';
import 'more_screens.dart';
import 'profile_achievements.dart';
import 'profile_friends.dart';
import 'profile_invite.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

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

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _revision = 0;

  Future<void> _refresh() async {
    final deps = AppScope.of(context);
    final auth = deps.authRepository;
    final account = auth.currentUser?.accountKey;
    final progress = deps.progressRepository;
    var failed = false;
    try {
      await Future.wait([
        if (auth is ApiAuthRepository) auth.refreshProfile(),
        if (progress is ApiProgressRepository) progress.syncRemote(force: true),
        if (deps.rewards case ApiRewardRepository rewards)
          rewards.refreshProfileRewards()
        else
          deps.rewards.refreshDiamonds(),
      ]);
    } catch (_) {
      failed = true;
    }
    if (!mounted || auth.currentUser?.accountKey != account) return;
    setState(() => _revision++);
    if (failed ||
        (progress is ApiProgressRepository && progress.lastSyncFailed)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Profil tam yenilənmədi.'),
          action: SnackBarAction(label: 'Yenilə', onPressed: _refresh)));
    }
  }

  void _details(BuildContext context, String title, List<String> lines) {
    final shell = AppShellScope.maybeOf(context);
    showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (sheet) => SafeArea(
            child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(title, style: Theme.of(sheet).textTheme.titleLarge),
                      for (final line in lines)
                        Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(line)),
                      const SizedBox(height: 16),
                      FilledButton(
                          onPressed: () {
                            Navigator.pop(sheet);
                            returnToSubjects(context);
                          },
                          child: const Text('Məşqə başla')),
                      if (shell != null)
                        TextButton(
                            onPressed: () {
                              Navigator.of(sheet).popUntil((r) => r.isFirst);
                              shell.selectTab(2);
                            },
                            child: const Text('Liderlərə bax')),
                    ]))));
  }

  Future<void> _chooseAvatar(
      BuildContext context, UserProfile user, AvatarStyle current) async {
    final store = AppScope.of(context).avatars;
    await Navigator.push<bool>(
        context,
        MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => AvatarEditor(
                initial: current,
                xp: user.xpPoints,
                save: (style) => store.save(user.id, style))));
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final palette = context.palette;

    return ListenableBuilder(
        listenable: Listenable.merge([
          deps.authRepository.changes,
          deps.progressRepository.changes,
          deps.rewards,
          deps.avatars,
          deps.achievements,
        ]),
        builder: (context, _) {
          final user = deps.authRepository.currentUser;
          if (user == null) return const SizedBox.shrink();

          final track = deps.catalogRepository.trackById(user.activeTrackId) ??
              const ExamTrack(
                id: '',
                code: '',
                name: 'İmtahan istiqaməti',
                subtitle: '',
                accentKey: 'general',
                iconKey: 'graduation',
                ordinal: 0,
              );
          final wallet = deps.rewards.state;

          final selected = deps.avatars.read(user.id);
          final photoId = user.profilePhotoFileId;
          final fallbackPhotoUri = (!deps.avatars.hasSaved(user.id) &&
                  photoId != null &&
                  photoId.isNotEmpty)
              ? NetworkImageView.resolveUri(ApiConstants.fileDownload(photoId))
              : null;
          final background = selected.color(Feature.backdrop);
          final ink = ThemeData.estimateBrightnessForColor(background) ==
                  Brightness.dark
              ? Colors.white
              : AppColors.lightText;
          final tests = deps.progressRepository.getCompletedQuizzesCount();
          final progress = deps.progressRepository;
          final attempts = progress is LocalProgressRepository
              ? progress.attemptCount
              : progress is ApiProgressRepository
                  ? progress.attemptCount
                  : tests;
          final auth = deps.authRepository;
          final rank = auth is ApiAuthRepository ? auth.currentRank : null;
          final league = League.fromTier(
                auth is ApiAuthRepository ? auth.currentLeagueTier : null,
              ) ??
              League.bronze;
          final repeats = (attempts - tests).clamp(0, attempts);
          void testsDetail() {
            final records = progress.allQuizProgress.toList();
            _details(context, 'Test nəticələri', [
              '$attempts cəhd · $tests fərqli test · $repeats təkrar',
              '${records.where((r) => r.bestScorePercent == 100).length} testdə bütün cavablar düzgündür.',
              '${records.where((r) => r.attemptsCount > 1).length} fərqli testi təkrar etmisən.',
            ]);
          }

          void leagueDetail() {
            _details(context, rank?.label ?? '${league.name} liqası', [
              'Ümumi nəticən · ${user.xpPoints} XP',
              league == League.values.last
                  ? 'Ən yüksək liqadasan! Həftəlik liderlər cədvəlində yerini qoru.'
                  : 'Liqa həftəlik liderlər cədvəlindəki yerinə görə yüksəlir və ya qorunur.',
            ]);
          }

          final year = user.registeredAt?.toLocal().year;
          final identity = [
            if (publicHandle(user).isNotEmpty)
              publicHandle(user).replaceAll('i', 'İ').toUpperCase(),
            if (year != null) _memberSince(year),
          ].join(' · ');
          return Scaffold(
              backgroundColor: palette.canvas,
              appBar: AppBar(
                  backgroundColor: background,
                  foregroundColor: ink,
                  iconTheme: IconThemeData(color: ink),
                  actionsIconTheme: IconThemeData(color: ink),
                  scrolledUnderElevation: 0,
                  leading: IziCloseButton(
                    key: const Key('profile_close_button'),
                    tooltip: 'Profili bağla',
                    onPressed: () {
                      if (Navigator.canPop(context)) {
                        Navigator.maybePop(context);
                      } else {
                        AppShellScope.maybeOf(context)?.selectTab(0);
                      }
                    },
                  ),
                  centerTitle: true,
                  title: Text(user.fullName,
                      style: TextStyle(color: ink),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  actions: [
                    IconButton(
                        tooltip: 'Ayarlar',
                        icon: const Icon(Icons.settings_outlined),
                        onPressed: () {
                          Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                  builder: (_) => const PreferencesScreen()));
                        })
                  ]),
              body: SafeArea(
                  top: false,
                  child: IziRefreshScrollView.single(
                    onRefresh: _refresh,
                    padding: EdgeInsets.zero,
                    child: Column(children: [
                      if (user.provider == AuthProviderType.guest)
                        TextButton.icon(
                          icon: const Icon(Icons.person_add_alt_1),
                          label: const Text('Nəticələrini saxla · Hesab yarat'),
                          onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                  builder: (_) => RegisterScreen(
                                      trackId: user.activeTrackId))),
                        ),
                      Container(
                          width: double.infinity,
                          color: background,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.only(top: 6),
                          child: Semantics(
                              button: true,
                              label: 'Avatarı dəyiş',
                              child: GestureDetector(
                                  onTap: () =>
                                      _chooseAvatar(context, user, selected),
                                  child: Stack(
                                      alignment: Alignment.bottomRight,
                                      children: [
                                        SizedBox(
                                            height: 192,
                                            width: 214,
                                            child: fallbackPhotoUri != null
                                                ? Center(
                                                    child: ClipOval(
                                                      child: SizedBox.square(
                                                        dimension: 176,
                                                        child: Image.network(
                                                          fallbackPhotoUri
                                                              .toString(),
                                                          headers:
                                                              NetworkImageView
                                                                  .headersFor(
                                                            context,
                                                            fallbackPhotoUri,
                                                          ),
                                                          fit: BoxFit.cover,
                                                          frameBuilder:
                                                              IziImageSkeleton
                                                                  .avatarFrame,
                                                          errorBuilder: (_, __,
                                                                  ___) =>
                                                              AnimatedAvatar(
                                                                  selected,
                                                                  gaze: Offset
                                                                      .zero),
                                                        ),
                                                      ),
                                                    ),
                                                  )
                                                : AnimatedAvatar(selected,
                                                    gaze: Offset.zero)),
                                        Positioned(
                                            bottom: 12,
                                            right: 0,
                                            child: CircleAvatar(
                                                backgroundColor: palette.canvas,
                                                radius: 23,
                                                child: CircleAvatar(
                                                    radius: 19,
                                                    backgroundColor:
                                                        palette.primary,
                                                    child: const Icon(
                                                        Icons.edit_rounded,
                                                        size: 19,
                                                        color: AppColors
                                                            .lightText)))),
                                      ])))),
                      Padding(
                          padding: const EdgeInsets.fromLTRB(20, 18, 20, 36),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (identity.isNotEmpty) ...[
                                  Text(identity,
                                      style: profileHeading(context)),
                                  const SizedBox(height: 16),
                                ],
                                ProfileFriends(
                                    key: ValueKey(user.id),
                                    refreshRevision: _revision,
                                    user: user,
                                    trackIcon: subjectSvgFor(track.iconKey)),
                                const SizedBox(height: 32),
                                Text('ÜMUMİ BAXIŞ',
                                    style: profileHeading(context)),
                                const SizedBox(height: 14),
                                Row(children: [
                                  _ProfileStat(
                                      const AppSvgIcon(
                                          AppIconAssets.streakFlame),
                                      Text('${wallet.streak} gün'),
                                      onTap: () => showStreakScreen(context)),
                                  _ProfileStat(
                                      const AppSvgIcon(AppIconAssets.nodeBook),
                                      Text('$tests test'),
                                      onTap: testsDetail),
                                ]),
                                const SizedBox(height: 14),
                                Row(children: [
                                  _ProfileStat(LeagueCup(league),
                                      Text(rank?.label ?? league.name),
                                      onTap: leagueDetail),
                                  _ProfileStat(
                                      const AppSvgIcon(AppIconAssets.xpBolt),
                                      Text('${user.xpPoints} XP'),
                                      onTap: leagueDetail),
                                ]),
                                const SizedBox(height: 14),
                                Row(children: [
                                  _ProfileStat(
                                      const AppSvgIcon(AppIconAssets.diamond),
                                      DiamondCount(wallet.balance,
                                          suffix: ' almaz'),
                                      onTap: () => showDiamondSheet(context)),
                                  _ProfileStat(
                                      Icon(Icons.replay_rounded,
                                          color: palette.muted),
                                      Text('$repeats təkrar'),
                                      onTap: testsDetail),
                                ]),
                                const SizedBox(height: 32),
                                ProfileAchievements(
                                    tests: attempts,
                                    xp: user.xpPoints,
                                    streak: user.longestStreak >
                                            wallet.longestStreak
                                        ? user.longestStreak
                                        : wallet.longestStreak),
                              ])),
                    ]),
                  )));
        });
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat(this.icon, this.value, {this.onTap});
  final VoidCallback? onTap;
  final Widget icon;
  final Widget value;
  @override
  Widget build(BuildContext context) => Expanded(
        child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(children: [
                  SizedBox.square(dimension: 24, child: icon),
                  const SizedBox(width: 8),
                  Flexible(
                      child: DefaultTextStyle.merge(
                          child: value,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                  fontSize: AppFontSize.md, fontWeight: FontWeight.w700))),
                ]))),
      );
}
