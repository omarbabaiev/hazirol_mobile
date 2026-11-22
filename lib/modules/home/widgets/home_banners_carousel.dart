import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/widgets/fade_image.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/data/models/mobile_models.dart';
import 'package:hazirol_mobile/modules/home/home_controller.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';

/// Horizontal carousel of `/mobile/home` banners; hidden when empty.
class HomeBannersCarousel extends StatefulWidget {
  const HomeBannersCarousel({super.key});

  static const height = 136.0;

  @override
  State<HomeBannersCarousel> createState() => _HomeBannersCarouselState();
}

class _HomeBannersCarouselState extends State<HomeBannersCarousel> {
  final _pageController = PageController();
  final _page = 0.obs;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<HomeController>();

    return Obx(() {
      final banners = controller.banners;
      if (banners.isEmpty) return const SizedBox.shrink();
      final current = _page.value.clamp(0, banners.length - 1);

      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Column(
          children: [
            SizedBox(
              height: HomeBannersCarousel.height,
              child: PageView.builder(
                controller: _pageController,
                itemCount: banners.length,
                onPageChanged: (i) => _page.value = i,
                itemBuilder: (context, i) => Padding(
                  padding: EdgeInsets.only(
                    right: i == banners.length - 1 ? 0 : AppSpacing.xs,
                  ),
                  child: _BannerCard(
                    banner: banners[i],
                    onTap: () {
                      HapticHelper.light();
                      controller.onBannerTap(banners[i]);
                    },
                  ),
                ),
              ),
            ),
            if (banners.length > 1) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < banners.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs / 2,
                      ),
                      width: i == current ? AppSpacing.md : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == current
                            ? AppColors.primary
                            : AppColors.primary.withValues(alpha: 0.25),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      );
    });
  }
}

class _BannerCard extends StatelessWidget {
  final AppBanner banner;
  final VoidCallback onTap;

  const _BannerCard({required this.banner, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final imageUrl = banner.imageUrl?.trim() ?? '';
    final hasImage = imageUrl.isNotEmpty;
    final hasLink = (banner.deepLink?.trim() ?? '').isNotEmpty;
    final body = banner.body?.trim() ?? '';

    final card = ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primaryDark, AppColors.darkBackground],
              ),
            ),
          ),
          if (hasImage)
            Image.network(
              imageUrl,
              fit: BoxFit.cover,
              cacheHeight: (HomeBannersCarousel.height *
                      MediaQuery.devicePixelRatioOf(context))
                  .round(),
              frameBuilder: fadeImageFrame,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          if (hasImage)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Colors.black.withValues(alpha: 0.6),
                    Colors.black.withValues(alpha: 0.05),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (banner.title.trim().isNotEmpty)
                        Text(
                          banner.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.darkText,
                                    height: 1.2,
                                  ),
                        ),
                      if (body.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.darkText
                                        .withValues(alpha: 0.8),
                                  ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (hasLink) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.darkText.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    child: const Icon(
                      AppIcons.chevronRight,
                      color: AppColors.darkText,
                      size: 20,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    if (!hasLink) return card;
    return ScalePress(onTap: onTap, child: card);
  }
}
