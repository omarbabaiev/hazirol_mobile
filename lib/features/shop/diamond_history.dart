import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/diamond_count.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_refresh_scroll_view.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_panel_skeletons.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/network/json_read.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/streak/streak_calendar.dart'
    show kAzMonthsGenitive;
import 'package:phosphor_icons/phosphor_icons.dart';

import 'shop_banners.dart';
import 'diamond_sheet.dart';

Future<void> showDiamondHistory(BuildContext context) async {
  final deps = AppScope.of(context);
  final wallet = deps.rewards;
  if (wallet is! WalletHistoryRepository) return;
  final user = deps.authRepository.currentUser;
  final earn = await Navigator.of(context, rootNavigator: true).push<bool>(
    MaterialPageRoute(
        fullscreenDialog: true, builder: (_) => _History(wallet, deps)),
  );
  if (earn == true &&
      context.mounted &&
      user?.accountKey == deps.authRepository.currentUser?.accountKey) {
    await showDiamondSheet(context, startFree: true);
  }
}

class _History extends StatefulWidget {
  const _History(this.wallet, this.deps);
  final WalletHistoryRepository wallet;
  final AppDependencies deps;
  @override
  State<_History> createState() => _HistoryState();
}

class _HistoryState extends State<_History> {
  static const size = 20;
  final _rows = <_Transaction>[];
  final _ids = <String>{};
  int _page = 0;
  bool _loading = false, _more = true, _failed = false;
  late final _user = widget.deps.authRepository.currentUser;
  bool get _sameAccount {
    final current = widget.deps.authRepository.currentUser;
    return _user?.accountKey == current?.accountKey &&
        _user?.activeTrackId == current?.activeTrackId;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool refresh = false}) async {
    if (_loading || !_sameAccount) return;
    setState(() {
      _loading = true;
      if (refresh) _page = 0;
      _failed = false;
    });
    try {
      final entries =
          await widget.wallet.fetchWalletTransactions(page: _page, size: size);
      if (!mounted || !_sameAccount) return;
      if (_page == 0) {
        _rows.clear();
        _ids.clear();
      }
      final before = _rows.length;
      for (final entry in entries) {
        final id = jStr(entry['id']);
        if (id == null || _ids.add(id)) _rows.add(_Transaction(entry));
      }
      _page++;
      _more = entries.length == size && _rows.length > before;
    } catch (_) {
      _failed = true;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 0,
        title: const ShopHeader('Almaz tarixçəsi'),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge(
              [widget.wallet, widget.deps.authRepository.changes]),
          builder: (context, _) {
            if (!_sameAccount) {
              return const Center(child: Text('Hesab və ya kurs dəyişib.'));
            }
            final today = BakuClock.now();
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: IziRefreshScrollView(
                  onRefresh: () => _load(refresh: true),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                      sliver: SliverList.builder(
                        itemCount: _rows.length + 2,
                        itemBuilder: (context, index) {
                          if (index == 0) return _BalanceCard(widget.wallet);
                          final i = index - 1;
                          if (i == _rows.length) return _footer(context);
                          final row = _rows[i];
                          return _Entry(
                            row,
                            today: today,
                            first: i == 0 || !row.sameDay(_rows[i - 1]),
                            last: i == _rows.length - 1 ||
                                !row.sameDay(_rows[i + 1]),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _footer(BuildContext context) {
    if (_loading) {
      if (_page == 0 && _rows.isNotEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 20),
        child: IziTransactionsSkeleton(rows: _rows.isEmpty ? 6 : 2),
      );
    }
    if (_failed || _rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 36, 16, 0),
        child: Column(children: [
          if (_failed)
            Icon(PhosphorIconsBold.cloudSlash,
                size: 48, color: context.palette.muted)
          else
            const AppSvgIcon(AppIconAssets.iziDailyChest, size: 64),
          const SizedBox(height: 12),
          Text(
              _failed
                  ? 'Əməliyyatlar yüklənmədi.'
                  : 'Hələ almaz əməliyyatın yoxdur.',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: context.palette.muted),
              textAlign: TextAlign.center),
          if (_failed)
            TextButton(onPressed: _load, child: const Text('Yenidən cəhd et')),
        ]),
      );
    }
    if (!_more) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TextButton.icon(
        onPressed: _load,
        icon: const Icon(PhosphorIconsBold.caretDown),
        label: const Text('Daha çox göstər'),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard(this.wallet);
  final WalletHistoryRepository wallet;

  @override
  Widget build(BuildContext context) => ShopBanner(
        title: 'Balansım',
        value: Row(mainAxisSize: MainAxisSize.min, children: [
          const RewardAnimation(RewardMotion.diamondWallet, size: 38),
          const SizedBox(width: 8),
          DiamondCount(wallet.state.balance,
              wallet: wallet,
              iconSize: 32,
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(color: Colors.white)),
        ]),
        action: TactileButton(
          label: 'Pulsuz qazan',
          icon: PhosphorIconsBold.gift,
          onPressed: () => Navigator.pop(context, true),
        ),
      );
}

class _Transaction {
  _Transaction(Map<String, dynamic> row)
      : reason = row['reason'],
        delta = jIntOrNull(row['delta']),
        balance = jIntOrNull(row['balanceAfter']),
        date = _bakuTime(row['createdAt']);

  final Object? reason;
  final int? delta;
  final int? balance;
  final DateTime? date;

  static DateTime? _bakuTime(Object? value) {
    final instant = jDate(value);
    return instant == null ? null : BakuClock.calendar(instant);
  }

  bool sameDay(_Transaction other) => DateUtils.isSameDay(date, other.date);
}

class _DayHeading extends StatelessWidget {
  const _DayHeading(this.date, this.today);
  final DateTime? date;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final d = date;
    final text = Theme.of(context).textTheme;
    final relative = DateUtils.isSameDay(d, today)
        ? 'Bu gün'
        : DateUtils.isSameDay(d, today.subtract(const Duration(days: 1)))
            ? 'Dünən'
            : null;
    final label = d == null
        ? 'Tarix göstərilməyib'
        : '${d.day} ${kAzMonthsGenitive[d.month - 1]}${d.year == today.year ? "" : " ${d.year}"}';
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Text(relative ?? label, style: text.sectionLabel),
            if (relative != null)
              Text(label,
                  style:
                      text.compactValue.copyWith(color: context.palette.muted)),
          ],
        ),
      ),
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry(this.row,
      {required this.first, required this.last, required this.today});
  final _Transaction row;
  final bool first, last;
  final DateTime today;

  static const _types = {
    'DEMO_PURCHASE': ('Demo alış', AppIconAssets.diamond),
    'IAP_PURCHASE': ('Almaz paketi', AppIconAssets.diamond),
    'AD_REWARD': ('Reklam mükafatı', AppIconAssets.starFilled),
    'REFERRAL': ('Dost dəvəti', AppIconAssets.navProfileActive),
    'DAILY_CHEST': ('Gündəlik sandıq', AppIconAssets.iziDailyChest),
    'GOAL_CHEST': ('Gündəlik hədəf', AppIconAssets.iziGoal),
    'TOPIC_CHEST': ('Mövzu sandığı', AppIconAssets.iziGoalChest),
    'SHOP_FREEZE': ('Seriya qoruması', AppIconAssets.shieldVerify),
    'SHOP_XP_BOOST': ('İkiqat XP', AppIconAssets.xpBolt),
    'SHOP_ROOM': ('İzinin evi', AppIconAssets.navHome),
    'SHOP_OUTFIT': ('İzi geyimi', AppIconAssets.iziStreakFox),
    'SHOP_HINT': ('İpucu', AppIconAssets.hintBulb),
    'STREAK_REPAIR': ('Seriyanın bərpası', AppIconAssets.streakFlame),
    'ENERGY_REFILL': ('Enerjinin bərpası', AppIconAssets.xpBolt),
    'EXAM_PURCHASE': ('Sınaq', AppIconAssets.quizTopic),
    'CUSTOM_PRACTICE': ('Fərdi məşq', AppIconAssets.nodeBook),
    'ADMIN_ADJUST': ('Balans düzəlişi', AppIconAssets.diamond),
    'REFUND': ('Geri qaytarılma', AppIconAssets.diamond),
    'PROMO_CODE': ('Promo kod', AppIconAssets.navChest),
  };

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (_, asset) = _type;
    final date = row.date;
    final edge = BorderSide(color: p.border, width: 2);
    const curve = Radius.circular(20);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (first) _DayHeading(date, today),
      Container(
        decoration: BoxDecoration(
          border: Border(
            top: first ? edge : BorderSide.none,
            bottom: last ? edge : BorderSide.none,
            left: edge,
            right: edge,
          ),
          borderRadius: BorderRadius.vertical(
            top: first ? curve : Radius.zero,
            bottom: last ? curve : Radius.zero,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(children: [
          if (!first)
            Divider(indent: 50, height: 2, thickness: 2, color: p.border),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: MergeSemantics(
                child: Row(children: [
              AppSvgIcon(asset, size: 38),
              const SizedBox(width: 12),
              Expanded(child: LayoutBuilder(builder: _details)),
            ])),
          ),
        ]),
      ),
    ]);
  }

  (String, String) get _type =>
      _types[row.reason] ?? ('Almaz əməliyyatı', AppIconAssets.diamond);

  Widget _details(BuildContext context, BoxConstraints constraints) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final (label, _) = _type;
    final delta = row.delta;
    final date = row.date;
    final caption = text.bodySmall?.copyWith(color: p.muted);
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.listTitle),
        if (date != null) ...[
          const SizedBox(height: 4),
          Text(
              '${date.hour.toString().padLeft(2, "0")}:${date.minute.toString().padLeft(2, "0")}',
              style: caption),
        ],
      ],
    );
    final stack =
        constraints.maxWidth < MediaQuery.textScalerOf(context).scale(202);
    final amounts = Column(
      crossAxisAlignment:
          stack ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      children: [
        if (delta != null)
          Text('${delta > 0 ? "+" : ""}$delta almaz',
              style: (stack ? text.compactValue : text.listTitle).copyWith(
                  color: delta > 0
                      ? p.success
                      : delta < 0
                          ? const Color(0xffff8181)
                          : p.ink)),
        if (row.balance != null) ...[
          const SizedBox(height: 4),
          Text('Qalıq · ${row.balance}', style: caption),
        ],
      ],
    );
    if (row.balance == null && delta == null) return details;
    if (stack) {
      return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [details, const SizedBox(height: 6), amounts]);
    }
    return Row(children: [
      Expanded(child: details),
      const SizedBox(width: 8),
      ConstrainedBox(
          constraints: BoxConstraints(maxWidth: constraints.maxWidth * .48),
          child: amounts),
    ]);
  }
}
