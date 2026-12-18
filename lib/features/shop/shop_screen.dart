import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_refresh_scroll_view.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final rewards = AppScope.of(context).rewards;
    final text = Theme.of(context).textTheme;
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        title: const FittedBox(child: Text('Mağaza')),
        centerTitle: true,
        actions: [
          Padding(
              padding: const EdgeInsets.only(right: 12),
              child: ListenableBuilder(
                  listenable: rewards,
                  builder: (_, child) => TextButton.icon(
                        style: TextButton.styleFrom(
                            backgroundColor: p.questionBackground,
                            foregroundColor: p.questionInk),
                        icon: const Icon(Icons.monetization_on_rounded,
                            color: AppColors.streak),
                        label: Text('${rewards.state.balance}'),
                        onPressed: () => _details(
                          context,
                          title: '${rewards.state.balance} coin',
                          art: const RewardAnimation(RewardMotion.coinWallet,
                              size: 104),
                          description:
                              'Gündəlik sandığı açanda ${rewards.amount(null)} coin qazanırsan. Qırılan seriyanı bərpa etmək üçün ${rewards.repairCost} coin lazımdır.',
                        ),
                      ))),
        ],
        bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1.5),
            child: Divider(height: 1.5, thickness: 1.5, color: p.border)),
      ),
      body: SafeArea(
          child: Center(
              child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: IziRefreshScrollView.single(
          onRefresh: rewards.refreshCoins,
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const _PlusBanner(),
            const SizedBox(height: 28),
            Row(children: [
              Expanded(child: Text('İnventar', style: text.headlineSmall)),
              Text('Tezliklə',
                  style: text.labelLarge?.copyWith(color: p.muted)),
            ]),
            const SizedBox(height: 14),
            SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (final item in _Boost.values) _BoostCard(item),
                ])),
            const SizedBox(height: 24),
            Text('Gündəlik mükafat', style: text.headlineSmall),
            const SizedBox(height: 12),
            ListenableBuilder(
                listenable: rewards,
                builder: (_, child) {
                  final claimed = rewards.state.dailyClaimed;
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: p.border, width: 2)),
                    child: Row(children: [
                      const AppSvgIcon(AppIconAssets.iziDailyChest, size: 60),
                      const SizedBox(width: 14),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(
                                claimed
                                    ? 'Bugünkü sandığı açdın!'
                                    : '+${rewards.amount(null)} coin',
                                style: text.titleMedium),
                            const SizedBox(height: 4),
                            Text(
                                claimed
                                    ? 'Sabah yeni sandıq gələcək.'
                                    : 'Sandığı “Tapşırıqlar” bölməsində aç.',
                                style: text.bodyMedium),
                          ])),
                      if (claimed)
                        const AppSvgIcon(AppIconAssets.statusCorrect, size: 24),
                    ]),
                  );
                }),
          ]),
        ),
      ))),
    );
  }
}

class _PlusBanner extends StatelessWidget {
  const _PlusBanner();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xff067e83),
                Color(0xff243b91),
                Color(0xff632797)
              ])),
      child: Stack(children: [
        const Positioned(
            top: 14,
            right: 15,
            child: Icon(Icons.auto_awesome_rounded,
                color: Color(0x99ffffff), size: 24)),
        const Positioned(
            top: 88,
            right: 116,
            child:
                Icon(Icons.star_rounded, color: Color(0x66ffffff), size: 16)),
        Padding(
            padding: const EdgeInsets.all(18),
            child: Column(children: [
              Row(children: [
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              gradient: const LinearGradient(colors: [
                                Color(0xff77efca),
                                Color(0xff95dcff)
                              ])),
                          child: Text('İZİ PLUS',
                              style: text.titleLarge?.copyWith(
                                  fontStyle: FontStyle.italic,
                                  color: const Color(0xff172056),
                                  fontWeight: FontWeight.w900))),
                      const SizedBox(height: 12),
                      Text('Limitsiz məşq və əlavə izahlar',
                          style: text.titleLarge
                              ?.copyWith(color: Colors.white, height: 1.2)),
                    ])),
                const SizedBox(width: 8),
                Image.asset('assets/images/mascot_fox_celebrate.png',
                    width: MediaQuery.sizeOf(context).width < 350 ? 88 : 116,
                    height: 122),
              ]),
              const SizedBox(height: 14),
              TactileButton(
                  label: 'Üstünlüklərə bax',
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xff172056),
                  shadowColor: const Color(0xffcbc5ef),
                  onPressed: () => _details(context,
                      title: 'İZİ Plus',
                      art: const AppSvgIcon(AppIconAssets.crown, size: 90),
                      description:
                          'İstədiyin qədər test həll et və çətin sualların izahlarına bax. Abunəlik tezliklə əlçatan olacaq.')),
            ])),
      ]),
    );
  }
}

enum _Boost {
  shield('Seriya qoruması', 'Bir gün məşqi buraxsan da, seriyanı qoruyur.',
      AppColors.info, AppIconAssets.shieldVerify),
  time(
      'Əlavə vaxt',
      'Vaxtlı testdə cavablarını yoxlamaq üçün əlavə vaxt verir.',
      AppColors.premium,
      null),
  hint('İpucu', 'Çətin sualda həllə haradan başlamağı göstərir.',
      AppColors.primary, AppIconAssets.hintBulb);

  const _Boost(this.title, this.description, this.color, this.asset);
  final String title;
  final String description;
  final Color color;
  final String? asset;

  Widget get art => asset == null
      ? Icon(Icons.more_time_rounded, size: 66, color: color)
      : AppSvgIcon(asset!, size: 66);
}

class _BoostCard extends StatelessWidget {
  const _BoostCard(this.item);
  final _Boost item;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final radius = BorderRadius.circular(20);
    return Container(
      width: 148,
      margin: const EdgeInsets.only(right: 12, bottom: 5),
      decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [BoxShadow(color: p.border, offset: const Offset(0, 4))]),
      child: Material(
        shape: RoundedRectangleBorder(
            borderRadius: radius, side: BorderSide(width: 2, color: p.border)),
        color: p.canvas,
        child: InkWell(
          borderRadius: radius,
          onTap: () => _details(context,
              title: item.title,
              art: item.art,
              description: '${item.description}\n\nTezliklə mağazada.'),
          child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
              child: Column(children: [
                CircleAvatar(
                    backgroundColor: item.color.withValues(alpha: .14),
                    radius: 42,
                    child: item.art),
                const SizedBox(height: 12),
                FittedBox(
                    child: Text(item.title,
                        style: Theme.of(context).textTheme.titleMedium)),
              ])),
        ),
      ),
    );
  }
}

void _details(BuildContext context,
    {required String title, required Widget art, required String description}) {
  showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
          child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                art,
                const SizedBox(height: 14),
                Text(title, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 10),
                Text(description,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: 22),
                TactileButton(
                    label: 'Bağla', onPressed: () => Navigator.pop(context)),
              ]))));
}
