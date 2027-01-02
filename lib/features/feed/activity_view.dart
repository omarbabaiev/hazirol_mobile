import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_refresh_scroll_view.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/features/achievements/achievement_definitions.dart';
import 'package:hazirol_mobile/features/achievements/medals.dart';
import 'package:hazirol_mobile/features/achievements/widgets/collection_detail.dart';
import 'package:hazirol_mobile/features/achievements/widgets/medal_art.dart';
import 'package:hazirol_mobile/features/notifications/notification_inbox_tab.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

class ApiActivityScreen extends StatefulWidget {
  const ApiActivityScreen({
    super.key,
    required this.social,
    required this.onRead,
    required this.onPost,
    required this.openProfile,
    required this.avatar,
    this.onFriendStreaks,
    this.inboxLoader,
    this.initialTab = 0,
  });

  final ApiSocialRepository social;
  final VoidCallback onRead;
  final ValueChanged<String> onPost;
  final ValueChanged<SocialPerson> openProfile;
  final Widget Function(SocialPerson) avatar;
  final VoidCallback? onFriendStreaks;
  final InboxPageLoader? inboxLoader;
  final int initialTab;

  @override
  State<ApiActivityScreen> createState() => _ApiActivityScreenState();
}

class _ApiActivityScreenState extends State<ApiActivityScreen> {
  static const _pageSize = 50;
  late int _tabIndex = widget.initialTab.clamp(0, 1);
  List<SocialActivityItem>? _items;
  int _nextPage = 0;
  int _request = 0;
  bool _loading = false;
  bool _more = false;
  bool _failed = false;
  bool _acknowledged = false;
  bool _marking = false;
  bool _offerReadAll = false;
  String? _footerError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool append = false}) async {
    if (_marking || (append && (_loading || !_more))) return;
    final request = ++_request;
    final page = append ? _nextPage : 0;
    setState(() {
      _failed = false;
      _loading = true;
      _footerError = null;
    });
    late final SocialActivityFeed feed;
    try {
      feed = await widget.social.getActivity(page: page, size: _pageSize);
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() {
        _loading = false;
        _failed = _items == null;
        if (append) _footerError = 'Əvvəlki bildirişlər yüklənmədi.';
      });
      if (!_failed && !append) {
        showIziNotice(context, 'Bildirişlər yenilənmədi.');
      }
      return;
    }
    if (!mounted || request != _request) return;
    final byId = {
      if (append)
        for (final item in _items!) item.id: item,
      for (final item in feed.items) item.id: item,
    };
    final stalled = append &&
        feed.items.length >= _pageSize &&
        byId.length == _items!.length;
    setState(() {
      _items = byId.values.toList();
      _nextPage = page + 1;
      _loading = false;
      _more = !stalled && feed.items.length >= _pageSize;
      if (!append) _acknowledged = false;
      if (stalled) _footerError = 'Bildiriş siyahısı dəyişdi. Siyahını yenilə.';
    });

    // /read is global. Only acknowledge automatically after the last
    // page, when all unread items are present. A server-side read-through
    // ID is still needed for concurrent arrivals.
    if (_acknowledged) {
      // An explicit acknowledgement on a previous page covers the original
      // snapshot. A later count means new arrivals, not stale local flags.
      if (feed.unreadCount > 0) {
        setState(() {
          _footerError = 'Yeni bildirişlər var. Siyahını yenilə.';
          _more = false;
        });
      }
      return;
    }
    final unread = _items!.where((item) => !item.read).toList();
    final blocked = widget.social.blockedIds;
    final visibleUnreadIds = unread
        .where((item) => !blocked.contains(item.actor?.userId))
        .map((item) => item.id)
        .where((id) => id.isNotEmpty)
        .toList();
    final hidden = unread.any((item) => blocked.contains(item.actor?.userId));
    _offerReadAll = feed.unreadCount > 0 && (_more || hidden);
    final allowGlobalFallback =
        !_more && !hidden && visibleUnreadIds.length == unread.length;
    if (visibleUnreadIds.isNotEmpty &&
        ModalRoute.of(context)?.isCurrent == true) {
      await _markBatchRead(
        visibleUnreadIds,
        allowGlobalFallback: allowGlobalFallback,
      );
      return;
    }
    if (feed.unreadCount == 0) {
      widget.onRead();
    }
  }

  Future<void> _markBatchRead(
    List<String> ids, {
    required bool allowGlobalFallback,
  }) async {
    if (ids.isEmpty || _marking) return;
    setState(() => _marking = true);
    try {
      final result = await widget.social.markActivityReadBatch(ids);
      if (!mounted) return;
      final readSet = result.readIds.toSet();
      setState(() {
        _items = _items
            ?.map((item) => readSet.contains(item.id)
                ? SocialActivityItem(
                    id: item.id,
                    kind: item.kind,
                    actor: item.actor,
                    postId: item.postId,
                    title: item.title,
                    read: true,
                    createdAt: item.createdAt,
                  )
                : item)
            .toList();
        if (result.unreadCount == 0) {
          _acknowledged = true;
          _offerReadAll = false;
        } else {
          _offerReadAll = true;
        }
      });
      if (result.unreadCount == 0) {
        widget.onRead();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if ((e.status == 404 || e.status == 405) && allowGlobalFallback) {
        try {
          await widget.social.markActivityRead();
          if (!mounted) return;
          setState(() {
            _acknowledged = true;
            _offerReadAll = false;
          });
          widget.onRead();
        } catch (_) {
          if (mounted) setState(() => _offerReadAll = true);
        }
      } else {
        setState(() => _offerReadAll = true);
      }
    } catch (_) {
      if (mounted) setState(() => _offerReadAll = true);
    } finally {
      if (mounted) setState(() => _marking = false);
    }
  }

  Future<void> _markAllRead() async {
    if (_loading || _marking) return;
    setState(() => _marking = true);
    final onRead = widget.onRead;
    try {
      await widget.social.markActivityRead();
    } catch (_) {
      if (mounted) {
        showIziNotice(context, 'Oxunma vəziyyəti yadda saxlanmadı.');
        setState(() => _offerReadAll = true);
      }
      return;
    } finally {
      if (mounted) setState(() => _marking = false);
    }
    if (mounted) {
      setState(() {
        _acknowledged = true;
        _offerReadAll = false;
      });
    }
    onRead();
  }

  void _openPost(String id) {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    final onPost = widget.onPost;
    Navigator.of(context).pop();
    onPost(id);
  }

  void _openFriendStreaks() {
    final cb = widget.onFriendStreaks;
    if (cb == null || ModalRoute.of(context)?.isCurrent != true) return;
    Navigator.of(context).pop();
    cb();
  }

  Widget? _footer() {
    if (_loading && _more) return const IziListSkeleton(rows: 1);
    if (!_more && _footerError == null && !_offerReadAll) return null;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        if (_footerError case final error?) ...[
          Text(error, textAlign: TextAlign.center),
          const SizedBox(height: 12),
        ],
        if (_offerReadAll)
          TextButton(
            onPressed: _marking || _loading ? null : _markAllRead,
            child:
                const Text('Hamısını oxunmuş say', textAlign: TextAlign.center),
          ),
        if (_more || _footerError != null)
          TactileButton(
            label: _footerError == null ? 'Daha çox göstər' : 'Yenidən cəhd et',
            variant: TactileButtonVariant.neutral,
            onPressed: _marking ? null : () => _load(append: _more),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final extras = AppScope.maybeOf(context)?.extrasRepository;
    final inboxLoader = widget.inboxLoader ?? extras?.fetchNotifications;
    final socialBody = _failed
        ? Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                Image.asset('assets/images/izi_map_sleep.png',
                    height: 100, excludeFromSemantics: true),
                const SizedBox(height: 16),
                Text('Bildirişlər yüklənmədi',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 20),
                TactileButton(label: 'Yenidən cəhd et', onPressed: _load),
              ]),
            ),
          )
        : items == null
            ? const IziListSkeleton(rows: 6, padding: EdgeInsets.all(16))
            : ListenableBuilder(
                listenable: widget.social.socialRevision,
                builder: (context, _) {
                  final blocked = widget.social.blockedIds;
                  return ActivityList(
                    items: items
                        .where(
                            (item) => !blocked.contains(item.actor?.userId))
                        .toList(),
                    onRefresh: _load,
                    avatar: widget.avatar,
                    openProfile: widget.openProfile,
                    onPost: _openPost,
                    onFriendStreaks:
                        widget.onFriendStreaks == null ? null : _openFriendStreaks,
                    acknowledged: _acknowledged,
                    footer: _footer(),
                  );
                },
              );
    if (inboxLoader == null) {
      return ActivityScaffold(body: socialBody);
    }
    final p = context.palette;
    return ActivityScaffold(
      body: Column(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: p.border, width: 1.5)),
            ),
            child: Row(
              children: [
                for (final (idx, label) in const [
                  (0, 'SOSİAL'),
                  (1, 'SİSTEM VƏ TƏKLİFLƏR'),
                ])
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _tabIndex = idx),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: _tabIndex == idx
                                  ? AppColors.info
                                  : Colors.transparent,
                              width: 3,
                            ),
                          ),
                        ),
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .labelLarge
                              ?.copyWith(
                                fontSize: AppFontSize.xs,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                                color:
                                    _tabIndex == idx ? AppColors.info : p.muted,
                              ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _tabIndex == 0
                ? socialBody
                : NotificationInboxTab(loader: inboxLoader),
          ),
        ],
      ),
    );
  }
}

