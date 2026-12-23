import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitness_app/services/iap_service.dart';
import 'package:fitness_app/services/revenuecat_service.dart';
import 'package:fitness_app/utils/report_error.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Manages premium subscription status.
/// Reads/writes isPremium in Firestore users/{uid}.
/// InAppPurchase success should call setPremiumStatus(true).
class SubscriptionProvider with ChangeNotifier {
  bool _isPremium = false;
  bool _isLifetime = false;
  bool _isLoading = true;
  String? _error;
  bool _isOfflineFallback = false;
  bool _isServerConfirmed = false;
  int _loadRequestId = 0;

  @visibleForTesting
  String? userIdOverrideForTesting;

  @visibleForTesting
  Future<Map<String, dynamic>?> Function(String uid)?
      remoteUserDocFetcherForTesting;

  /// Tests can force the Android "Google Play decides" mode on or off.
  @visibleForTesting
  bool? playIsSourceOfTruthForTesting;

  /// On Android, Pro and lifetime come only from Google Play purchases.
  /// The isPremium / isLifetime fields in Firestore are a record for other
  /// devices, never trusted here, so editing your own user document does
  /// not unlock anything.
  bool get _playIsSourceOfTruth =>
      playIsSourceOfTruthForTesting ?? (!kIsWeb && Platform.isAndroid);

  /// Product ids that grant lifetime access (one-time products).
  static const Set<String> lifetimeProductIds = {
    'premium_monthly',
    'premium_yearly',
  };

  /// Auto-renewing subscription (monthly and yearly base plans).
  static const String subscriptionProductId = 'gymbuddy_premium_monthly';

  IAPService? _iapService;
  IAPService get iapService => _iapService ??= IAPService();

  List<ProductDetails> _products = [];
  List<SubscriptionPlan> _plans = [];
  StreamSubscription<PurchaseDetails>? _purchaseSubscription;
  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<CustomerInfo>? _rcSubscription;

  /// Debug builds only: act as Pro to test Pro screens without buying.
  /// Always off in release and profile builds (kDebugMode is false there).
  bool _debugSimulatePro = false;
  static const String debugSimulateProKey = 'debug_simulate_pro';

  bool get debugSimulatePro => kDebugMode && _debugSimulatePro;

  bool get isPremium => _isPremium || debugSimulatePro;

