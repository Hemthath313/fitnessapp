import 'package:fitness_app/presentation/home/providers/home_provider.dart';
import 'package:fitness_app/presentation/in_app_purchases/onboarding_paywall.dart';
import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/config/legal_links.dart';
import 'package:fitness_app/services/iap_service.dart' show StoreProblem;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

/// Plain reason for the empty paywall, by what the store said.
({String title, String body}) plansUnavailableText(StoreProblem problem,
    {bool iOS = false}) {
  final store = iOS ? 'the App Store' : 'Google Play';
  switch (problem) {
    case StoreProblem.storeUnavailable:
      return (
        title: '$store isn\'t available',
        body: 'Purchases need $store on this phone. Open $store, sign in, '
            'then try again.',
      );
    case StoreProblem.productsNotFound:
      return (
        title: 'Plans aren\'t available yet',
        body: 'We couldn\'t find Pro plans for this app in $store. '
            'Please try again later.',
      );
    case StoreProblem.queryFailed:
    case StoreProblem.none:
      return (
        title: "Couldn't load plans",
        body: "Couldn't reach $store. Check your internet connection, "
            'then try again.',
      );
  }
}

/// Pro screen (paywall).
///
/// Layout, top to bottom:
///  1. Gradient header with a goal-aware headline.
///  2. Four key Pro benefits.
///  3. Plan cards (radio style). Yearly is pre-selected and shows the
///     monthly equivalent, the saving and any free trial the store offers.
///  4. Free vs Pro comparison, then the store's legal text.
///  Sticky bottom: what the selected plan costs, one clear button and, at
///  the end of onboarding, "Continue with Free".
///
/// Two modes:
///  * In-app (default): pushed from a locked feature, back arrow closes it.
///  * Onboarding ([onboarding] set): shown once after "Your plan is ready".
///    A close button and "Continue with Free" both call [onFinish], and so
///    does a successful purchase.
class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key, this.onboarding, this.onFinish});

  /// Set when shown at the end of onboarding.
  final OnboardingPaywallArgs? onboarding;

  /// Where to go when the onboarding paywall is closed or bought. When null
  /// the screen just pops.
  final VoidCallback? onFinish;

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  String? _selectedPlanId;
  bool _buying = false;
  bool _finished = false;

  bool get _isOnboarding => widget.onboarding != null;

  @override
  void initState() {
    super.initState();
    // Re-attach an existing purchase in the background. Skipped at
    // onboarding: the user is new, the router already checked Pro, and on
    // iOS a restore can pop an unexpected Apple ID prompt.
    if (_isOnboarding) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final sub = Provider.of<SubscriptionProvider>(context, listen: false);
      if (!sub.isPremium) {
        sub.restorePurchases();
      }
    });
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    if (widget.onFinish != null) {
      widget.onFinish!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  // ── Copy ──────────────────────────────────────────────────────────────

  /// Headline subtitle tailored to the goal saved at onboarding.
  String _goalLine(BuildContext context) {
    final onboarding = widget.onboarding;
    if (onboarding != null) {
      final kcal = NumberFormat.decimalPattern().format(onboarding.calories.round());
      return 'You have your $kcal kcal daily target. ${onboarding.pitch}';
    }
    final home = Provider.of<HomeProvider?>(context, listen: false);
    final goal = (home?.userData['goal'] ?? '').toString().toLowerCase();
    if (goal.contains('lose') || goal.contains('cut') || goal.contains('fat')) {
      return 'Meal plans, calorie tracking and a guided fat-loss programme to keep you on track.';
    }
    if (goal.contains('gain') || goal.contains('bulk') || goal.contains('muscle')) {
      return 'Structured muscle-building programmes, bulking meal plans and strength analytics.';
    }
    return 'Personal plans, full history, meal tracking and no ads, so every workout counts.';
  }

  static const List<_Benefit> _benefits = [
    _Benefit(Icons.flag_rounded, 'Transformation programmes',
        'Guided week-by-week plans built around your goal'),
    _Benefit(Icons.restaurant_rounded, 'Meal plans and calorie tracking',
        'Log meals and see your calories and macros each day'),
    _Benefit(Icons.fitness_center_rounded, 'Unlimited plans and pro splits',
        'PPL, Upper/Lower and as many custom plans as you like'),
    _Benefit(Icons.block_rounded, 'No ads, more streak freezes',
        'Train without interruptions, with 3 freezes a month'),
  ];

  static const List<_CompareRow> _rows = [
    _CompareRow('Log workouts and track your streak', free: '✓', pro: '✓'),
    _CompareRow('Streak freezes', free: '1 / month', pro: '3 / month'),
    _CompareRow('Plan builder and pro splits (PPL, Upper/Lower)', free: 'Basic', pro: 'Unlimited'),
    _CompareRow('Transformation programmes', free: '—', pro: '✓'),
    _CompareRow('Meal plans and calorie tracking', free: '—', pro: '✓'),
    _CompareRow('Export history to CSV', free: '—', pro: '✓'),
    _CompareRow('Ads', free: 'Yes', pro: 'None'),
  ];

  static String _label(SubscriptionPlan p) =>
      p.isLifetime ? 'Lifetime' : (p.isYearly ? 'Yearly' : 'Monthly');

  static String _unit(SubscriptionPlan p) =>
      p.isLifetime ? 'once' : (p.isYearly ? '/year' : '/month');

  String _ctaLabel(SubscriptionPlan p) {
    if (p.hasFreeTrial) return 'Start ${p.freeTrialDays}-day free trial';
    if (p.isLifetime) return 'Get lifetime access';
    return p.isYearly ? 'Continue with yearly' : 'Continue with monthly';
  }

  /// One line above the button saying exactly what the tap will cost.
  String _ctaSummary(SubscriptionPlan p) {
    if (p.isLifetime) return '${p.price} once. No subscription.';
    final per = p.isYearly ? 'year' : 'month';
    if (p.hasFreeTrial) {
      return 'Free for ${p.freeTrialDays} days, then ${p.price}/$per. Cancel anytime.';
    }
    return '${p.price}/$per, renews automatically. Cancel anytime.';
  }

  // ── Plans ─────────────────────────────────────────────────────────────

  List<SubscriptionPlan> _getSortedPlans(List<SubscriptionPlan> plans) {
    final list = List<SubscriptionPlan>.from(plans);
    list.sort((a, b) {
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
    return list;
  }

  SubscriptionPlan? _selected(List<SubscriptionPlan> plans) {
    if (plans.isEmpty) return null;
    for (final p in plans) {
      if (p.id == _selectedPlanId) return p;
    }
    // Default: yearly, else the first plan.
    return plans.firstWhere((p) => p.isYearly, orElse: () => plans.first);
  }

  /// Monthly equivalent and saving for the yearly plan, when the store gives
  /// us usable raw prices. Returns null when the numbers look unreliable.
  ({String perMonth, int savePercent})? _yearlyMaths(
      SubscriptionPlan yearly, List<SubscriptionPlan> plans) {
    SubscriptionPlan? monthly;
    for (final p in plans) {
      if (p.isMonthly) monthly = p;
    }
    if (monthly == null) return null;
    final y = yearly.productDetails.rawPrice;
    final m = monthly.productDetails.rawPrice;
    if (y <= 0 || m <= 0) return null;
    // Guard against both plans reporting the same base price.
    if (y <= m * 3 || y >= m * 12) return null;
    final save = ((1 - y / (m * 12)) * 100).round();
    final symbol = yearly.productDetails.currencySymbol;
    return (perMonth: '$symbol${(y / 12).toStringAsFixed(2)}', savePercent: save);
  }

  Future<void> _buy(SubscriptionProvider provider, SubscriptionPlan plan) async {
    if (_buying) return;
    setState(() => _buying = true);
    try {
      await provider.buyPlan(plan);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Couldn't complete the purchase: ${e.toString().replaceAll('Exception:', '').trim()}",
              style: const TextStyle(color: Colors.white),
            ),
            backgroundColor: ColorManager.error,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _buying = false);
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final subProvider = Provider.of<SubscriptionProvider>(context);
    final plans = _getSortedPlans(subProvider.plans);
    final selected = _selected(plans);

    // Onboarding: once Pro is active (bought or restored), move on.
    if (_isOnboarding && subProvider.isPremium && !_finished) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _finished) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("You're Pro now. Enjoy the full plan!",
                style: TextStyle(color: Colors.white)),
            backgroundColor: ColorManager.success,
          ),
        );
        _finish();
      });
    }

    return PopScope(
      // At onboarding this is the only page on the stack: back means
      // "not now", not "leave the app".
      canPop: !_isOnboarding,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isOnboarding) _finish();
      },
      child: Scaffold(
        backgroundColor: ColorManager.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          iconTheme: IconThemeData(color: ColorManager.textPrimary),
          automaticallyImplyLeading: !_isOnboarding,
          leading: _isOnboarding
              ? IconButton(
                  key: const Key('premium_close_button'),
                  tooltip: 'Close',
                  icon: Icon(Icons.close_rounded, color: ColorManager.textSecondary),
                  onPressed: _finish,
                )
              : null,
          actions: [
            if (!subProvider.isPremium)
              TextButton(
                key: const Key('premium_restore_button'),
                onPressed: subProvider.isLoading ? null : () => subProvider.restorePurchases(),
                child: Text(
                  'Restore',
                  style: TextStyle(color: ColorManager.textSecondary, fontSize: 14.sp),
                ),
              ),
            SizedBox(width: 4.w),
          ],
        ),
        bottomNavigationBar: _buildBottomBar(subProvider, selected),
        body: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 24.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Header
              _buildHeader(context),
              SizedBox(height: 20.h),

              // 2. Benefits
              ..._benefits.map(_buildBenefit),
              SizedBox(height: 12.h),

              // 3. Plans
              if (subProvider.isPremium)
                _buildAlreadyPro()
              else if (plans.isEmpty)
                (subProvider.isLoading
                    ? SizedBox(
                        height: 120.h,
                        child: const Center(child: CircularProgressIndicator()),
                      )
                    : _buildPlansUnavailable(subProvider))
              else ...[
                _sectionTitle('Choose your plan'),
                if (subProvider.error != null) ...[
                  SizedBox(height: 4.h),
                  Text(
                    subProvider.error!,
                    style: TextStyle(color: ColorManager.errorText, fontSize: 12.sp),
                  ),
                ],
                SizedBox(height: 10.h),
                ...plans.map((plan) => _buildPlanCard(
                      plan,
                      isSelected: plan.id == selected?.id,
                      maths: plan.isYearly ? _yearlyMaths(plan, plans) : null,
                    )),
              ],
              SizedBox(height: 20.h),

              // 4. Free vs Pro
              _sectionTitle('Free vs Pro'),
              SizedBox(height: 10.h),
              _buildComparison(),
              SizedBox(height: 20.h),

              // 5. Trust + legal
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.lock_outline_rounded, color: ColorManager.textTertiary, size: 14.sp),
                  SizedBox(width: 6.w),
                  Flexible(
                    child: Text(
                      'Secure checkout with App Store / Play Store · Cancel anytime',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.sp, color: ColorManager.textTertiary),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8.h),
              // Store requirement: auto-renew disclosure + working links.
              Text(
                'Subscriptions renew automatically until cancelled. Cancel anytime in Google Play / App Store settings at least 24 hours before renewal.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.sp, color: ColorManager.textTertiary),
              ),
              SizedBox(height: 4.h),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TextButton(
                    key: const Key('premium_terms_link'),
                    onPressed: () => LegalLinks.open(context, LegalLinks.termsUrl),
                    style: TextButton.styleFrom(
                      foregroundColor: ColorManager.textSecondary,
                      textStyle: TextStyle(fontSize: 12.sp, decoration: TextDecoration.underline),
                    ),
                    child: const Text('Terms of Use'),
                  ),
                  Text('·', style: TextStyle(fontSize: 12.sp, color: ColorManager.textTertiary)),
                  TextButton(
                    key: const Key('premium_privacy_link'),
                    onPressed: () => LegalLinks.open(context, LegalLinks.privacyPolicyUrl),
                    style: TextButton.styleFrom(
                      foregroundColor: ColorManager.textSecondary,
                      textStyle: TextStyle(fontSize: 12.sp, decoration: TextDecoration.underline),
                    ),
                    child: const Text('Privacy Policy'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) => Text(
        text,
        style: TextStyle(
          fontSize: 18.sp,
          fontWeight: FontWeight.bold,
          color: ColorManager.textPrimary,
        ),
      );

  Widget? _buildBottomBar(SubscriptionProvider sub, SubscriptionPlan? selected) {
    if (sub.isPremium) return null;
    if (selected == null && !_isOnboarding) return null;

    return Container(
      decoration: BoxDecoration(
        color: ColorManager.surface,
        border: Border(top: BorderSide(color: ColorManager.divider)),
      ),
      child: SafeArea(
        top: false,
        minimum: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, _isOnboarding ? 4.h : 12.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected != null) ...[
              Text(
                _ctaSummary(selected),
                key: const Key('premium_cta_summary'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.sp, color: ColorManager.textSecondary),
              ),
              SizedBox(height: 8.h),
              SizedBox(
                width: double.infinity,
                height: 52.h,
                child: ElevatedButton(
                  key: const Key('premium_continue_button'),
                  onPressed: sub.isLoading || _buying ? null : () => _buy(sub, selected),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ColorManager.primary,
                    foregroundColor: ColorManager.onMint,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.button.r),
                    ),
                  ),
                  child: _buying
                      ? SizedBox(
                          width: 20.w,
                          height: 20.w,
                          child: const CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : Text(
                          _ctaLabel(selected),
                          style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
            if (_isOnboarding)
              TextButton(
                key: const Key('premium_continue_free'),
                onPressed: _buying ? null : _finish,
                child: Text(
                  'Continue with Free',
                  style: TextStyle(
                    color: ColorManager.textSecondary,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      key: const Key('premium_header'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [ColorManager.gradientStart, ColorManager.heroTealMid],
        ),
        borderRadius: BorderRadius.circular(AppRadius.hero.r),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -18.w,
            top: -14.h,
            child: Icon(
              Icons.workspace_premium_rounded,
              size: 120.sp,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 22.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: ColorManager.premium,
                    borderRadius: BorderRadius.circular(AppRadius.pill.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.workspace_premium_rounded, color: Colors.black, size: 13.sp),
                      SizedBox(width: 4.w),
                      Text(
                        'GYM BUDDY PRO',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 14.h),
                Text(
                  _isOnboarding ? 'Get the most from your plan' : 'Train smarter with Pro',
                  key: const Key('premium_headline'),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24.sp,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  _goalLine(context),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 14.sp,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBenefit(_Benefit b) {
    return Padding(
      padding: EdgeInsets.only(bottom: 14.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36.w,
            height: 36.w,
            decoration: BoxDecoration(
              color: ColorManager.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.small.r),
            ),
            child: Icon(b.icon, color: ColorManager.primaryText, size: 18.sp),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  b.title,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.bold,
                    color: ColorManager.textPrimary,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  b.subtitle,
                  style: TextStyle(fontSize: 12.sp, color: ColorManager.textSecondary, height: 1.3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlansUnavailable(SubscriptionProvider sub) {
    final text = plansUnavailableText(sub.plansProblem,
        iOS: defaultTargetPlatform == TargetPlatform.iOS);
    return Container(
      key: const Key('premium_plans_unavailable'),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        borderRadius: BorderRadius.circular(AppRadius.card.r),
        border: Border.all(color: ColorManager.divider),
      ),
      child: Column(
        children: [
          Icon(Icons.cloud_off_rounded, color: ColorManager.textTertiary, size: 28.sp),
          SizedBox(height: 8.h),
          Text(
            text.title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              color: ColorManager.textPrimary,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            text.body,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.sp, color: ColorManager.textSecondary),
          ),
          // Developer builds only: exactly what the store returned.
          if (kDebugMode && sub.plansDebugDetail != null) ...[
            SizedBox(height: 8.h),
            SelectableText(
              sub.plansDebugDetail!,
              key: const Key('premium_plans_debug_detail'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.sp,
                color: ColorManager.textTertiary,
                fontFamily: 'monospace',
              ),
            ),
          ],
          SizedBox(height: 12.h),
          OutlinedButton(
            key: const Key('premium_retry_button'),
            onPressed: sub.isLoading ? null : () => sub.reloadPlans(),
            style: OutlinedButton.styleFrom(
              foregroundColor: ColorManager.primaryText,
              side: BorderSide(color: ColorManager.primary),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.button.r),
              ),
            ),
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }

  Widget _buildComparison() {
    TextStyle head(Color c) =>
        TextStyle(fontSize: 12.sp, fontWeight: FontWeight.bold, color: c, letterSpacing: 0.4);
    return Container(
      key: const Key('premium_compare_table'),
      decoration: BoxDecoration(
        color: ColorManager.surface,
        boxShadow: ColorManager.cardShadow,
        borderRadius: BorderRadius.circular(AppRadius.card.r),
        border: Border.all(color: ColorManager.divider),
      ),
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(child: SizedBox()),
              SizedBox(width: 64.w, child: Center(child: Text('FREE', style: head(ColorManager.textTertiary)))),
              SizedBox(width: 76.w, child: Center(child: Text('PRO', style: head(ColorManager.primaryText)))),
            ],
          ),
          for (final r in _rows) ...[
            Divider(height: 14.h, color: ColorManager.divider),
            Row(
              children: [
                Expanded(
                  child: Text(r.label,
                      style: TextStyle(fontSize: 13.sp, color: ColorManager.textPrimary)),
                ),
                SizedBox(
                  width: 64.w,
                  child: Center(
                    child: Text(r.free,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12.sp, color: ColorManager.textTertiary)),
                  ),
                ),
                SizedBox(
                  width: 76.w,
                  child: Center(
                    child: Text(r.pro,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 12.sp,
                            color: ColorManager.primaryText,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAlreadyPro() {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: ColorManager.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.card.r),
        border: Border.all(color: ColorManager.primary.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle, color: ColorManager.primaryText),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              "You're a Pro member. Thanks for your support!",
              style: TextStyle(color: ColorManager.textPrimary, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanCard(
    SubscriptionPlan plan, {
    required bool isSelected,
    ({String perMonth, int savePercent})? maths,
  }) {
    final String? badge = plan.isYearly
        ? (maths != null && maths.savePercent > 0 ? 'Save ${maths.savePercent}%' : 'Best value')
        : (plan.isLifetime ? 'One-time' : null);
    final String periodLine = plan.isLifetime
        ? 'Pay once, keep Pro forever'
        : (plan.isYearly
            ? (maths != null ? 'Just ${maths.perMonth} a month, billed yearly' : 'Billed yearly')
            : 'Billed monthly');

    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Semantics(
        button: true,
        selected: isSelected,
        inMutuallyExclusiveGroup: true,
        child: InkWell(
          key: Key('premium_plan_${plan.id}'),
          borderRadius: BorderRadius.circular(AppRadius.tile.r),
          onTap: () => setState(() => _selectedPlanId = plan.id),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
            decoration: BoxDecoration(
              color: isSelected
                  ? ColorManager.primary.withValues(alpha: 0.08)
                  : ColorManager.surface,
              borderRadius: BorderRadius.circular(AppRadius.tile.r),
              border: Border.all(
                color: isSelected ? ColorManager.primary : ColorManager.divider,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
                  color: isSelected ? ColorManager.primaryText : ColorManager.textTertiary,
                  size: 22.sp,
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6.w,
                        runSpacing: 4.h,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            _label(plan),
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.bold,
                              color: ColorManager.textPrimary,
                            ),
                          ),
                          if (badge != null)
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                              decoration: BoxDecoration(
                                color: plan.isYearly
                                    ? ColorManager.success.withValues(alpha: 0.16)
                                    : ColorManager.premium.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(AppRadius.pill.r),
                              ),
                              child: Text(
                                badge,
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.bold,
                                  color: plan.isYearly
                                      ? ColorManager.successText
                                      : ColorManager.warningText,
                                ),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: 3.h),
                      Text(
                        periodLine,
                        style: TextStyle(fontSize: 12.sp, color: ColorManager.textSecondary),
                      ),
                      if (plan.hasFreeTrial) ...[
                        SizedBox(height: 3.h),
                        Row(
                          children: [
                            Icon(Icons.check_rounded, color: ColorManager.successText, size: 14.sp),
                            SizedBox(width: 4.w),
                            Flexible(
                              child: Text(
                                '${plan.freeTrialDays} days free, cancel anytime',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w600,
                                  color: ColorManager.successText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      plan.price,
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                        color: ColorManager.textPrimary,
                      ),
                    ),
                    Text(
                      _unit(plan),
                      style: TextStyle(fontSize: 11.sp, color: ColorManager.textTertiary),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Benefit {
  const _Benefit(this.icon, this.title, this.subtitle);
  final IconData icon;
  final String title;
  final String subtitle;
}

class _CompareRow {
  const _CompareRow(this.label, {required this.free, required this.pro});
  final String label;
  final String free;
  final String pro;
}
