import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

/// Parsed entitlement state from RevenueCat [CustomerInfo].
class RevenueCatEntitlementState {
  const RevenueCatEntitlementState({
    required this.isPro,
    required this.isLifetime,
    this.activeProductId,
    this.expirationDate,
  });

  final bool isPro;
  final bool isLifetime;
  final String? activeProductId;
  final String? expirationDate;
}

/// Modern RevenueCat integration for Gym Buddy (`purchases_flutter`).
///
/// Handles SDK configuration, user identity sync (`logIn`/`logOut`),
/// `gym_buddy_pro` entitlement checking, `monthly`/`yearly`/`lifetime`
/// offerings, purchases, and restores for the custom Flutter paywall.
class RevenueCatService {
  RevenueCatService._internal();
  static final RevenueCatService _instance = RevenueCatService._internal();
  factory RevenueCatService() => _instance;

  /// RevenueCat entitlement identifier configured in the dashboard.
  static const String entitlementId = 'gym_buddy_pro';

  /// Expected package identifiers inside the default Offering.
  static const String packageMonthly = 'monthly';
  static const String packageYearly = 'yearly';
  static const String packageLifetime = 'lifetime';

  /// Production Google Play public API key for Gym Buddy.
  static const String androidApiKey = String.fromEnvironment(
    'REVENUECAT_ANDROID_API_KEY',
    defaultValue: 'goog_TRHdfJPCvpwHePyhGVBgdKsdIWh',
  );

  /// Fallback / Test Store key until an App Store (`appl_...`) key is added.
  static const String fallbackApiKey = String.fromEnvironment(
    'REVENUECAT_API_KEY',
    defaultValue: 'test_xYGEstHgObVMyghoblfenRLwysO',
  );

  /// Active RevenueCat public API key for the current platform.
  static String get apiKey {
    if (!kIsWeb && Platform.isAndroid) return androidApiKey;
    return fallbackApiKey;
  }

  bool _configured = false;
  bool get isConfigured => _configured;

  String? _currentAppUserId;

  final StreamController<CustomerInfo> _customerInfoController =
      StreamController<CustomerInfo>.broadcast();
  Stream<CustomerInfo> get customerInfoStream => _customerInfoController.stream;

  CustomerInfo? _latestCustomerInfo;
  CustomerInfo? get latestCustomerInfo => _latestCustomerInfo;

