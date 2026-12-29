import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/network/json_read.dart';
import 'package:hazirol_mobile/data/api/api_energy_controller.dart';
import 'package:hazirol_mobile/data/api/api_reward_repository.dart';
import 'package:hazirol_mobile/features/energy/pro_plans.dart' show proProducts;
import 'package:in_app_purchase/in_app_purchase.dart';

/// Maps platform store product IDs from `GET /billing/store` `diamonds[]`
/// to their server offer code.
Map<String, String> diamondProducts(
    Map<String, dynamic>? catalog, String store) {
  final packs = <String, String>{};
  for (final item in jList(catalog?['diamonds'], (v) => v)) {
    final id = jStr(jMap(item['storeProductIds'])?[store]);
    if (id != null && id.isNotEmpty) {
      packs[id] = jStr(item['code']) ?? id;
    }
  }
  return packs;
}

/// Owns the store stream for the lifetime of the application, including when
/// the plans dialog is closed. Failed verification is never acknowledged.
class ProPurchaseCoordinator extends ChangeNotifier {
  ProPurchaseCoordinator(this.deps);
  final AppDependencies deps;
  final store =
      defaultTargetPlatform == TargetPlatform.iOS ? 'APPLE' : 'GOOGLE';
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  final List<(PurchaseDetails, String?)> _pending = [];
  Set<String> _products = {};
  Set<String> _diamondProductIds = {};
  bool _processing = false;
  bool _retryRequested = false;
  bool _disposed = false;
  bool available = false;
  String? message;
  String? lastError;
  String? lastVerifiedProductId;
  int lastVerifiedDiamonds = 0;
  int purchaseRevision = 0;

  void start() {
    if (deps.extrasRepository == null ||
        _subscription != null ||
        (defaultTargetPlatform != TargetPlatform.iOS &&
            defaultTargetPlatform != TargetPlatform.android)) {
      return;
    }
    _subscription = InAppPurchase.instance.purchaseStream.listen((updates) {
      for (final item in updates) {
        _pending.add((item, deps.authRepository.currentUser?.id));
      }
      unawaited(retry());
    }, onError: (Object _) {
      message = 'Alış yenilənmədi. Alışları bərpa etməyə çalış.';
      lastError = message;
      purchaseRevision++;
      _notify();
    });
    deps.authRepository.changes.addListener(_onAuthChanged);
    unawaited(retry());
  }

  void _onAuthChanged() => unawaited(retry());
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> retry() async {
    if (_disposed || deps.extrasRepository == null) return;
    if (_processing) {
      _retryRequested = true;
      return;
    }
    _processing = true;
    try {
      available = await InAppPurchase.instance.isAvailable();
      if (!available || _disposed) return;
      if (deps.authRepository.currentUser == null) return;
      final catalog = await deps.extrasRepository!.fetchStorefront();
      final subIds =
          proProducts(catalog, store, includeCurrent: true).keys.toSet();
      _diamondProductIds = diamondProducts(catalog, store).keys.toSet();
      _products = {...subIds, ..._diamondProductIds};
      // Keep unmatched events for a later catalog refresh; do not acknowledge
      // another product or a transaction belonging to a different account.
      for (final entry in List.of(_pending)) {
        final item = entry.$1;
        final userId = deps.authRepository.currentUser?.id;
        if (userId == null ||
            (entry.$2 != null && entry.$2 != userId) ||
            !_products.contains(item.productID)) {
          continue;
        }
        if (entry.$2 == null) {
          final index = _pending.indexOf(entry);
          if (index >= 0) _pending[index] = (item, userId);
        }
        if (item.status == PurchaseStatus.pending) {
          _pending.removeWhere((e) => identical(e.$1, item));
          message = 'Ödəniş təsdiq gözləyir.';
          lastError = null;
          purchaseRevision++;
          continue;
        }
        if (item.status == PurchaseStatus.error ||
            item.status == PurchaseStatus.canceled) {
          if (item.pendingCompletePurchase) {
            await InAppPurchase.instance.completePurchase(item);
          }
          _pending.removeWhere((e) => identical(e.$1, item));
          message =
              item.status == PurchaseStatus.error ? 'Ödəniş alınmadı.' : null;
          lastError = message;
          purchaseRevision++;
          continue;
        }
        final token = store == 'APPLE'
            ? item.purchaseID
            : item.verificationData.serverVerificationData;
        final isDiamondPack = _diamondProductIds.contains(item.productID);
        if (token == null || token.isEmpty) {
          message = 'Alış təsdiqlənmədi. Alışları bərpa etməyə çalış.';
          lastError = message;
          purchaseRevision++;
          continue;
        }
        int creditedDiamonds = 0;
        bool verified;
        if (isDiamondPack) {
          final result = await deps.extrasRepository!.verifyStorePurchase(
            store: store,
            productId: item.productID,
            token: token,
          );
          final d = jIntOrNull(result?['diamonds']);
          verified = d != null || jIntOrNull(result?['diamondBalance']) != null;
          creditedDiamonds = d ?? 0;
        } else {
          verified = await deps.extrasRepository!.verifyProPurchase(
              store: store, productId: item.productID, token: token);
        }
        if (!verified) {
          message = 'Alış təsdiqlənmədi. Alışları bərpa etməyə çalış.';
          lastError = message;
          purchaseRevision++;
          continue;
        }
        if (deps.authRepository.currentUser?.id != userId || _disposed) {
          continue;
        }
        if (item.pendingCompletePurchase) {
          await InAppPurchase.instance.completePurchase(item);
        }
        _pending.removeWhere((e) => identical(e.$1, item));
        if (isDiamondPack) {
          final rewards = deps.rewards;
          if (rewards is ApiRewardRepository) {
            await rewards.refreshDiamonds();
          }
          lastVerifiedProductId = item.productID;
          lastVerifiedDiamonds = creditedDiamonds;
          lastError = null;
          purchaseRevision++;
          message = creditedDiamonds > 0
              ? '+$creditedDiamonds almaz balansına əlavə olundu.'
              : 'Alış təsdiqləndi. Balans yenilənir.';
        } else {
          final energy = deps.energy;
          if (energy is ApiEnergyController) {
            await energy.refreshRemote(force: true);
          }
          lastError = null;
          purchaseRevision++;
          message = 'Alış təsdiqləndi. Enerji yenilənir.';
        }
      }
    } catch (_) {
      message = 'Alış təsdiqlənmədi. Alışları bərpa etməyə çalış.';
      lastError = message;
      purchaseRevision++;
    } finally {
      _processing = false;
      _notify();
      if (_retryRequested && !_disposed) {
        _retryRequested = false;
        unawaited(retry());
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    deps.authRepository.changes.removeListener(_onAuthChanged);
    _subscription?.cancel();
    super.dispose();
  }
}
