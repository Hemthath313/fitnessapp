import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:fitness_app/utils/ad_config.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/services/ad_consent_service.dart';
import 'package:fitness_app/presentation/rewarded_ads/rewarded_unlocks.dart';
import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:provider/provider.dart';

class BannerAdService {
  static String getAdUnitIdForPage(String pageName) {
    return AdConfig.getBannerAdUnitIdForPage(pageName);
  }
}

/// Inner padding of a framed ("Ad" card) banner.
const double _framePadding = 10;

class BannerAdWidget extends StatefulWidget {
  final String? pageName; // Optional page name to use specific ad unit
  final double bottomMargin;

  /// Width the banner may use. Defaults to the screen width.
  final double? maxWidth;

  /// Show the banner inside a card with an "Ad" label, for ads placed
  /// between content (feeds, dashboards) rather than pinned to an edge.
  final bool framed;

  /// Space around the ad, applied only once an ad has loaded so an empty
  /// slot takes no room.
  final EdgeInsetsGeometry margin;

  const BannerAdWidget({
    super.key,
    this.pageName,
    this.bottomMargin = 0.0,
    this.maxWidth,
    this.framed = false,
    this.margin = EdgeInsets.zero,
  });

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isAdLoaded = false;
  AdSize? _adSize;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_bannerAd == null) {
      _loadAd();
    }
  }

  Future<void> _loadAd() async {
    if (!mounted) return;

    final adUnitId =
        BannerAdService.getAdUnitIdForPage(widget.pageName ?? 'home');
    try {
      double width = widget.maxWidth ?? MediaQuery.of(context).size.width;
      if (widget.framed) width -= 2 * _framePadding.w + 2;

      if (width <= 0) {
        // Fallback to standard banner if width not available
        _createBannerAd(adUnitId, AdSize.banner);
        return;
      }

      final AnchoredAdaptiveBannerAdSize? size =
          await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(
              width.truncate());

      _createBannerAd(adUnitId, size ?? AdSize.banner);
    } catch (e) {
      debugPrint('[Ads] banner size error: $e');
      _createBannerAd(adUnitId, AdSize.banner);
    }
  }

  void _createBannerAd(String adUnitId, AdSize size) {
    if (!mounted || _bannerAd != null) return;
    // No ad unit for this platform yet (see AdConfig): show nothing.
    if (adUnitId.isEmpty) {
      debugPrint('[Ads] no banner unit for this platform, skipping');
      return;
    }
    debugPrint('[Ads] requesting banner ($adUnitId, ${widget.pageName})');

    setState(() {
      _adSize = size;
    });

    _bannerAd = BannerAd(
      adUnitId: adUnitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) async {
          debugPrint('[Ads] banner loaded ($adUnitId, ${widget.pageName})');
          // An adaptive slot can get a smaller ad (e.g. 468x60). Size the box
          // to the ad that actually loaded, so no empty black strips show
          // above and below it.
          AdSize? loadedSize;
          try {
            loadedSize = await (ad as BannerAd).getPlatformAdSize();
          } catch (_) {}
          if (mounted) {
            setState(() {
              if (loadedSize != null &&
                  loadedSize.width > 0 &&
                  loadedSize.height > 0) {
                _adSize = loadedSize;
              }
              _isAdLoaded = true;
            });
          }
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('[Ads] banner failed to load ($adUnitId): '
              '${error.code} ${error.message}');
          ad.dispose();
        },
      ),
    )..load();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAdLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }

    final double displayHeight = _adSize?.height.toDouble() ?? 50.0;
    final double displayWidth = _adSize?.width.toDouble() ?? 320.0;

    Widget adWidget = widget.framed
        ? Container(
            key: const Key('framed_banner_ad'),
            padding: EdgeInsets.all(_framePadding.w),
            decoration: BoxDecoration(
              color: ColorManager.surface,
              borderRadius: BorderRadius.circular(AppRadius.tile.r),
              border: Border.all(color: ColorManager.divider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.h),
                  decoration: BoxDecoration(
                    color: ColorManager.textTertiary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                  child: Text(
                    'Ad',
                    style: TextStyle(
                      color: ColorManager.textSecondary,
                      fontSize: 11.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                SizedBox(height: 6.h),
                Center(
                  child: SizedBox(
                    width: displayWidth,
                    height: displayHeight,
                    child: AdWidget(ad: _bannerAd!),
                  ),
                ),
              ],
            ),
          )
        : SizedBox(
            width: double.infinity,
            height: displayHeight,
            // The ad at its own width, centred (no black side strips).
            child: Center(
              child: SizedBox(
                width: displayWidth,
                height: displayHeight,
                child: AdWidget(ad: _bannerAd!),
              ),
            ),
          );

    if (widget.bottomMargin > 0.0) {
      adWidget = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          adWidget,
          SizedBox(height: widget.bottomMargin),
        ],
      );
    }

    return Padding(padding: widget.margin, child: adWidget);
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }
}

/// A banner for free users only, shown once consent is resolved and the ads
/// SDK has started. Takes no space until an ad has actually loaded.
class PremiumAwareBannerAd extends StatelessWidget {
  /// Log the "hidden for Pro" reason once, not on every rebuild.
  static bool _loggedPro = false;

  final String? pageName;
  final double bottomMargin;

  /// See [BannerAdWidget.framed].
  final bool framed;

  /// See [BannerAdWidget.margin].
  final EdgeInsetsGeometry margin;

  const PremiumAwareBannerAd({
    super.key,
    this.pageName,
    this.bottomMargin = 0.0,
    this.framed = false,
    this.margin = EdgeInsets.zero,
  });

  static SubscriptionProvider? _subscription(BuildContext context) {
    try {
      return Provider.of<SubscriptionProvider>(context);
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Screens and tests without a SubscriptionProvider simply show no ad.
    final subProvider = _subscription(context);
    if (subProvider == null) return const SizedBox.shrink();

    if (subProvider.isPremium) {
      if (!_loggedPro) {
        _loggedPro = true;
        debugPrint('[Ads] banners hidden: this account is Pro');
      }
      return const SizedBox.shrink();
    }

    // A free user who earned a 24-hour ad-free pass sees no banners.
    unawaited(AdFreePass.ensureLoaded());

    // No ad request until consent is resolved and the SDK is started.
    return ValueListenableBuilder<bool>(
      valueListenable: AdConsentService.adsReady,
      builder: (context, ready, _) {
        if (!ready) return const SizedBox.shrink();
        return ValueListenableBuilder<DateTime?>(
          valueListenable: AdFreePass.activeUntil,
          builder: (context, adFreeUntil, _) {
            if (AdFreePass.isActive) return const SizedBox.shrink();
            return LayoutBuilder(
              builder: (context, constraints) {
                final horizontalMargin =
                    margin.resolve(Directionality.of(context)).horizontal;
                final available = constraints.maxWidth.isFinite
                    ? constraints.maxWidth - horizontalMargin
                    : null;
                return BannerAdWidget(
                  pageName: pageName,
                  bottomMargin: bottomMargin,
                  maxWidth: available,
                  framed: framed,
                  margin: margin,
                );
              },
            );
          },
        );
      },
    );
  }
}