class ActivityScaffold extends StatelessWidget {
  const ActivityScaffold({super.key, required this.body});

  final Widget body;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title:
            const FittedBox(fit: BoxFit.scaleDown, child: Text('Bildirişlər')),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Divider(height: 2, thickness: 2, color: p.border),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: body,
          ),
        ),
      ),
    );
  }
}

enum _Period {
  today('Bu gün'),
  yesterday('Dünən'),
  earlier('Daha əvvəl');

  const _Period(this.title);
  final String title;

  static _Period of(DateTime? instant, DateTime today) {
    if (instant == null) return earlier;
    final date = BakuClock.calendar(instant);
    if (DateUtils.isSameDay(date, today)) return _Period.today;
    if (DateUtils.isSameDay(date, today.subtract(const Duration(days: 1)))) {
      return yesterday;
    }
    return earlier;
  }
}

class ActivityList extends StatelessWidget {
  const ActivityList({
    super.key,
    required this.items,
    required this.onRefresh,
    required this.avatar,
    required this.openProfile,
    required this.onPost,
    this.onFriendStreaks,
    this.footer,
    this.acknowledged = false,
  });

  final ValueChanged<String> onPost;
  final VoidCallback? onFriendStreaks;
  final Widget? footer;
  final bool acknowledged;

