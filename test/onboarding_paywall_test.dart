import 'package:fitness_app/presentation/in_app_purchases/onboarding_paywall.dart';
import 'package:fitness_app/presentation/in_app_purchases/premimum_screen.dart';
import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:fitness_app/utils/managers/string_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeProductDetails extends ProductDetails {
  _FakeProductDetails({
    required super.id,
    required super.price,
    required super.rawPrice,
  }) : super(title: id, description: '', currencyCode: 'USD', currencySymbol: r'$');
}

class _FakeSub extends SubscriptionProvider {
  _FakeSub({this.mockPlans = const [], bool premium = false, this.loading = false})
      : _premium = premium,
        super(autoInitialize: false);

  final List<SubscriptionPlan> mockPlans;
  bool _premium;
  final bool loading;

  void becomePremium() {
    _premium = true;
    notifyListeners();
  }

  @override
  bool get isPremium => _premium;
  @override
  bool get isLoading => loading;
  @override
  String? get error => null;
  @override
  List<SubscriptionPlan> get plans => mockPlans;
  @override
  Future<void> restorePurchases() async {}
  @override
  Future<void> reloadPlans() async {}
}

SubscriptionPlan _plan(String id, double raw, String price,
        {bool yearly = false, bool lifetime = false, int? trial}) =>
    SubscriptionPlan(
      id: id,
      title: id,
      description: '',
      price: price,
      isYearly: yearly,
      isLifetime: lifetime,
      freeTrialDays: trial,
      productDetails: _FakeProductDetails(id: id, price: price, rawPrice: raw),
    );

final _monthly = _plan('sub:monthly', 9.99, r'$9.99');
final _yearly = _plan('sub:yearly', 59.99, r'$59.99', yearly: true);
final _yearlyTrial = _plan('sub:yearly', 59.99, r'$59.99', yearly: true, trial: 7);

const _args = OnboardingPaywallArgs(
  goal: StringsManager.lose,
  calories: 1987,
  buildWorkout: false,
);

Widget _wrap(SubscriptionProvider sub, Widget child) =>
    ChangeNotifierProvider<SubscriptionProvider>.value(
      value: sub,
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, __) => MaterialApp(home: child),
      ),
    );

void _viewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(375, 812);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('free trial parsing', () {
    test('ISO periods convert to days', () {
      expect(SubscriptionProvider.isoPeriodToDays('P7D'), 7);
      expect(SubscriptionProvider.isoPeriodToDays('P1W'), 7);
      expect(SubscriptionProvider.isoPeriodToDays('P3D'), 3);
      expect(SubscriptionProvider.isoPeriodToDays('P1M'), 30);
      expect(SubscriptionProvider.isoPeriodToDays('P1Y'), 365);
      expect(SubscriptionProvider.isoPeriodToDays(''), isNull);
      expect(SubscriptionProvider.isoPeriodToDays('7 days'), isNull);
    });

    test('only a free first phase counts as a trial', () {
      expect(
        SubscriptionProvider.freeTrialDaysFrom([
          (priceMicros: 0, period: 'P7D'),
          (priceMicros: 59990000, period: 'P1Y'),
        ]),
        7,
      );
      expect(
        SubscriptionProvider.freeTrialDaysFrom([
          (priceMicros: 59990000, period: 'P1Y'),
        ]),
        isNull,
      );
      expect(
        SubscriptionProvider.freeTrialDaysFrom(
            const <({int priceMicros, String period})>[]),
        isNull,
      );
    });
  });

  group('OnboardingPaywall.shouldShow', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('free user with plans sees it once', () async {
      expect(
        await OnboardingPaywall.shouldShow(isPremium: false, uid: 'u1', hasPlans: true),
        isTrue,
      );
      await OnboardingPaywall.markSeen('u1');
      expect(
        await OnboardingPaywall.shouldShow(isPremium: false, uid: 'u1', hasPlans: true),
        isFalse,
      );
    });

    test('never for Pro users, missing plans or no account', () async {
      expect(
        await OnboardingPaywall.shouldShow(isPremium: true, uid: 'u1', hasPlans: true),
        isFalse,
      );
      expect(
        await OnboardingPaywall.shouldShow(isPremium: false, uid: 'u1', hasPlans: false),
        isFalse,
      );
      expect(
        await OnboardingPaywall.shouldShow(isPremium: false, uid: null, hasPlans: true),
        isFalse,
      );
    });
  });

  group('PremiumScreen onboarding mode', () {
    testWidgets('is skippable and personalised', (tester) async {
      _viewport(tester);
      var finished = 0;
      await tester.pumpWidget(_wrap(
        _FakeSub(mockPlans: [_monthly, _yearly]),
        PremiumScreen(onboarding: _args, onFinish: () => finished++),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Get the most from your plan'), findsOneWidget);
      expect(find.textContaining('1,987 kcal'), findsOneWidget);
      expect(find.byKey(const Key('premium_close_button')), findsOneWidget);
      expect(find.byKey(const Key('premium_continue_free')), findsOneWidget);
      // Yearly is pre-selected and the price is spelled out by the button.
      expect(find.text('Continue with yearly'), findsOneWidget);
      expect(find.text(r'$59.99/year, renews automatically. Cancel anytime.'),
          findsOneWidget);

      await tester.tap(find.byKey(const Key('premium_continue_free')));
      await tester.tap(find.byKey(const Key('premium_close_button')));
      expect(finished, 1, reason: 'onFinish must fire only once');
    });

    testWidgets('a free trial changes the button and summary', (tester) async {
      _viewport(tester);
      await tester.pumpWidget(_wrap(
        _FakeSub(mockPlans: [_monthly, _yearlyTrial]),
        PremiumScreen(onboarding: _args, onFinish: () {}),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Start 7-day free trial'), findsOneWidget);
      expect(find.text(r'Free for 7 days, then $59.99/year. Cancel anytime.'),
          findsOneWidget);
    });

    testWidgets('becoming Pro moves on automatically', (tester) async {
      _viewport(tester);
      var finished = 0;
      final sub = _FakeSub(mockPlans: [_monthly, _yearly]);
      await tester.pumpWidget(_wrap(
        sub,
        PremiumScreen(onboarding: _args, onFinish: () => finished++),
      ));
      await tester.pumpAndSettle();
      sub.becomePremium();
      await tester.pump();
      await tester.pump();
      expect(finished, 1);
    });
  });

  testWidgets('shows a retry card when the store returns no plans',
      (tester) async {
    _viewport(tester);
    await tester.pumpWidget(_wrap(_FakeSub(), const PremiumScreen()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('premium_plans_unavailable')), findsOneWidget);
    expect(find.byKey(const Key('premium_retry_button')), findsOneWidget);
    expect(find.byKey(const Key('premium_continue_button')), findsNothing);
  });
}
