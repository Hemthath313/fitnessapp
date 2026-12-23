import 'package:fitness_app/services/revenuecat_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

CustomerInfo _customerInfo({
  required bool active,
  required String productId,
  String? expirationDate,
}) {
  final entitlements = active
      ? {
          'gym_buddy_pro': EntitlementInfo(
            'gym_buddy_pro',
            true,
            expirationDate == null ? false : true,
            '2026-12-23T00:00:00Z',
            '2026-12-23T00:00:00Z',
            productId,
            false,
            expirationDate: expirationDate,
          ),
        }
      : <String, EntitlementInfo>{};

  return CustomerInfo(
    EntitlementInfos(entitlements, entitlements),
    const {},
    const [],
    const [],
    const [],
    '2026-12-23T00:00:00Z',
    'user_123',
    const {},
    '2026-12-23T00:00:00Z',
  );
}

void main() {
  group('RevenueCatService', () {
    test('uses configured API key, entitlement ID, and package constants', () {
      expect(RevenueCatService.entitlementId, 'gym_buddy_pro');
      expect(
        RevenueCatService.androidApiKey,
        'goog_TRHdfJPCvpwHePyhGVBgdKsdIWh',
      );
      expect(
        RevenueCatService.fallbackApiKey,
        'test_xYGEstHgObVMyghoblfenRLwysO',
      );
      expect(RevenueCatService.packageMonthly, 'monthly');
      expect(RevenueCatService.packageYearly, 'yearly');
      expect(RevenueCatService.packageLifetime, 'lifetime');
    });

    test('parseEntitlement handles monthly, yearly, lifetime, and free states',
        () {
      final free = RevenueCatService.parseEntitlement(
        _customerInfo(active: false, productId: ''),
      );
      expect(free.isPro, isFalse);
      expect(free.isLifetime, isFalse);

      final monthly = RevenueCatService.parseEntitlement(
        _customerInfo(
          active: true,
          productId: 'monthly',
          expirationDate: '2027-01-23T00:00:00Z',
        ),
      );
      expect(monthly.isPro, isTrue);
      expect(monthly.isLifetime, isFalse);

      final lifetime = RevenueCatService.parseEntitlement(
        _customerInfo(
          active: true,
          productId: 'lifetime',
          expirationDate: null,
        ),
      );
      expect(lifetime.isPro, isTrue);
      expect(lifetime.isLifetime, isTrue);
    });

    test('friendlyErrorMessage maps common RevenueCat error codes', () {
      expect(
        RevenueCatService.friendlyErrorMessage(
          PurchasesErrorCode.networkError,
          null,
        ),
        contains('No internet connection'),
      );
      expect(
        RevenueCatService.friendlyErrorMessage(
          PurchasesErrorCode.paymentPendingError,
          null,
        ),
        contains('pending approval'),
      );
    });
  });
}