  Future<void> setDebugSimulatePro(bool on) async {
    if (!kDebugMode) return;
    _debugSimulatePro = on;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(debugSimulateProKey, on);
    } catch (_) {}
  }

  Future<void> _loadDebugSimulatePro() async {
    if (!kDebugMode) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final on = prefs.getBool(debugSimulateProKey) ?? false;
      if (on != _debugSimulatePro) {
        _debugSimulatePro = on;
        notifyListeners();
      }
    } catch (_) {}
  }
  bool get isLifetime => _isLifetime;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isOfflineFallback => _isOfflineFallback;
  bool get isServerConfirmed => _isServerConfirmed;
  List<ProductDetails> get products => _products;
  List<SubscriptionPlan> get plans => _plans;

  /// Why [plans] is empty (none while plans exist).
  StoreProblem _plansProblem = StoreProblem.none;
  StoreProblem get plansProblem => _plansProblem;

  /// What the store actually returned, for debug builds and Crashlytics.
  String? _plansDebugDetail;
  String? get plansDebugDetail => _plansDebugDetail;

  /// Play base plans that came back but were not shown (unknown period).
  final List<String> _skippedBasePlans = [];

  /// Records why the paywall has no plans. Store setup problems (products
  /// missing, base plans not recognised) go to Crashlytics; being offline or
  /// on a phone without Play does not.
  void _notePlansResult(IAPService iap, [Object? error]) {
    if (_plans.isNotEmpty) {
      _plansProblem = StoreProblem.none;
      _plansDebugDetail = null;
      return;
    }
    if (error != null) {
      _plansProblem = StoreProblem.queryFailed;
    } else {
      _plansProblem = iap.problem == StoreProblem.none
          ? StoreProblem.productsNotFound // products came, none usable
          : iap.problem;
    }
    final ids = _products.map((p) => p.id).toSet();
    _plansDebugDetail = [
      if (error != null) 'Error: $error',
      if (iap.problemDetail != null) iap.problemDetail!,
      'Products from store: ${ids.isEmpty ? 'none' : ids.join(', ')}',
      if (_skippedBasePlans.isNotEmpty)
        'Base plans not shown: ${_skippedBasePlans.join(', ')}',
    ].join('\n');
    debugPrint('SubscriptionProvider: no plans. $_plansDebugDetail');
    if (_plansProblem == StoreProblem.productsNotFound) {
      reportError(StateError('Paywall has no plans. $_plansDebugDetail'));
    }
  }

  User? get _currentUser {
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }

  String? get currentUserId {
    if (userIdOverrideForTesting != null) {
      return userIdOverrideForTesting;
    }
    return _currentUser?.uid;
  }

  SubscriptionProvider({
    bool autoInitialize = true,
    IAPService? iapService,
  }) : _iapService = iapService {
    if (autoInitialize) {
      _init();
      _loadDebugSimulatePro();
    }
  }

  static const String _cachedSubscriptionPrefix = 'cached_subscription_state_';

  static String getCacheKey(String uid) => '$_cachedSubscriptionPrefix$uid';

  /// Persists the last confirmed subscription state to SharedPreferences
  Future<void> saveEntitlementsToCache(
    String uid, {
    required bool isPremium,
    required bool isLifetime,
    DateTime? expirationDate,
  }) async {
    if (uid.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = <String, dynamic>{
        'isPremium': isPremium,
        'isLifetime': isLifetime,
        'cachedAt': DateTime.now().toIso8601String(),
        if (expirationDate != null)
          'expirationDate': expirationDate.toIso8601String(),
      };
      await prefs.setString(getCacheKey(uid), jsonEncode(map));
    } catch (e) {
      debugPrint('SubscriptionProvider: Failed to cache entitlements: $e');
    }
  }

  /// Restores confirmed subscription state from local SharedPreferences
  Future<bool> restoreCachedEntitlements(String? uid) async {
    if (uid == null || uid.isEmpty) {
      _isPremium = false;
      _isLifetime = false;
      _isOfflineFallback = false;
      _isServerConfirmed = false;
      return false;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedJson = prefs.getString(getCacheKey(uid));
      if (cachedJson == null || cachedJson.trim().isEmpty) {
        return false;
      }

      final dynamic decoded = jsonDecode(cachedJson);
      if (decoded is Map<String, dynamic> || decoded is Map) {
        final map = Map<String, dynamic>.from(decoded);
        final cachedPremium = map['isPremium'] == true;
        final cachedLifetime = map['isLifetime'] == true;

        // Verify expiration if not a lifetime license
        if (cachedPremium && !cachedLifetime && map['expirationDate'] != null) {
          final exp = DateTime.tryParse(map['expirationDate'].toString());
          if (exp != null && DateTime.now().isAfter(exp)) {
            _isPremium = false;
            _isLifetime = false;
            _isOfflineFallback = false;
            return false;
          }
        }

        _isPremium = cachedPremium;
        _isLifetime = cachedLifetime;
        _isOfflineFallback = true;
        _isServerConfirmed = false;
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint(
          'SubscriptionProvider: Failed to restore cached entitlements: $e');
    }
    return false;
  }

  /// Clears cached subscription state for the specified user
  Future<void> clearCachedEntitlements(String? uid) async {
    if (uid == null || uid.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(getCacheKey(uid));
    } catch (e) {
      debugPrint(
          'SubscriptionProvider: Failed to clear cached entitlements: $e');
    }
  }

  // ---- Last answer from Google Play (written only from Play results) ----

  static String playEntitlementKey(String uid) => 'play_entitlement_$uid';

  Future<void> _savePlayEntitlement(String uid,
      {required bool premium, required bool lifetime}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        playEntitlementKey(uid),
        jsonEncode({
          'isPremium': premium,
          'isLifetime': lifetime,
          'checkedAt': DateTime.now().toIso8601String(),
        }),
      );
    } catch (e) {
      debugPrint('SubscriptionProvider: could not save Play entitlement: $e');
    }
  }

  Future<({bool premium, bool lifetime})?> _readPlayEntitlement(
      String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(playEntitlementKey(uid));
      if (raw == null || raw.isEmpty) return null;
      final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      return (
        premium: map['isPremium'] == true,
        lifetime: map['isLifetime'] == true,
      );
    } catch (_) {
      return null;
    }
  }

  /// Applies a fresh Google Play result: remembers it on this phone and,
  /// when it changed, records it in Firestore for other devices.
  Future<void> _applyPlayEntitlement(
      {required bool premium, required bool lifetime}) async {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) return;
    await _savePlayEntitlement(uid, premium: premium, lifetime: lifetime);
    final changed = premium != _isPremium || lifetime != _isLifetime;
    if (changed) {
      try {
        await setPremiumStatus(premium, isLifetime: lifetime);
      } catch (e) {
        // Offline: Firestore record updates next time; the phone is correct.
        debugPrint('SubscriptionProvider: Firestore record not updated: $e');
      }
    }
    _isPremium = premium;
    _isLifetime = lifetime;
    _isServerConfirmed = true;
    _isOfflineFallback = false;
    await saveEntitlementsToCache(uid, isPremium: premium, isLifetime: lifetime);
    notifyListeners();
  }

  Future<void> _init() async {
    final uid = currentUserId;
    if (uid != null && uid.isNotEmpty && !_playIsSourceOfTruth) {
      await restoreCachedEntitlements(uid);
    }
    await loadPremiumStatus();

    try {
      final iap = iapService;
      await iap.initialize();
      _products = iap.products;
      _updatePlans();
      _notePlansResult(iap);
      _purchaseSubscription =
          iap.purchaseStream.listen(_handlePurchaseUpdate);
    } catch (e) {
      debugPrint('SubscriptionProvider: IAP init error: $e');
      _notePlansResult(iapService, e);
    }

    try {
      final rc = RevenueCatService();
      _rcSubscription = rc.customerInfoStream.listen(_applyRevenueCatInfo);
      final latestRc = rc.latestCustomerInfo;
      if (latestRc != null) {
        await _applyRevenueCatInfo(latestRc);
      }
    } catch (e) {
      debugPrint('SubscriptionProvider: RevenueCat listener error: $e');
    }

    try {
      _authSubscription =
          FirebaseAuth.instance.authStateChanges().listen((User? user) async {
        unawaited(RevenueCatService().syncUser(user?.uid));
        if (user == null) {
          _isPremium = false;
          _isLifetime = false;
          _isServerConfirmed = false;
          _isOfflineFallback = false;
          notifyListeners();
        } else {
          await loadPremiumStatus();
          // New login on Android: ask Google Play straight away.
          if (_playIsSourceOfTruth) {
            try {
              await verifySubscriptionStatus();
            } catch (_) {}
          }
        }
      });
    } catch (_) {
      // Firebase not initialized in test environments
    }

    try {
      await verifySubscriptionStatus();
    } catch (e) {
      debugPrint('SubscriptionProvider: verifySubscriptionStatus error: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Load premium status from Firestore or fallback to cache on network failure
  Future<void> loadPremiumStatus() async {
    final requestId = ++_loadRequestId;
    _isLoading = true;
    _error = null;
    notifyListeners();

    final uid = currentUserId;

    if (uid == null || uid.isEmpty) {
      _isPremium = false;
      _isLifetime = false;
      _isServerConfirmed = false;
      _isOfflineFallback = false;
      _isLoading = false;
      _error = null;
      notifyListeners();
      return;
    }

    // Android: Google Play decides. Use the last Play answer stored on this
    // phone (none yet = free until verifySubscriptionStatus asks Play).
    if (_playIsSourceOfTruth) {
      final play = await _readPlayEntitlement(uid);
      if (requestId == _loadRequestId && currentUserId == uid) {
        _isPremium = play?.premium ?? false;
        _isLifetime = play?.lifetime ?? false;
        _isServerConfirmed = play != null;
        _isOfflineFallback = false;
        _error = null;
        _isLoading = false;
        notifyListeners();
      }
      return;
    }

    // Fast-path / offline availability: load from cache first
    await restoreCachedEntitlements(uid);

    try {
      Map<String, dynamic>? data;

      if (remoteUserDocFetcherForTesting != null) {
        data = await remoteUserDocFetcherForTesting!(uid);
      } else {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get();
        data = doc.data();
      }

      // If user switched or request is stale, abandon updating
      if (requestId != _loadRequestId || currentUserId != uid) {
        return;
      }

      final serverPremium = data?['isPremium'] == true;
      final serverLifetime = data?['isLifetime'] == true;
      DateTime? expirationDate;
      final expVal = data?['premiumExpiresAt'] ?? data?['expiresAt'];
      if (expVal != null) {
        if (expVal is Timestamp) {
          expirationDate = expVal.toDate();
        } else if (expVal is String) {
          expirationDate = DateTime.tryParse(expVal);
        }
      }

      // Check if authoritative expiration is past
      if (serverPremium && !serverLifetime && expirationDate != null) {
        if (DateTime.now().isAfter(expirationDate)) {
          _isPremium = false;
          _isLifetime = false;
          _isServerConfirmed = true;
          _isOfflineFallback = false;
          _error = null;
          await saveEntitlementsToCache(
            uid,
            isPremium: false,
            isLifetime: false,
            expirationDate: expirationDate,
          );
          return;
        }
      }

      _isPremium = serverPremium;
      _isLifetime = serverLifetime;
      _isServerConfirmed = true;
      _isOfflineFallback = false;
      _error = null;

      // Update cache with authoritative response
      await saveEntitlementsToCache(
        uid,
        isPremium: serverPremium,
        isLifetime: serverLifetime,
        expirationDate: expirationDate,
      );
    } catch (e) {
      // If user switched or request is stale
      if (requestId != _loadRequestId || currentUserId != uid) {
        return;
      }

      _error = e.toString();

      // If remote failed (offline / network error):
      // Do not treat failed network request as authoritative proof that subscription expired!
      // If we restored cached entitlements earlier, they are retained as offline fallback.
      if (!_isLifetime && !_isPremium) {
        await restoreCachedEntitlements(uid);
      }
    } finally {
      if (requestId == _loadRequestId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  void _handlePurchaseUpdate(PurchaseDetails purchase) async {
    if (_playIsSourceOfTruth &&
        (purchase.status == PurchaseStatus.purchased ||
            purchase.status == PurchaseStatus.restored)) {
      final isLifetimeProduct = lifetimeProductIds.contains(purchase.productID);
      if (isLifetimeProduct || purchase.productID == subscriptionProductId) {
        await _applyPlayEntitlement(
          premium: true,
          lifetime: isLifetimeProduct || _isLifetime,
        );
      }
      return;
    }
    if (purchase.status == PurchaseStatus.purchased ||
        purchase.status == PurchaseStatus.restored) {
      if (purchase.productID == 'premium_monthly' ||
          purchase.productID == 'premium_yearly') {
        await setPremiumStatus(true, isLifetime: true);
      } else if (purchase.productID == 'gymbuddy_premium_monthly') {
        await setPremiumStatus(true);
      }
    } else if (purchase.status == PurchaseStatus.error) {
      _error = purchase.error?.message;
      notifyListeners();
    }
  }

  Future<void> buyProduct(ProductDetails product) async {
    try {
      await iapService.buyProduct(product);
    } catch (e) {
      // If the store says the item is already owned, we should restore instead.
      final msg = e.toString().toLowerCase();
      if (msg.contains('already') && msg.contains('own')) {
        await restorePurchases();
      }
      rethrow;
    }
  }

  Future<void> _applyRevenueCatInfo(CustomerInfo info) async {
    final state = RevenueCatService.parseEntitlement(info);
    if (!state.isPro) return;
    final lifetime = state.isLifetime || _isLifetime;
    if (_playIsSourceOfTruth) {
      await _applyPlayEntitlement(premium: true, lifetime: lifetime);
    } else {
      await setPremiumStatus(true, isLifetime: lifetime);
    }
  }

  Future<void> restorePurchases() async {
    _isLoading = true;
    notifyListeners();
    try {
      final rcInfo = await RevenueCatService().restorePurchases();
      if (rcInfo != null) {
        await _applyRevenueCatInfo(rcInfo);
      }
      await iapService.restorePurchases();
      // purchase stream handler will set premium if entitlement exists
      await loadPremiumStatus();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Strictly verify subscription status on startup.
  /// On Android, this checks for expiration by querying past purchases.
  /// On iOS, it relies on the store's stream updates (or manual restore).
  Future<void> verifySubscriptionStatus() async {
    // If the user already has lifetime access written to their Firestore doc,
    // we bypass all active check updates and keep them premium forever.
    // (On Android lifetime is re-checked with Play too, so a faked
    // isLifetime in Firestore can't skip the check.)
    if (_isLifetime && !_playIsSourceOfTruth) {
      _isPremium = true;
      notifyListeners();
      return;
    }

    // 1. Android Strict Check
    if (defaultTargetPlatform == TargetPlatform.android) {
      final pastPurchases = await iapService.getAndroidPastPurchases();
      if (pastPurchases != null && _playIsSourceOfTruth) {
        final owned = pastPurchases.where((p) =>
            p.status == PurchaseStatus.purchased ||
            p.status == PurchaseStatus.restored);
        final ownsLifetime =
            owned.any((p) => lifetimeProductIds.contains(p.productID));
        final hasSubscription =
            owned.any((p) => p.productID == subscriptionProductId);
        await _applyPlayEntitlement(
          premium: ownsLifetime || hasSubscription,
          lifetime: ownsLifetime,
        );
        return;
      }
      if (pastPurchases == null && _playIsSourceOfTruth) {
        // Play couldn't answer: keep the last Play result on this phone.
        return;
      }
      if (pastPurchases != null) {
        // If they own legacy or lifetime one-time products, upgrade them to lifetime in Firestore.
        bool ownsLegacyOrLifetime = pastPurchases.any((purchase) =>
            (purchase.status == PurchaseStatus.purchased || purchase.status == PurchaseStatus.restored) &&
            (purchase.productID == 'premium_monthly' || purchase.productID == 'premium_yearly'));

        if (ownsLegacyOrLifetime) {
          await setPremiumStatus(true, isLifetime: true);
          return;
        }

        // Check if any purchase is active (purchased/restored) AND matches our IDs
        bool hasActiveSubscription = pastPurchases.any((purchase) =>
            (purchase.status == PurchaseStatus.purchased || purchase.status == PurchaseStatus.restored) &&
            (purchase.productID == 'gymbuddy_premium_monthly'));

        if (!hasActiveSubscription && _isPremium) {
          debugPrint('SubscriptionProvider: Expired subscription detected on Android. Downgrading.');
          await setPremiumStatus(false);
        } else if (hasActiveSubscription && !_isPremium) {
           debugPrint('SubscriptionProvider: Active subscription found on Android. Upgrading.');
           // We found a valid subscription!
           await setPremiumStatus(true);
        }
        return;
      }
    }

    // 2. iOS / Generic Fallback
    // We can't strict-check expiration easily on iOS without a backend or annoying the user with login prompts.
    // However, we call restorePurchases() if the user CLAIMS to be premium, to try and validate it.
    // If they are NOT premium, we don't bother (to avoid prompts).
    if (_isPremium) {
       try {
         await iapService.restorePurchases();
       } catch (e) {
         // Ignore errors here
       }
    }
  }

  /// Set premium status in Firestore (called after successful purchase)
  Future<void> setPremiumStatus(bool value, {bool isLifetime = false}) async {
    try {
      final user = _currentUser;
      final uid = currentUserId;
      if (uid == null || uid.isEmpty) return;

      final data = <String, dynamic>{
        'isPremium': value,
      };
      if (isLifetime) {
        data['isLifetime'] = true;
      }

      // Best-effort record for other devices. Firestore rules may refuse
      // client writes to Pro fields (they should come from server-side
      // purchase verification); that must never fail a purchase that the
      // store already confirmed, so the error is only logged.
      if (user != null) {
        try {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .set(data, SetOptions(merge: true));
        } catch (e) {
          debugPrint('SubscriptionProvider: Pro record not written: $e');
        }
      }

      _isPremium = value;
      if (isLifetime) {
        _isLifetime = true;
      } else if (!value) {
        _isLifetime = false;
      }
      _isServerConfirmed = true;
      _isOfflineFallback = false;
      _error = null;

      await saveEntitlementsToCache(
        uid,
        isPremium: value,
        isLifetime: _isLifetime,
      );

      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  /// Refresh premium status (e.g. after login or restore)
  Future<void> refresh() => loadPremiumStatus();

  void _updatePlans() {
    final List<SubscriptionPlan> newPlans = [];
    _skippedBasePlans.clear();

    for (var product in _products) {
      if (defaultTargetPlatform == TargetPlatform.android && product is GooglePlayProductDetails) {
        final index = product.subscriptionIndex;
        final offers = product.productDetails.subscriptionOfferDetails;
        if (index != null && offers != null && index < offers.length) {
          final offer = offers[index];
          // Match by billing period, not only by base plan id, so a base
          // plan named e.g. "monthly-plan" or "p1y" still shows up.
          final period = offer.pricingPhases.isEmpty
              ? ''
              : offer.pricingPhases.last.billingPeriod.toUpperCase();
          final isYearly = offer.basePlanId == 'yearly' ||
              period == 'P1Y' ||
              period == 'P12M';
          final isMonthly = !isYearly &&
              (offer.basePlanId == 'monthly' || period == 'P1M');

          if (!isMonthly && !isYearly) {
            final skipped = '${product.id}:${offer.basePlanId} ($period)';
            if (!_skippedBasePlans.contains(skipped)) _skippedBasePlans.add(skipped);
          }

          if (isMonthly || isYearly) {
            final pricingPhase = offer.pricingPhases.last;
            final price = pricingPhase.formattedPrice;
            final trialDays = freeTrialDaysFrom(offer.pricingPhases.map(
                (p) => (priceMicros: p.priceAmountMicros, period: p.billingPeriod)));

            final plan = SubscriptionPlan(
              id: '${product.id}:${offer.basePlanId}',
              title: isYearly ? 'Gym Buddy AI Premium Yearly' : 'Gym Buddy AI Premium Monthly',
              description: isYearly 
                  ? 'Best value! Auto-renews every year.' 
                  : 'Auto-renews every month.',
              price: price,
              isYearly: isYearly,
              productDetails: product,
              freeTrialDays: trialDays,
            );

            // Play lists every offer of a base plan as its own product
            // (the base offer plus, say, a free-trial offer the user is
            // eligible for). Show one card per base plan: a free trial wins,
            // otherwise the plain base offer.
            final existing = newPlans.indexWhere((p) => p.id == plan.id);
            if (existing == -1) {
              newPlans.add(plan);
            } else {
              final current = newPlans[existing];
              final newHasTrial = plan.hasFreeTrial && !current.hasFreeTrial;
              final newIsBase = !plan.hasFreeTrial &&
                  !current.hasFreeTrial &&
                  offer.offerId == null;
              if (newHasTrial || newIsBase) newPlans[existing] = plan;
            }
          }
        } else {
          // Fallback if no offer details (e.g. one-time product or legacy billing)
          final isLifetime = product.id == 'premium_yearly';
          newPlans.add(SubscriptionPlan(
            id: product.id,
            title: isLifetime ? 'Gym Buddy AI Premium Lifetime' : product.title.split('(')[0].trim(),
            description: isLifetime 
                ? 'One-time payment. Full lifetime access.' 
                : product.description,
            price: product.price,
            isYearly: false,
            isLifetime: isLifetime,
            productDetails: product,
          ));
        }
      } else {
        // iOS or non-Android fallback
        final isYearly = product.id.contains('yearly') && !product.id.contains('lifetime') && product.id != 'premium_yearly';
        final isLifetime = product.id.contains('lifetime') || product.id == 'premium_yearly';
        newPlans.add(SubscriptionPlan(
          id: product.id,
          title: isLifetime 
              ? 'Gym Buddy AI Premium Lifetime' 
              : (isYearly ? 'Gym Buddy AI Premium Yearly' : 'Gym Buddy AI Premium Monthly'),
          description: isLifetime 
              ? 'One-time payment. Full lifetime access.' 
              : (isYearly ? 'Best value! Auto-renews every year.' : 'Auto-renews every month.'),
          price: product.price,
          isYearly: isYearly,
          isLifetime: isLifetime,
          productDetails: product,
        ));
      }
    }
    
    // Sort plans: Monthly first (0), Yearly second (1), Lifetime at last (2)
    newPlans.sort((a, b) {
      int getRank(SubscriptionPlan plan) {
        if (plan.isLifetime ||
            plan.id.toLowerCase().contains('lifetime') ||
            plan.title.toLowerCase().contains('lifetime')) {
          return 2;
        }
        if (plan.isYearly ||
            plan.id.toLowerCase().contains('yearly') ||
            plan.title.toLowerCase().contains('yearly') ||
            plan.title.toLowerCase().contains('annual')) {
          return 1;
        }
        return 0; // monthly
      }

      return getRank(a).compareTo(getRank(b));
    });

    _plans = newPlans;
  }

  /// Loads the store plans again, e.g. after the paywall opened offline and
  /// showed no prices.
  Future<void> reloadPlans() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final iap = iapService;
      await iap.initialize();
      _products = iap.products;
      _updatePlans();
      _notePlansResult(iap);
      // If the first start failed, purchases were never being listened to.
      _purchaseSubscription ??= iap.purchaseStream.listen(_handlePurchaseUpdate);
    } catch (e) {
      debugPrint('SubscriptionProvider: reloadPlans error: $e');
      _notePlansResult(iapService, e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Length in days of a free first pricing phase (a free trial), or null.
  /// [phases] are the offer's pricing phases in order, as price in micros
  /// and an ISO-8601 billing period such as `P7D`, `P1W` or `P1M`.
  @visibleForTesting
  static int? freeTrialDaysFrom(
      Iterable<({int priceMicros, String period})> phases) {
    if (phases.isEmpty) return null;
    final first = phases.first;
    if (first.priceMicros != 0) return null;
    final days = isoPeriodToDays(first.period);
    return (days != null && days > 0) ? days : null;
  }

  /// `P7D` -> 7, `P1W` -> 7, `P1M` -> 30, `P1Y` -> 365. Null if unreadable.
  @visibleForTesting
  static int? isoPeriodToDays(String period) {
    final m = RegExp(r'^P(?:(\d+)Y)?(?:(\d+)M)?(?:(\d+)W)?(?:(\d+)D)?$')
        .firstMatch(period.trim().toUpperCase());
    if (m == null) return null;
    int part(int i) => int.tryParse(m.group(i) ?? '') ?? 0;
    final days = part(1) * 365 + part(2) * 30 + part(3) * 7 + part(4);
    return days == 0 ? null : days;
  }

  Future<void> buyPlan(SubscriptionPlan plan) async {
    try {
      final rc = RevenueCatService();
      if (rc.isConfigured) {
        final packages = await rc.getPackages();
        final targetType = plan.isLifetime
            ? PackageType.lifetime
            : (plan.isYearly ? PackageType.annual : PackageType.monthly);
        Package? matched;
        for (final pkg in packages) {
          if (pkg.packageType == targetType) {
            matched = pkg;
            break;
          }
        }
        if (matched != null) {
          final info = await rc.purchasePackage(matched);
          if (info != null) {
            await _applyRevenueCatInfo(info);
          }
          return;
        }
      }
      await iapService.buyProduct(plan.productDetails);
    } catch (e) {
      // If the store says the item is already owned, we should restore instead.
      final msg = e.toString().toLowerCase();
      if (msg.contains('already') && msg.contains('own')) {
        await restorePurchases();
      }
      rethrow;
    }
  }

  @override
  void dispose() {
    _purchaseSubscription?.cancel();
    _authSubscription?.cancel();
    _rcSubscription?.cancel();
    _iapService?.dispose();
    super.dispose();
  }
}

class SubscriptionPlan {
  final String id;
  final String title;
  final String description;
  final String price;
  final bool isYearly;
  final bool isLifetime;
  final ProductDetails productDetails;
  final String? offerToken;

  /// Free-trial length the store offers this user for the plan, if any.
  final int? freeTrialDays;

  SubscriptionPlan({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.isYearly,
    this.isLifetime = false,
    required this.productDetails,
    this.offerToken,
    this.freeTrialDays,
  });

  bool get isMonthly => !isYearly && !isLifetime;

  bool get hasFreeTrial => (freeTrialDays ?? 0) > 0;
}