  /// Initializes the RevenueCat SDK once at app startup.
  Future<void> initialize({String? appUserId}) async {
    if (_configured) {
      if (appUserId != null && appUserId.isNotEmpty) {
        await syncUser(appUserId);
      }
      return;
    }

    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS && !Platform.isMacOS)) {
      return;
    }

    try {
      await Purchases.setLogLevel(kDebugMode ? LogLevel.debug : LogLevel.warn);

      final config = PurchasesConfiguration(apiKey);
      if (appUserId != null && appUserId.isNotEmpty) {
        config.appUserID = appUserId;
        _currentAppUserId = appUserId;
      }

      await Purchases.configure(config);
      _configured = true;

      Purchases.addCustomerInfoUpdateListener((info) {
        _latestCustomerInfo = info;
        if (!_customerInfoController.isClosed) {
          _customerInfoController.add(info);
        }
      });

      final info = await Purchases.getCustomerInfo();
      _latestCustomerInfo = info;
      if (!_customerInfoController.isClosed) {
        _customerInfoController.add(info);
      }
    } catch (e) {
      debugPrint('RevenueCatService.initialize skipped/failed: $e');
    }
  }

  /// Syncs Firebase Auth user ID with RevenueCat so entitlements follow the
  /// user across devices.
  Future<void> syncUser(String? uid) async {
    if (!_configured) return;
    final cleanUid = uid?.trim();
    try {
      if (cleanUid == null || cleanUid.isEmpty) {
        if (_currentAppUserId != null) {
          final isAnon = await Purchases.isAnonymous;
          if (!isAnon) {
            final info = await Purchases.logOut();
            _latestCustomerInfo = info;
            _customerInfoController.add(info);
          }
          _currentAppUserId = null;
        }
        return;
      }

      if (_currentAppUserId == cleanUid) return;
      final result = await Purchases.logIn(cleanUid);
      _currentAppUserId = cleanUid;
      _latestCustomerInfo = result.customerInfo;
      _customerInfoController.add(result.customerInfo);
    } catch (e) {
      debugPrint('RevenueCatService.syncUser error: $e');
    }
  }

  /// Extracts `gym_buddy_pro` and lifetime state from [CustomerInfo].
  static RevenueCatEntitlementState parseEntitlement(CustomerInfo info) {
    final ent = info.entitlements.all[entitlementId];
    if (ent == null || !ent.isActive) {
      return const RevenueCatEntitlementState(isPro: false, isLifetime: false);
    }
    final pid = ent.productIdentifier.toLowerCase();
    final isLifetime = ent.expirationDate == null ||
        pid.contains('lifetime') ||
        pid == 'premium_yearly' ||
        pid == 'premium_monthly';
    return RevenueCatEntitlementState(
      isPro: true,
      isLifetime: isLifetime,
      activeProductId: ent.productIdentifier,
      expirationDate: ent.expirationDate,
    );
  }

  /// Convenience check for whether [entitlementId] (`gym_buddy_pro`) is active.
  Future<bool> hasProEntitlement() async {
    final info = await getCustomerInfo();
    if (info == null) return false;
    return parseEntitlement(info).isPro;
  }

  /// Fetches the latest [CustomerInfo] from RevenueCat.
  Future<CustomerInfo?> getCustomerInfo() async {
    if (!_configured) return _latestCustomerInfo;
    try {
      final info = await Purchases.getCustomerInfo();
      _latestCustomerInfo = info;
      return info;
    } catch (e) {
      debugPrint('RevenueCatService.getCustomerInfo error: $e');
      return _latestCustomerInfo;
    }
  }

  /// Fetches current [Offerings] containing `monthly`, `yearly`, and
  /// `lifetime` packages.
  Future<Offerings?> getOfferings() async {
    if (!_configured) return null;
    try {
      return await Purchases.getOfferings();
    } catch (e) {
      debugPrint('RevenueCatService.getOfferings error: $e');
      return null;
    }
  }

  /// Returns `[monthly, yearly, lifetime]` packages from `offerings.current`
  /// when available, falling back to `availablePackages`.
  Future<List<Package>> getPackages() async {
    final offerings = await getOfferings();
    final current = offerings?.current;
    if (current == null) return const [];

    final ordered = <Package>[
      if (current.monthly != null) current.monthly!,
      if (current.annual != null) current.annual!,
      if (current.lifetime != null) current.lifetime!,
    ];
    if (ordered.isNotEmpty) return ordered;
    return current.availablePackages;
  }

  /// Purchases a RevenueCat [Package] using the modern `PurchaseParams` API.
  /// Returns `null` if the user cancelled; throws a readable message on error.
  Future<CustomerInfo?> purchasePackage(Package package) async {
    if (!_configured) {
      throw StateError('Store is still initializing. Please try again.');
    }
    try {
      final result = await Purchases.purchase(PurchaseParams.package(package));
      _latestCustomerInfo = result.customerInfo;
      _customerInfoController.add(result.customerInfo);
      return result.customerInfo;
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      if (code == PurchasesErrorCode.purchaseCancelledError) {
        return null; // User cancelled intentionally
      }
      if (code == PurchasesErrorCode.productAlreadyPurchasedError) {
        return await restorePurchases();
      }
      throw Exception(friendlyErrorMessage(code, e.message));
    }
  }

  /// Restores previous purchases from Google Play / App Store.
  Future<CustomerInfo?> restorePurchases() async {
    if (!_configured) return null;
    try {
      final info = await Purchases.restorePurchases();
      _latestCustomerInfo = info;
      _customerInfoController.add(info);
      return info;
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      throw Exception(friendlyErrorMessage(code, e.message));
    }
  }

  /// Maps RevenueCat [PurchasesErrorCode] into clear user-facing copy.
  static String friendlyErrorMessage(
    PurchasesErrorCode code,
    String? fallback,
  ) {
    switch (code) {
      case PurchasesErrorCode.networkError:
      case PurchasesErrorCode.offlineConnectionError:
        return 'No internet connection. Please check your network and try again.';
      case PurchasesErrorCode.purchaseNotAllowedError:
        return 'Purchases are not allowed on this device.';
      case PurchasesErrorCode.paymentPendingError:
        return 'Payment is pending approval. Access will unlock automatically once confirmed.';
      case PurchasesErrorCode.storeProblemError:
        return 'The store is temporarily unavailable. Please try again shortly.';
      default:
        return fallback ?? 'Purchase could not be completed. Please try again.';
    }
  }
}
