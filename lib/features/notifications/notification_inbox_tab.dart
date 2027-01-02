import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_refresh_scroll_view.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/network/json_read.dart';
import 'package:hazirol_mobile/core/network/notification_route.dart';
import 'package:hazirol_mobile/features/feed/activity_view.dart';
import 'package:hazirol_mobile/features/notifications/notification_dispatcher.dart';

/// Immutable item parsed from `GET /api/v1/notifications`.
class InboxNotificationItem {
  const InboxNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.data,
    this.sentAt,
    this.read,
  });

  final String id;
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final DateTime? sentAt;
  final bool? read;

  NotificationRoute? get route => NotificationRoute.fromMessageData(data);

  NotificationCategory get category {
    final parsed = route;
    if (parsed != null) return parsed.category;
    final raw = NotificationCategory.tryParse(data['category']);
    return raw ?? NotificationCategory.studyProgress;
  }

  factory InboxNotificationItem.fromJson(Map<String, dynamic> json) {
    final rawData = jMap(json['data']) ?? const <String, dynamic>{};
    return InboxNotificationItem(
      id: jStr(json['id']) ?? '',
      title: jStr(json['title']) ?? 'HazırOl',
      body: jStr(json['body']) ?? '',
      data: rawData,
      sentAt: jDate(json['sentAt']) ?? jDate(json['createdAt']),
      read: json['read'] is bool ? json['read'] as bool : null,
    );
  }
}

typedef InboxPageLoader = Future<List<Map<String, dynamic>>> Function({
  int page,
  int size,
});

/// Standalone screen wrapper for deep links (`screen=notifications_inbox`).
class NotificationInboxScreen extends StatelessWidget {
  const NotificationInboxScreen({super.key, this.loader});

  final InboxPageLoader? loader;

  @override
  Widget build(BuildContext context) {
    final extras = AppScope.maybeOf(context)?.extrasRepository;
    final pageLoader = loader ?? extras?.fetchNotifications;
    return ActivityScaffold(
      body: pageLoader == null
          ? const Center(child: Text('Bildiriş qutusu əlçatan deyil.'))
          : NotificationInboxTab(loader: pageLoader),
    );
  }
}

/// Grouped inbox list backed by `GET /api/v1/notifications`.
class NotificationInboxTab extends StatefulWidget {
  const NotificationInboxTab({super.key, required this.loader});

  final InboxPageLoader loader;

  @override
  State<NotificationInboxTab> createState() => _NotificationInboxTabState();
}

