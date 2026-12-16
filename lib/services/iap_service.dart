import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:flutter/services.dart';

/// Why the store returned no products (shown on the paywall, logged).
enum StoreProblem {
  none,

  /// No billing on this device (no Play Store / not signed in to it).
  storeUnavailable,

  /// The store answered with an error (offline, billing service down).
  queryFailed,

  /// The store answered, but none of our product ids exist / are active for
  /// this app + account (Play Console setup, or a build not from Play).
  productsNotFound,
}

class IAPService {
  final InAppPurchase _iap = InAppPurchase.instance;
  late StreamSubscription<List<PurchaseDetails>> _subscription;
  
  final _purchaseController = StreamController<PurchaseDetails>.broadcast();
  Stream<PurchaseDetails> get purchaseStream => _purchaseController.stream;

  final List<String> _productIds = [
    'gymbuddy_premium_monthly',
    'premium_yearly',
  ];
  List<ProductDetails> _products = [];
  List<ProductDetails> get products => _products;

  bool _isAvailable = false;
  bool get isAvailable => _isAvailable;

  IAPService() {
    final purchaseUpdated = _iap.purchaseStream;
    _subscription = purchaseUpdated.listen(
      _onPurchaseUpdate,
      onDone: () => _subscription.cancel(),
      onError: (error) => debugPrint('IAP Error: $error'),
    );
  }

  StoreProblem _problem = StoreProblem.none;
  StoreProblem get problem => _problem;

  /// Technical detail for logs / debug builds (never shown in release).
  String? _problemDetail;
  String? get problemDetail => _problemDetail;

  Future<void> initialize() async {
    _problem = StoreProblem.none;
    _problemDetail = null;
    _isAvailable = await _iap.isAvailable();
    if (_isAvailable) {
      await _loadProducts();
    } else {
      _problem = StoreProblem.storeUnavailable;
      _problemDetail = 'isAvailable() == false (no Play Store / billing on this device)';
    }
  }

  Future<void> _loadProducts() async {
    final response = await _iap.queryProductDetails(_productIds.toSet());
    if (response.error != null) {
      _problem = StoreProblem.queryFailed;
      _problemDetail =
          '${response.error!.code}: ${response.error!.message} ${response.error!.details ?? ''}'.trim();
      debugPrint('Error loading products: $_problemDetail');
      return;
    }
    _products = response.productDetails;
    if (response.notFoundIDs.isNotEmpty) {
      _problemDetail = 'Not found in store: ${response.notFoundIDs.join(', ')}';
      debugPrint('IAPService: $_problemDetail');
    }
    if (_products.isEmpty) _problem = StoreProblem.productsNotFound;
  }

  Future<void> buyProduct(ProductDetails product) async {
    final purchaseParam = PurchaseParam(productDetails: product);
    try {
      // Subscriptions + non-consumables use buyNonConsumable in this plugin.
      if (product.id.contains('monthly') || 
          product.id.contains('yearly') || 
          product.id.contains('gymbuddy')) {
        await _iap.buyNonConsumable(purchaseParam: purchaseParam);
      } else {
        await _iap.buyConsumable(purchaseParam: purchaseParam);
      }
    } on PlatformException catch (e) {
      // Android commonly throws item_already_owned for already-owned purchases.
      // In that case, trigger a restore to re-attach entitlement to current Firebase uid.
      final code = e.code.toLowerCase();
      final msg = (e.message ?? '').toLowerCase();
      if (code.contains('already') || msg.contains('already') && msg.contains('own')) {
        await restorePurchases();
      }
      rethrow;
    }
  }

  Future<void> restorePurchases() async {
    await _iap.restorePurchases();
  }

  /// Android-specific: Check past purchases synchronously to detect expiration.
  Future<List<PurchaseDetails>?> getAndroidPastPurchases() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      // Accessing the Android-specific platform addition
      // Note: This requires the platform interface to match. 
      // If 'InAppPurchaseAndroidPlatformAddition' is not found, ensuring imports.
      try {
         final addition = _iap.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
         final response = await addition.queryPastPurchases();
         // An error (billing service disconnected, no Play account, offline)
         // comes back with an empty list. That is "unknown", not "expired":
         // return null so a paying user is never downgraded by mistake.
         if (response.error != null) {
           debugPrint('IAPService: past purchases unavailable: ${response.error}');
           return null;
         }
         return response.pastPurchases;
      } catch (e) {
        debugPrint('Error querying Android past purchases: $e');
        return null;
      }
    }
    return null;
  }

  void _onPurchaseUpdate(List<PurchaseDetails> purchaseDetailsList) {
    debugPrint('IAPService: Received ${purchaseDetailsList.length} purchase updates.');
    for (var purchase in purchaseDetailsList) {
      debugPrint('IAPService: Processing purchase - ID: ${purchase.productID}, Status: ${purchase.status}, PendingComplete: ${purchase.pendingCompletePurchase}');
      _purchaseController.add(purchase);
      if (purchase.pendingCompletePurchase) {
        debugPrint('IAPService: Completing purchase for ID: ${purchase.productID}');
        _iap.completePurchase(purchase);
      }
    }
  }

  void dispose() {
    _subscription.cancel();
    _purchaseController.close();
  }
}
