import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/core/utils/whatsapp_payment.dart';
import 'package:hazirol_mobile/data/models/billing_models.dart';
import 'package:hazirol_mobile/data/models/catalog_models.dart';
import 'package:hazirol_mobile/data/models/entitlement_models.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/catalog_service.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';

/// Opens WhatsApp checkout until App Store / Play Billing is integrated.
Future<void> openWhatsAppCheckout({
  required String productLabel,
  String? priceLabel,
}) {
  return WhatsAppPayment.openPurchase(
    productLabel: productLabel,
    priceLabel: priceLabel,
  );
}

String productLabel(String code) {
  final key = 'product_$code';
  final tr = key.tr;
  return tr == key ? code : tr;
}

class StoreController extends GetxController {
  final SubscriptionService _subscription = Get.find<SubscriptionService>();
  final AuthService _auth = Get.find<AuthService>();

  final billingPeriod = BillingPeriod.yearly.obs;
  final subjects = <CatalogSubject>[].obs;
  final selectedSubjectId = RxnString();
  final loadError = false.obs;

  final promoCodeController = TextEditingController();
  final quoteProductCode = RxnString();
  final quote = Rxn<PromoQuote>();
  final isQuoting = false.obs;

  SubjectId? _requestedSubject;

  bool get hasAccount => _auth.hasAccount;

  Rxn<Storefront> get storefront => _subscription.storefront;

  RxBool get isLoading => _subscription.isStoreLoading;

  SubscriptionPlan get currentPlan => _subscription.plan;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map && args['subject'] is String) {
      _requestedSubject = SubjectIdX.tryParse(args['subject'] as String);
    }
    load();
  }

  @override
  void onClose() {
    promoCodeController.dispose();
    super.onClose();
  }

  Future<void> load({bool force = false}) async {
    if (!hasAccount) return;
    loadError.value = false;
    try {
      await Future.wait([
        _subscription.loadStore(force: force),
        _subscription.syncRemote(),
        _loadSubjects(),
      ]);
    } on ApiException {
      loadError.value = storefront.value == null;
    } catch (_) {
      loadError.value = storefront.value == null;
    }
  }

  Future<void> _loadSubjects() async {
    if (!Get.isRegistered<CatalogService>()) return;
    final list = await Get.find<CatalogService>().loadSubjects();
    subjects.assignAll(list);
    if (list.isEmpty) return;
    String? initial = _subscription.planSubjectId;
    if (_requestedSubject != null) {
      for (final s in list) {
        if (SubjectIdX.fromCode(s.code) == _requestedSubject) initial = s.id;
      }
    }
    selectedSubjectId.value =
        list.any((s) => s.id == initial) ? initial : list.first.id;
  }

  void setBilling(BillingPeriod period) {
    billingPeriod.value = period;
  }

  void selectSubject(String id) {
    selectedSubjectId.value = id;
  }

  SubscriptionOffer? offerFor(PlanTier tier) {
    final period = billingPeriod.value.api;
    for (final o in storefront.value?.subscriptions ?? const []) {
      if (o.tier == tier && o.period == period) return o;
    }
    return null;
  }

  Future<void> buy(SubscriptionOffer offer) {
    final subject = offer.tier == PlanTier.singleSubject
        ? subjects.firstWhereOrNull((s) => s.id == selectedSubjectId.value)
        : null;
    return openWhatsAppCheckout(
      productLabel: subject == null
          ? productLabel(offer.code)
          : '${productLabel(offer.code)} — ${subject.name}',
      priceLabel: priceLabel(offer),
    );
  }

  Future<void> buyItem(ItemOffer offer) => openWhatsAppCheckout(
        productLabel: productLabel(offer.code),
        priceLabel: formatAzn(offer.price, currency: currency),
      );

  String get currency => storefront.value?.currency ?? 'AZN';

  String priceLabel(SubscriptionOffer offer) {
    final finalPrice = _subscription.discountedPrice(offer.price);
    final suffix = offer.isYearly ? 'store_per_year'.tr : 'store_per_month'.tr;
    return '${formatAzn(finalPrice, currency: currency)}$suffix';
  }

  String? monthlyEquivalentLabel(SubscriptionOffer offer) {
    final eq = offer.monthlyEquivalent;
    if (!offer.isYearly || eq == null) return null;
    return 'store_monthly_equiv'.trParams({
      'price': formatAzn(_subscription.discountedPrice(eq), currency: currency),
    });
  }

  /// Every server-advertised product can be quoted for an eligible promo.
  List<String> get quotableProducts {
    final store = storefront.value;
    if (store == null) return const [];
    return {
      for (final o in store.subscriptions) o.code,
      for (final o in store.mocks) o.code,
      for (final o in store.packages) o.code,
    }.where((code) => code.isNotEmpty).toList();
  }

  String? get selectedQuoteProduct {
    final products = quotableProducts;
    final selected = quoteProductCode.value;
    if (selected != null && products.contains(selected)) return selected;
    return products.isEmpty ? null : products.first;
  }

  void selectQuoteProduct(String? code) {
    quoteProductCode.value = code;
    quote.value = null;
  }

  Future<void> checkPromo() async {
    final code = promoCodeController.text.trim().toUpperCase();
    final product = selectedQuoteProduct;
    if (code.isEmpty) {
      SnackbarHelper.showError('promo_error_empty'.tr);
      return;
    }
    if (product == null) return;
    isQuoting.value = true;
    try {
      quote.value = await _subscription.quotePromo(
        code: code,
        productCode: product,
      );
    } on ApiException catch (e) {
      quote.value = null;
      SnackbarHelper.showError(
        e.message.isNotEmpty ? e.message : 'promo_error_invalid'.tr,
      );
    } catch (_) {
      quote.value = null;
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isQuoting.value = false;
    }
  }

  String quoteRejectionLabel(PromoQuote q) {
    final reason = q.rejection;
    if (reason == null) return 'promo_error_invalid'.tr;
    final key = 'promo_rejection_$reason';
    final tr = key.tr;
    return tr == key ? 'promo_error_invalid'.tr : tr;
  }
}
