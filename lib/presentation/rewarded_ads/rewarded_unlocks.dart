import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local bookkeeping for everything a rewarded video ad can unlock:
///
/// * time passes ("Workout Splits for 24 hours"),
/// * daily counters ("+3 AI questions, at most twice a day"),
/// * cooldowns ("once a week"),
/// * and a global cap on rewarded ads per day, so the app never turns into
///   an ad wall.
///
/// Stored in SharedPreferences on the device. All reads fail soft: if
/// storage is unavailable nothing is unlocked and nothing is counted.
class RewardedUnlocks {
  RewardedUnlocks._();

  /// At most this many rewarded ads per day across all placements.
  static const int maxAdsPerDay = 6;

  static const String _passPrefix = 'rw_pass_until_';
  static const String _grantPrefix = 'rw_last_grant_';
  static const String _usePrefix = 'rw_uses_';
  static const String _adsWatchedKey = 'rw_ads_watched';

  static Future<SharedPreferences?> _prefs() async {
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  static String _two(int n) => n.toString().padLeft(2, '0');
  static String _dayKey(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

  /// Reads a "yyyy-mm-dd:n" counter; 0 when it belongs to another day.
  static int _countFor(String? raw, DateTime day) {
    if (raw == null) return 0;
    final split = raw.lastIndexOf(':');
    if (split <= 0 || raw.substring(0, split) != _dayKey(day)) return 0;
    return int.tryParse(raw.substring(split + 1)) ?? 0;
  }

  // ── Time passes ─────────────────────────────────────────────────────────

  /// Unlocks [feature] for [duration] from now and records the grant time
  /// (used by [cooledDown]).
  static Future<void> grantPass(
    String feature,
    Duration duration, {
    DateTime? now,
  }) async {
    final prefs = await _prefs();
    if (prefs == null) return;
    final t = now ?? DateTime.now();
    await prefs.setString('$_passPrefix$feature', t.add(duration).toIso8601String());
    await prefs.setString('$_grantPrefix$feature', t.toIso8601String());
  }

  /// When the pass for [feature] ends, or null when there is no live pass.
  static Future<DateTime?> passExpiry(String feature, {DateTime? now}) async {
    final prefs = await _prefs();
    final raw = prefs?.getString('$_passPrefix$feature');
    final until = raw == null ? null : DateTime.tryParse(raw);
    if (until == null || !until.isAfter(now ?? DateTime.now())) return null;
    return until;
  }

  static Future<bool> hasPass(String feature, {DateTime? now}) async =>
      await passExpiry(feature, now: now) != null;

  /// Ends a pass early (keeps the grant time, so cooldowns still apply).
  static Future<void> clearPass(String feature) async {
    final prefs = await _prefs();
    await prefs?.remove('$_passPrefix$feature');
  }

  // ── Cooldowns ───────────────────────────────────────────────────────────

  /// Records a grant for [feature] without a pass (for counters/one-offs).
  static Future<void> markGranted(String feature, {DateTime? now}) async {
    final prefs = await _prefs();
    await prefs?.setString(
        '$_grantPrefix$feature', (now ?? DateTime.now()).toIso8601String());
  }

  /// True when [feature] was never granted, or at least [cooldown] ago.
  static Future<bool> cooledDown(
    String feature,
    Duration cooldown, {
    DateTime? now,
  }) async {
    final prefs = await _prefs();
    if (prefs == null) return false;
    final raw = prefs.getString('$_grantPrefix$feature');
    final last = raw == null ? null : DateTime.tryParse(raw);
    if (last == null) return true;
    return (now ?? DateTime.now()).difference(last) >= cooldown;
  }

  // ── Daily counters ──────────────────────────────────────────────────────

  /// How many times [feature] was used / granted today.
  static Future<int> usesToday(String feature, {DateTime? now}) async {
    final prefs = await _prefs();
    return _countFor(prefs?.getString('$_usePrefix$feature'), now ?? DateTime.now());
  }

  /// Adds [by] to today's counter for [feature] and returns the new value.
  static Future<int> addUseToday(
    String feature, {
    int by = 1,
    DateTime? now,
  }) async {
    final prefs = await _prefs();
    final day = now ?? DateTime.now();
    final next = _countFor(prefs?.getString('$_usePrefix$feature'), day) + by;
    await prefs?.setString('$_usePrefix$feature', '${_dayKey(day)}:$next');
    return next;
  }

  // ── Global daily cap ────────────────────────────────────────────────────

  static Future<int> adsWatchedToday({DateTime? now}) async {
    final prefs = await _prefs();
    return _countFor(prefs?.getString(_adsWatchedKey), now ?? DateTime.now());
  }

  /// False once [maxAdsPerDay] rewarded ads were watched today.
  static Future<bool> underDailyCap({DateTime? now}) async =>
      await adsWatchedToday(now: now) < maxAdsPerDay;

  /// Counts one fully watched rewarded ad.
  static Future<void> recordAdWatched({DateTime? now}) async {
    final prefs = await _prefs();
    final day = now ?? DateTime.now();
    final next = _countFor(prefs?.getString(_adsWatchedKey), day) + 1;
    await prefs?.setString(_adsWatchedKey, '${_dayKey(day)}:$next');
  }
}

/// "Ad-free for 4 hours", earned by watching one rewarded ad: hides
/// banners and skips the after-workout ad break while it lasts, with a
/// 3-day cooldown so ad-free stays primarily a Pro perk.
///
/// [activeUntil] is synchronous so banners can react without a rebuild
/// dance; call [ensureLoaded] once (it is cheap to call again).
class AdFreePass {
  AdFreePass._();

  static const String feature = 'ad_free';
  static const Duration duration = Duration(hours: 4);
  static const Duration cooldown = Duration(days: 3);

  static Future<bool> canOffer({DateTime? now}) =>
      RewardedUnlocks.cooledDown(feature, cooldown, now: now);

  /// End of the current pass, or null.
  static final ValueNotifier<DateTime?> activeUntil = ValueNotifier<DateTime?>(null);

  static Future<void>? _loading;

  static bool get isActive {
    final until = activeUntil.value;
    return until != null && until.isAfter(DateTime.now());
  }

  /// Loads a pass saved in an earlier session.
  static Future<void> ensureLoaded() => _loading ??= () async {
        final until = await RewardedUnlocks.passExpiry(feature);
        if (until != null) activeUntil.value = until;
      }();

  static Future<void> grant({DateTime? now}) async {
    final t = now ?? DateTime.now();
    await RewardedUnlocks.grantPass(feature, duration, now: t);
    activeUntil.value = t.add(duration);
  }

  @visibleForTesting
  static void resetForTesting() {
    _loading = null;
    activeUntil.value = null;
  }
}