  final List<SocialActivityItem> items;
  final RefreshCallback onRefresh;
  final Widget Function(SocialPerson) avatar;
  final ValueChanged<SocialPerson> openProfile;

  @override
  Widget build(BuildContext context) {
    final now = BakuClock.now();
    final groups = <_Period, List<SocialActivityItem>>{};
    for (final item in items) {
      (groups[_Period.of(item.createdAt, now)] ??= []).add(item);
    }
    return IziRefreshScrollView(
      onRefresh: onRefresh,
      slivers: [
        if (items.isEmpty && footer == null)
          SliverFillRemaining(
            hasScrollBody: false,
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Image.asset('assets/images/izi_wink.png',
                  height: 106, excludeFromSemantics: true),
              const SizedBox(height: 16),
              Text('Hələ bildiriş yoxdur',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall),
            ]),
          ),
        for (final period in _Period.values)
          if (groups[period] case final group?) ...[
            SliverToBoxAdapter(child: ActivityHeading(period.title)),
            SliverList.builder(
              itemCount: group.length,
              itemBuilder: (context, i) {
                final item = group[i];
                final (title, detail, art, action) = _content(context, item);
                return ActivityRow(
                  title: title,
                  detail: detail,
                  art: art,
                  time: _time(item.createdAt, period, now),
                  unread: !acknowledged && !item.read,
                  onTap: action,
                );
              },
            ),
          ],
        if (footer != null) SliverToBoxAdapter(child: footer),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }

  String _time(DateTime? instant, _Period period, DateTime now) {
    if (instant == null) return '';
    final date = BakuClock.calendar(instant);
    if (period == _Period.earlier) {
      final day = '${date.day}.${date.month.toString().padLeft(2, '0')}';
      return date.year == now.year ? day : '$day.${date.year}';
    }
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  (String, String, Widget, VoidCallback?) _content(
      BuildContext context, SocialActivityItem item) {
    final actor = item.actor;
    final title = item.title.trim();
    final postId = item.postId?.trim() ?? '';
    final VoidCallback? openPost =
        (item.kind == 'KUDOS' || item.kind == 'COMMENT') && postId.isNotEmpty
            ? () => onPost(postId)
            : null;
    final isFriendStreak = item.kind.startsWith('FRIEND_STREAK') ||
        item.kind == 'FRIEND_NUDGE';
    final VoidCallback? openFriendStreak =
        isFriendStreak ? onFriendStreaks : null;
    if (actor != null && item.kind != 'MEDAL' && item.kind != 'ACHIEVEMENT') {
      final name = actor.displayName.trim();
      final message = title.startsWith('$name ')
          ? title.substring(name.length).trimLeft()
          : title;
      return (
        name.isEmpty ? title : name,
        name.isEmpty || message == name ? '' : message,
        ActivityAvatar(
          avatar(actor),
          follow: item.kind == 'FOLLOW',
          comment: item.kind == 'COMMENT',
          nudge: isFriendStreak,
          accepted: item.kind == 'FRIEND_STREAK_ACCEPTED' ||
              item.kind == 'FRIEND_STREAK_DAY_SAVED',
        ),
        openFriendStreak ??
            openPost ??
            (actor.userId.isEmpty ? null : () => openProfile(actor)),
      );
    }
    if (isFriendStreak) {
      return (
        title,
        'Dost seriyaları',
        const AppSvgIcon(AppIconAssets.streakFlame, size: 46),
        openFriendStreak,
      );
    }
    final (IconData icon, Color color)? extraArt = switch (item.kind) {
      'LEADERBOARD_OVERTAKEN' ||
      'LEAGUE_ENDING' ||
      'LEAGUE_RESULT' ||
      'LEAGUE_CLOSE_TO_PROMOTION' ||
      'LEAGUE_DEMOTION_RISK' ||
      'LEAGUE_STARTED' ||
      'RANK_UP' =>
        (Icons.emoji_events_rounded, const Color(0xFFFFC800)),
      'ENERGY_FULL' ||
      'DAILY_FREE_ENERGY' ||
      'CHEST_UNCLAIMED' ||
      'XP_BOOST_EXPIRING' =>
        (Icons.bolt_rounded, AppColors.secondary),
      'STREAK_RISK' ||
      'STREAK_FROZEN' ||
      'STREAK_REPAIR_WINDOW' ||
      'STREAK_MILESTONE' =>
        (Icons.local_fire_department_rounded, AppColors.streak),
      'ESSAY_REVIEWED' ||
      'WEAK_TOPIC' ||
      'WEEKLY_SUMMARY' ||
      'MISTAKES_DUE' ||
      'ATTEMPT_IN_PROGRESS' =>
        (Icons.menu_book_rounded, AppColors.info),
      'REFERRAL_REWARD' ||
      'REFERRAL_PENDING' ||
      'PROMO_RECEIVED' ||
      'PROMO_EXPIRING' ||
      'ENTITLEMENT_GRANTED' ||
      'PERSONAL_OFFER' =>
        (Icons.card_giftcard_rounded, AppColors.premium),
      'SUPPORT_REPLIED' ||
      'QUESTION_REPORT_RESOLVED' ||
      'MODERATION_ACTION' ||
      'NEW_DEVICE_LOGIN' ||
      'PASSWORD_CHANGED' =>
        (Icons.verified_user_rounded, AppColors.success),
      _ => null,
    };
    if (extraArt != null) {
      return (
        title,
        '',
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: extraArt.$2.withValues(alpha: 0.16),
            border: Border.all(
              color: extraArt.$2.withValues(alpha: 0.55),
              width: 1.5,
            ),
          ),
          child: Icon(extraArt.$1, color: extraArt.$2, size: 24),
        ),
        openPost,
      );
    }
    // The activity endpoint supplies a localized title, without a catalog ID.
    final label = switch (item.kind) {
      'ACHIEVEMENT' => 'Yeni nailiyyət',
      'MEDAL' => 'Yeni medal',
      _ => '',
    };
    final name = label.isNotEmpty && title.startsWith('$label:')
        ? title.substring(label.length + 1).trim()
        : title;
    if (item.kind == 'ACHIEVEMENT') {
      final base = name.replaceFirst(RegExp(r' (I|II|III)$'), '');
      final spec = AchievementCatalog.all
          .where((s) =>
              s.title == base || s.tiers.any((tier) => tier.title == base))
          .firstOrNull;
      return (
        name,
        label,
        AppSvgIcon(spec?.svgAsset ?? AppIconAssets.crown, size: 52),
        spec == null ? null : () => _openReward(context, name, spec: spec),
      );
    }
    if (item.kind == 'MEDAL') {
      final medal = Medal.values.where((m) => m.title == name).firstOrNull;
      return (
        name,
        label,
        medal == null
            ? const AppSvgIcon(AppIconAssets.achLeague, size: 48)
            : MedalArt(medal, size: 52),
        medal == null ? null : () => _openReward(context, name, medal: medal),
      );
    }
    return (
      title,
      '',
      const AppSvgIcon(AppIconAssets.feedBell,
          size: 34, color: AppColors.primary),
      openPost,
    );
  }

  // Show the earned event's catalog requirements without inventing live stats.
  void _openReward(BuildContext context, String name,
      {AchievementSpec? spec, Medal? medal}) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (context) => CollectionDetail(
        category: medal == null ? 'Nailiyyət' : 'Medal',
        title: name,
        status: 'Qazanılıb',
        earned: true,
        description: spec?.description,
        accent: medal?.accent ?? spec!.primaryColor,
        artBuilder: (size, spin) => medal == null
            ? AppSvgIcon(spec!.svgAsset, size: size)
            : spin
                ? SpinningMedal(medal, size: size)
                : MedalArt(medal, size: size),
        progress:
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(medal == null ? 'Pillələr' : 'Şərtlər',
              style: Theme.of(context).textTheme.titleLarge),
          if (medal != null)
            for (final goal in medal.goals)
              Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(goal.$3)),
          if (spec != null)
            for (final tier in spec.tiers) ...[
              const SizedBox(height: 14),
              Text(tier.title, style: Theme.of(context).textTheme.titleMedium),
              Text(tier.requirement),
            ],
        ]),
      ),
    ));
  }
}

