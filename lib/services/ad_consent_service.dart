import 'dart:async';

import 'package:fitness_app/utils/ad_config.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Google UMP consent (required by AdMob for EEA / UK / Switzerland users)
/// and the single place that starts the Mobile Ads SDK.
///
/// Flow: ask Google whether this user needs a consent form, show it if so,
/// then start the ads SDK only when ads may be requested. Banners and
/// interstitials listen to [adsReady] and never load before that.
///
/// AdMob console: Privacy & messaging -> GDPR -> create and publish a message
/// for this app, otherwise no form is shown and EU users get limited ads.
class AdConsentService {
  AdConsentService._();

  /// True once consent is resolved and the Mobile Ads SDK is initialised.
  static final ValueNotifier<bool> adsReady = ValueNotifier<bool>(false);

  /// True when the user must be able to change their choice later
  /// (shows the "Privacy choices" row in More).
  static final ValueNotifier<bool> privacyOptionsRequired =
      ValueNotifier<bool>(false);

  static Completer<void>? _running;

  /// Retries after a failed consent check (offline at launch, store hiccup).
  static int _retries = 0;
  static const int _maxRetries = 3;

  static void _log(String message) => debugPrint('[Ads] $message');

  /// Call once after runApp. Safe to call again; later calls reuse the first.
  static Future<void> initialize() {
    if (_running != null) return _running!.future;
    final done = _running = Completer<void>();
    _log('checking consent...');

    final params = ConsentRequestParameters(
      consentDebugSettings: kDebugMode
          ? ConsentDebugSettings(testIdentifiers: AdConfig.testDeviceIds)
          : null,
    );

    void finish({bool updateFailed = false}) {
      _startAdsIfAllowed(updateFailed: updateFailed).whenComplete(() {
        if (!done.isCompleted) done.complete();
      });
    }

    try {
      ConsentInformation.instance.requestConsentInfoUpdate(
        params,
        () {
          _log('consent info updated');
          ConsentForm.loadAndShowConsentFormIfRequired((FormError? error) {
            if (error != null) {
              _log('consent form error ${error.errorCode}: ${error.message}');
            }
            finish();
          });
        },
        (FormError error) {
          // Offline or misconfigured: fall back to the last stored choice.
          _log('consent update failed ${error.errorCode}: ${error.message}');
          finish(updateFailed: true);
        },
      );
    } catch (e) {
      _log('consent SDK unavailable: $e');
      if (!done.isCompleted) done.complete();
      // Debug builds still start (test ads only); release retries.
      if (kDebugMode) {
        unawaited(_startAdsIfAllowed(updateFailed: true));
      } else {
        _scheduleRetry();
      }
    }
    return done.future;
  }

  /// Runs the consent check again later. Without this a single failed check
  /// at launch (no network yet, store hiccup) kept ads off until the app was
  /// killed and reopened.
  static void _scheduleRetry() {
    if (adsReady.value || _retries >= _maxRetries) return;
    _retries++;
    final delay = Duration(seconds: 20 * _retries);
    _log('will retry the consent check in ${delay.inSeconds}s '
        '(attempt $_retries of $_maxRetries)');
    Future.delayed(delay, () {
      if (adsReady.value) return;
      _running = null;
      initialize();
    });
  }

  static Future<void> _startAdsIfAllowed({bool updateFailed = false}) async {
    if (adsReady.value) return;
    try {
      try {
        final status = await ConsentInformation.instance
            .getPrivacyOptionsRequirementStatus();
        privacyOptionsRequired.value =
            status == PrivacyOptionsRequirementStatus.required;
      } catch (_) {}

      bool canRequest;
      try {
        canRequest = await ConsentInformation.instance.canRequestAds();
      } catch (_) {
        canRequest = false;
      }
      _log('canRequestAds = $canRequest');

      if (!canRequest) {
        if (kDebugMode) {
          // Debug builds only ever load Google's test ads, so a failed or
          // missing consent check must not hide them while developing.
          _log('debug build: starting the SDK anyway (test ads)');
        } else {
          if (updateFailed) _scheduleRetry();
          return;
        }
      }

      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(testDeviceIds: AdConfig.testDeviceIds),
      );
      await MobileAds.instance.initialize();
      adsReady.value = true;
      _log('Mobile Ads SDK started, ads can load');
    } catch (e) {
      _log('could not start ads: $e');
      if (!kDebugMode) _scheduleRetry();
    }
  }

  /// "Privacy choices" in More: lets the user change their consent.
  static Future<void> showPrivacyOptions() async {
    final completer = Completer<void>();
    try {
      ConsentForm.showPrivacyOptionsForm((FormError? error) {
        if (error != null) {
          _log('privacy form error ${error.message}');
        }
        _startAdsIfAllowed().whenComplete(() {
          if (!completer.isCompleted) completer.complete();
        });
      });
    } catch (e) {
      _log('privacy form unavailable: $e');
      if (!completer.isCompleted) completer.complete();
    }
    return completer.future;
  }
}
