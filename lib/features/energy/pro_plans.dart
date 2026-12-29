import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/network/json_read.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

Map<String, String> proProducts(Map<String, dynamic>? catalog, String store,
    {bool includeCurrent = false}) {
  final plans = <String, String>{};
  for (final plan in jList(catalog?['subscriptions'], (v) => v)) {
    final id = jStr(jMap(plan['storeProductIds'])?[store]);
    if (id == null || (!includeCurrent && jBool(plan['current']))) continue;
    if (plan['code'] == 'FULL_MONTHLY') plans[id] = 'Aylıq';
    if (plan['code'] == 'FULL_YEARLY') plans[id] = 'İllik';
  }
  return plans;
}

class ProPlans extends StatefulWidget {
  const ProPlans({super.key, required this.deps});
  final AppDependencies deps;
  @override
  State<ProPlans> createState() => _ProPlansState();
}

class _ProPlansState extends State<ProPlans> {
  late final userId = widget.deps.authRepository.currentUser?.id;
  final store =
      defaultTargetPlatform == TargetPlatform.iOS ? 'APPLE' : 'GOOGLE';
  Map<String, String> periods = {};
  List<ProductDetails> offers = [];
  bool loading = true;
  bool busy = false;
  String? message;
  bool get active =>
      mounted && widget.deps.authRepository.currentUser?.id == userId;

  @override
  void initState() {
    super.initState();
    widget.deps.proPurchases.addListener(_purchaseChanged);
    _load();
  }

  @override
  void dispose() {
    widget.deps.proPurchases.removeListener(_purchaseChanged);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final extras = widget.deps.extrasRepository;
      if (extras == null || userId == null) return;
      await widget.deps.proPurchases.retry();
      periods = proProducts(await extras.fetchStorefront(), store);
      if (!active ||
          periods.isEmpty ||
          !await InAppPurchase.instance.isAvailable() ||
          !active) {
        return;
      }
      final iap = InAppPurchase.instance;
      final results = await iap.queryProductDetails(periods.keys.toSet());
      offers = results.productDetails;
    } catch (_) {
      message = 'Planlar yüklənmədi.';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _failed() {
    if (mounted) {
      setState(() {
        busy = false;
        message = 'Alış təsdiqlənmədi. Alışları bərpa etməyə çalış.';
      });
    }
  }

  void _purchaseChanged() {
    if (!active) return;
    final coordinator = widget.deps.proPurchases;
    setState(() {
      busy = false;
      message = coordinator.message;
    });
    if (widget.deps.energy.state.unlimited &&
        ModalRoute.isCurrentOf(context) == true) {
      Navigator.pop(context, true);
    }
  }

  Future<void> _buy(ProductDetails? plan) async {
    if (!active || busy) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      if (plan == null) {
        await InAppPurchase.instance.restorePurchases();
        if (mounted) setState(() => busy = false);
      } else if (!await InAppPurchase.instance.buyNonConsumable(
          purchaseParam: PurchaseParam(productDetails: plan))) {
        _failed();
      }
    } catch (_) {
      _failed();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !busy,
        child: AlertDialog(
          scrollable: true,
          title: const Text('HazırOl PRO'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Limitsiz enerji ilə istədiyin qədər test həll et.'),
            const SizedBox(height: 16),
            if (loading || busy)
              const LinearProgressIndicator()
            else if (offers.isEmpty)
              const Text('Hazırda abunə planı əlçatan deyil.')
            else ...[
              for (final plan in offers)
                FilledButton(
                    onPressed: () => _buy(plan),
                    child: Text('${periods[plan.id]} · ${plan.price}')),
              const Text('Abunə ləğv edilənədək avtomatik yenilənir.'),
            ],
            if (message != null) Text(message!),
          ]),
          actions: [
            if (widget.deps.proPurchases.available)
              TextButton(
                  onPressed: busy ? null : () => _buy(null),
                  child: const Text('Alışları bərpa et')),
            TextButton(
                onPressed: busy ? null : () => Navigator.pop(context),
                child: const Text('Bağla')),
          ],
        ),
      );
}