class ActivityHeading extends StatelessWidget {
  const ActivityHeading(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
      child: Stack(alignment: Alignment.centerLeft, children: [
        Divider(color: context.palette.border, thickness: 2),
        Container(
          color: context.palette.canvas,
          padding: const EdgeInsets.only(right: 14),
          child: Semantics(
            header: true,
            child: Text(title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    )),
          ),
        ),
      ]),
    );
  }
}

class ActivityAvatar extends StatelessWidget {
  const ActivityAvatar(
    this.avatar, {
    super.key,
    this.follow = false,
    this.comment = false,
    this.nudge = false,
    this.accepted = false,
  });
  final Widget avatar;
  final bool follow;
  final bool comment;
  final bool nudge;
  final bool accepted;

  @override
  Widget build(BuildContext context) {
    final badgeColor = follow
        ? AppColors.info
        : comment
            ? AppColors.secondary
            : accepted
                ? AppColors.success
                : nudge
                    ? AppColors.iziOrange
                    : const Color(0xFFFF5577);
    final badgeIcon = follow
        ? Icons.person_add_rounded
        : comment
            ? Icons.chat_bubble_rounded
            : accepted
                ? Icons.check_rounded
                : nudge
                    ? Icons.local_fire_department_rounded
                    : Icons.favorite_rounded;
    return Stack(clipBehavior: Clip.none, children: [
      avatar,
      Positioned(
        bottom: -3,
        right: -4,
        child: Container(
          width: 25,
          height: 25,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: badgeColor,
            border: Border.all(color: context.palette.canvas, width: 2),
          ),
          child: Icon(badgeIcon, size: 14, color: Colors.white),
        ),
      ),
    ]);
  }
}

class ActivityRow extends StatelessWidget {
  const ActivityRow({
    super.key,
    required this.art,
    required this.title,
    required this.detail,
    required this.time,
    required this.unread,
    this.onTap,
  });

  final Widget art;
  final String title, detail, time;
  final bool unread;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final stackTime = MediaQuery.textScalerOf(context).scale(14) > 18 ||
        MediaQuery.sizeOf(context).width < 340;
    final stamp = Text(time,
        style: text.bodyMedium?.copyWith(
          color: unread ? p.questionInk : p.muted,
          fontSize: AppFontSize.sm,
          fontWeight: FontWeight.w500,
        ));
    return MergeSemantics(
      child: Material(
        color: unread ? p.surface : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            child: Row(children: [
              SizedBox.square(dimension: 52, child: Center(child: art)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                              child: Text(title,
                                  style: text.titleMedium?.copyWith(
                                    fontSize: AppFontSize.md,
                                    height: 1.25,
                                    fontWeight: FontWeight.w600,
                                  ))),
                          if (unread)
                            Semantics(
                              label: 'Oxunmamış',
                              child: Container(
                                margin: const EdgeInsets.only(left: 8, top: 6),
                                width: 9,
                                height: 9,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.iziOrange,
                                ),
                              ),
                            ),
                          if (!stackTime && time.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            stamp,
                          ],
                        ]),
                    if (detail.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(detail,
                          style: text.bodyMedium?.copyWith(
                            color: p.muted,
                            fontWeight: FontWeight.w500,
                            height: 1.3,
                          )),
                    ],
                    if (stackTime && time.isNotEmpty) stamp,
                  ],
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
