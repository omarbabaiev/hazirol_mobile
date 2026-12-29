import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/features/energy/energy_controller.dart';

String get energyAdUnit => switch (defaultTargetPlatform) {
      TargetPlatform.android =>
        const String.fromEnvironment('ADMOB_ENERGY_ANDROID'),
      TargetPlatform.iOS => const String.fromEnvironment('ADMOB_ENERGY_IOS'),
      _ => '',
    };

Future<bool> watchEnergyAd(
    String userId, String nonce, bool Function() active) async {
  if (energyAdUnit.isEmpty) return false;
  final consent = ConsentInformation.instance;
  final updated = Completer<void>();
  consent.requestConsentInfoUpdate(ConsentRequestParameters(),
      () => updated.complete(), (_) => updated.complete());
  await updated.future.timeout(const Duration(seconds: 15));
  if (!active()) return false;
  await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
  if (!await consent.canRequestAds()) throw StateError('Consent unavailable');
  await MobileAds.instance.initialize();
  if (!active()) return false;
  final loaded = Completer<RewardedAd>();
  await RewardedAd.load(
    adUnitId: energyAdUnit,
    request: const AdRequest(nonPersonalizedAds: true),
    rewardedAdLoadCallback: RewardedAdLoadCallback(
      onAdLoaded: (ad) {
        if (loaded.isCompleted) {
          ad.dispose();
        } else {
          loaded.complete(ad);
        }
      },
      onAdFailedToLoad: (e) {
        if (!loaded.isCompleted) loaded.completeError(e);
      },
    ),
  );
  final timeout = Timer(const Duration(seconds: 30), () {
    if (!loaded.isCompleted) loaded.completeError(TimeoutException('Ad load'));
  });
  final ad = await loaded.future.whenComplete(timeout.cancel);
  try {
    await ad.setServerSideOptions(
        ServerSideVerificationOptions(userId: userId, customData: nonce));
    if (!active()) return false;
    var earned = false;
    final closed = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (_) => closed.complete(earned),
      onAdFailedToShowFullScreenContent: (_, e) => closed.completeError(e),
    );
    await ad.show(onUserEarnedReward: (_, __) => earned = true);
    return await closed.future;
  } finally {
    await ad.dispose();
  }
}

// AdMob's signed callback may reach the server after the client closes the ad.
Future<bool> verifyEnergyAd(
    EnergyController energy, String nonce, bool Function() sameAccount) async {
  for (var attempt = 0; sameAccount(); attempt++) {
    try {
      return await energy.claimAdReward(nonce);
    } on ApiException catch (e) {
      if (e.code != 'AD_NOT_VERIFIED' || attempt >= 4) rethrow;
      await Future<void>.delayed(const Duration(seconds: 2));
    }
  }
  return false;
}

Future<bool> watchDemoEnergyAd(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Demo reklam'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.bolt_rounded, size: 72, color: Colors.amber),
          const Text('İzi ilə hər gün məşq et!'),
          const SizedBox(height: 20),
          TweenAnimationBuilder<double>(
            duration: const Duration(seconds: 3),
            tween: Tween(begin: 0, end: 1),
            builder: (_, value, __) => LinearProgressIndicator(value: value),
            onEnd: () {
              if (ctx.mounted && ModalRoute.isCurrentOf(ctx) == true) {
                Navigator.pop(ctx, true);
              }
            },
          ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Bağla'))
        ],
      ),
    ) ??
    false;