class _NotificationInboxTabState extends State<NotificationInboxTab> {
  static const _pageSize = 30;
  List<InboxNotificationItem>? _items;
  Set<String> _seenIds = const {};
  int _nextPage = 0;
  int _request = 0;
  bool _loading = false;
  bool _more = false;
  bool _failed = false;
  String? _footerError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool append = false}) async {
    if (append && (_loading || !_more)) return;
    final req = ++_request;
    final page = append ? _nextPage : 0;
    setState(() {
      _loading = true;
      _failed = false;
      _footerError = null;
    });
    final deps = AppScope.maybeOf(context);
    final userId = deps?.authRepository.currentUser?.id;
    final seenKey = userId == null
        ? null
        : NotificationPreferencesStore.inboxSeenKey(userId);
    final priorSeen = seenKey == null
        ? <String>{}
        : (deps?.profileStore.read<List>(seenKey) ?? const [])
            .whereType<String>()
            .toSet();
    try {
      final raw = await widget.loader(page: page, size: _pageSize);
      if (!mounted || req != _request) return;
      final parsed = raw.map(InboxNotificationItem.fromJson).toList();
      final byId = <String, InboxNotificationItem>{
        if (append && _items != null)
          for (final item in _items!)
            (item.id.isNotEmpty ? item.id : '${item.title}_${item.sentAt}'):
                item,
        for (final item in parsed)
          (item.id.isNotEmpty ? item.id : '${item.title}_${item.sentAt}'): item,
      };
      final items = byId.values.toList();
      setState(() {
        _seenIds = priorSeen;
        _items = items;
        _nextPage = page + 1;
        _more = parsed.length >= _pageSize;
        _loading = false;
      });
      if (seenKey != null && deps != null && items.isNotEmpty) {
        final merged = {
          ...items.map((e) => e.id).where((id) => id.isNotEmpty),
          ...priorSeen,
        }.take(200).toList(growable: false);
        await deps.profileStore.write(seenKey, merged);
      }
    } catch (_) {
      if (!mounted || req != _request) return;
      setState(() {
        _loading = false;
        _failed = _items == null;
        if (append) _footerError = 'Əvvəlki bildirişlər yüklənmədi.';
      });
    }
  }

  void _open(InboxNotificationItem item) {
    final route = item.route;
    final deps = AppScope.maybeOf(context);
    if (route == null || deps == null) return;
    if (route.target == NotificationTarget.notificationsInbox) return;
    final nav = Navigator.of(context, rootNavigator: true);
    NotificationDispatcher.dispatch(
      route,
      navigator: nav,
      dependencies: deps,
    );
  }

  String _formatTime(DateTime? instant, DateTime today) {
    if (instant == null) return '';
    final date = BakuClock.calendar(instant);
    if (DateUtils.isSameDay(date, today) ||
        DateUtils.isSameDay(date, today.subtract(const Duration(days: 1)))) {
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    }
    final day = '${date.day}.${date.month.toString().padLeft(2, '0')}';
    return date.year == today.year ? day : '$day.${date.year}';
  }

  String _periodOf(DateTime? instant, DateTime today) {
    if (instant == null) return 'Daha əvvəl';
    final date = BakuClock.calendar(instant);
    if (DateUtils.isSameDay(date, today)) return 'Bu gün';
    if (DateUtils.isSameDay(date, today.subtract(const Duration(days: 1)))) {
      return 'Dünən';
    }
    return 'Daha əvvəl';
  }

  (IconData, Color) _badgeFor(InboxNotificationItem item) {
    final campaign =
        (item.data['campaign'] ?? item.data['kind'] ?? item.data['type'] ?? '')
            .toString()
            .toUpperCase();
    if (campaign.startsWith('FRIEND_STREAK') || campaign == 'FRIEND_NUDGE') {
      return (Icons.local_fire_department_rounded, AppColors.iziOrange);
    }
    return switch (item.category) {
      NotificationCategory.reminders ||
      NotificationCategory.streak =>
        (Icons.local_fire_department_rounded, AppColors.streak),
      NotificationCategory.friendStreaks =>
        (Icons.group_rounded, AppColors.iziOrange),
      NotificationCategory.social =>
        (Icons.favorite_rounded, const Color(0xFFFF5577)),
      NotificationCategory.leagues =>
        (Icons.emoji_events_rounded, const Color(0xFFFFC800)),
      NotificationCategory.studyProgress =>
        (Icons.menu_book_rounded, AppColors.info),
      NotificationCategory.energyAndRewards =>
        (Icons.bolt_rounded, AppColors.secondary),
      NotificationCategory.offers =>
        (Icons.card_giftcard_rounded, AppColors.premium),
      NotificationCategory.system =>
        (Icons.verified_user_rounded, AppColors.success),
    };
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Image.asset(
                'assets/images/izi_map_sleep.png',
                height: 100,
                excludeFromSemantics: true,
              ),
              const SizedBox(height: 16),
              Text(
                'Bildirişlər yüklənmədi',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 20),
              TactileButton(label: 'Yenidən cəhd et', onPressed: _load),
            ],
          ),
        ),
      );
    }
    final items = _items;
    if (items == null) {
      return const IziListSkeleton(rows: 6, padding: EdgeInsets.all(16));
    }
    final now = BakuClock.now();
    final groups = <String, List<InboxNotificationItem>>{};
    for (final item in items) {
      (groups[_periodOf(item.sentAt, now)] ??= []).add(item);
    }
    return IziRefreshScrollView(
      onRefresh: _load,
      slivers: [
        if (items.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/images/izi_wink.png',
                  height: 106,
                  excludeFromSemantics: true,
                ),
                const SizedBox(height: 16),
                Text(
                  'Hələ sistem bildirişi yoxdur',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ],
            ),
          ),
        for (final period in const ['Bu gün', 'Dünən', 'Daha əvvəl'])
          if (groups[period] case final group?) ...[
            SliverToBoxAdapter(child: ActivityHeading(period)),
            SliverList.builder(
              itemCount: group.length,
              itemBuilder: (context, i) {
                final item = group[i];
                final (icon, color) = _badgeFor(item);
                final isUnread = item.read == false ||
                    (item.read == null &&
                        item.id.isNotEmpty &&
                        !_seenIds.contains(item.id));
                return ActivityRow(
                  title: item.title,
                  detail: item.body,
                  time: _formatTime(item.sentAt, now),
                  unread: isUnread,
                  art: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withValues(alpha: 0.16),
                      border: Border.all(
                        color: color.withValues(alpha: 0.55),
                        width: 1.5,
                      ),
                    ),
                    child: Icon(icon, color: color, size: 24),
                  ),
                  onTap: item.route == null ? null : () => _open(item),
                );
              },
            ),
          ],
        if (_loading && _more)
          const SliverToBoxAdapter(child: IziListSkeleton(rows: 1))
        else if (_more || _footerError != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  if (_footerError case final err?) ...[
                    Text(err, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                  ],
                  TactileButton(
                    label: _footerError == null
                        ? 'Daha çox göstər'
                        : 'Yenidən cəhd et',
                    variant: TactileButtonVariant.neutral,
                    onPressed: () => _load(append: _more),
                  ),
                ],
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}
