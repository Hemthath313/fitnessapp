import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app's unit system, shown to users as "kg · cm" (metric) or
/// "lb · ft" (imperial: lb, in, ft/in).
///
/// One setting covers lifts, body weight, body measurements and height.
/// Values are always STORED in kilograms and centimetres; this only changes
/// how they are shown and typed. (The preference key keeps its old name so
/// people who picked "lb" before now get Imperial everywhere.)
///
/// In metric mode every helper returns exactly what the old `toStringAsFixed`
/// code produced, so existing screens and tests are unchanged.
class Units {
  Units._();

  static const String _prefsKey = 'weight_unit_lb';
  static const double kgPerLb = 0.45359237;

  /// Rebuild listeners (e.g. a ValueListenableBuilder) when the unit changes.
  static final ValueNotifier<bool> useLbNotifier = ValueNotifier<bool>(false);

  static bool get useLb => useLbNotifier.value;

  /// 'kg' or 'lb'.
  static String get label => useLb ? 'lb' : 'kg';

  /// Countries that weigh in pounds and measure height in feet by default.
  static const Set<String> _imperialCountries = {'US', 'LR', 'MM'};

  /// Default for someone who never picked: lb · ft in the US (and Liberia,
  /// Myanmar), kg · cm everywhere else (India, UK gyms, Europe, ...).
  static bool defaultImperialFor(String? countryCode) =>
      _imperialCountries.contains(countryCode?.toUpperCase());

  /// Load the saved choice, or pick one from the phone's region the first
  /// time (not saved, so the user's own pick always wins later). Call once
  /// at startup.
  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(_prefsKey);
      useLbNotifier.value = saved ??
          defaultImperialFor(PlatformDispatcher.instance.locale.countryCode);
    } catch (_) {}
  }

  static Future<void> setUseLb(bool value) async {
    useLbNotifier.value = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsKey, value);
    } catch (_) {}
  }

  @visibleForTesting
  static void setForTesting(bool lb) => useLbNotifier.value = lb;

  /// Kilograms -> the user's unit.
  static double toDisplay(double kg) => useLb ? kg / kgPerLb : kg;

  /// The user's unit -> kilograms (for saving what they typed).
  static double toKg(double value) => useLb ? value * kgPerLb : value;

  /// Like `kg.toStringAsFixed(decimals)`, in the user's unit.
  static String fmt(double kg, [int decimals = 1]) =>
      toDisplay(kg).toStringAsFixed(decimals);

  /// Whole number when it is one, else 1 decimal (the old "% 1 == 0" style).
  static String fmtSmart(double kg) {
    final v = toDisplay(kg);
    return v.toStringAsFixed(v % 1 == 0 ? 0 : 1);
  }

  /// Like `kg.toInt()`, in the user's unit.
  static int intOf(double kg) => toDisplay(kg).toInt();

  /// Value to pre-fill a weight input with: lb are rounded to the nearest
  /// 0.5 so a converted 60 kg shows 132.5, not 132.3.
  static String inputText(double kg) {
    if (kg <= 0) return '';
    var v = toDisplay(kg);
    if (useLb) v = (v * 2).round() / 2;
    return v.toStringAsFixed(v % 1 == 0 ? 0 : 1);
  }

  /// Parse what the user typed (in their unit) into kilograms.
  static double? parseToKg(String text) {
    final v = double.tryParse(text.trim().replaceAll(',', '.'));
    if (v == null) return null;
    return toKg(v);
  }

  // ── Unit system ──────────────────────────────────────────────────────────

  /// True for Imperial (lb, in). Same flag as [useLb].
  static bool get imperial => useLb;

  /// 'Metric' or 'Imperial'.
  static String get systemName => useLb ? 'Imperial' : 'Metric';

  static Future<void> setImperial(bool value) => setUseLb(value);

  /// "72.5 kg" / "159.8 lb".
  static String weightText(double kg, [int decimals = 1]) =>
      '${fmt(kg, decimals)} $label';

  /// Signed change, e.g. "+1.5 kg" / "-3.3 lb".
  static String deltaText(double kgDelta, [int decimals = 1]) {
    final v = toDisplay(kgDelta);
    return '${v > 0 ? '+' : ''}${v.toStringAsFixed(decimals)} $label';
  }

  /// Small load steps for training tips, e.g. "1.25–2.5 kg" / "2.5–5 lb".
  /// In lb the steps snap to plate-friendly 2.5 lb increments.
  static String loadStepText(double lowKg, [double? highKg]) {
    String one(double kg) {
      if (!useLb) {
        final s = kg.toString();
        return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
      }
      var lb = (kg / kgPerLb / 2.5).round() * 2.5;
      if (lb < 2.5) lb = 2.5;
      return lb % 1 == 0 ? lb.toStringAsFixed(0) : lb.toStringAsFixed(1);
    }

    return highKg == null
        ? '${one(lowKg)} $label'
        : '${one(lowKg)}–${one(highKg)} $label';
  }

  // ── Lengths (body measurements) ──────────────────────────────────────────

  static const double cmPerInch = 2.54;

  /// 'cm' or 'in'.
  static String get lengthLabel => useLb ? 'in' : 'cm';

  static double cmToDisplay(double cm) => useLb ? cm / cmPerInch : cm;

  static double displayToCm(double value) => useLb ? value * cmPerInch : value;

  /// Like `cm.toStringAsFixed(decimals)`, in the user's unit.
  static String fmtLength(double cm, [int decimals = 1]) =>
      cmToDisplay(cm).toStringAsFixed(decimals);

  /// "98.5 cm" / "38.8 in".
  static String lengthText(double cm, [int decimals = 1]) =>
      '${fmtLength(cm, decimals)} $lengthLabel';

  /// Value to pre-fill a length input with (whole number when it is one).
  static String lengthInputText(double cm) {
    if (cm <= 0) return '';
    final v = double.parse(cmToDisplay(cm).toStringAsFixed(1));
    return v.toStringAsFixed(v % 1 == 0 ? 0 : 1);
  }

  /// Parse a typed length (in the user's unit) into centimetres.
  static double? parseLengthToCm(String? text) {
    final v = double.tryParse((text ?? '').trim().replaceAll(',', '.'));
    if (v == null || v.isNaN || v.isInfinite) return null;
    return displayToCm(v);
  }

  // ── Height ───────────────────────────────────────────────────────────────

  /// "175 cm" / "5 ft 9 in".
  static String heightText(double cm) {
    if (!useLb) return '${cm.round()} cm';
    final totalIn = (cm / cmPerInch).round();
    return '${totalIn ~/ 12} ft ${totalIn % 12} in';
  }

  /// Value to pre-fill a height input with: "175" / "5'9".
  static String heightInputText(double cm) {
    if (cm <= 0) return '';
    if (!useLb) return cm.toStringAsFixed(cm % 1 == 0 ? 0 : 1);
    final totalIn = (cm / cmPerInch).round();
    return "${totalIn ~/ 12}'${totalIn % 12}";
  }

  /// Hint for a height input: "e.g. 175" / "e.g. 5'9".
  static String get heightHint => useLb ? "e.g. 5'9" : 'e.g. 175';

  /// Unit shown next to a height input ('cm' or 'ft/in').
  static String get heightLabel => useLb ? 'ft/in' : 'cm';

  /// Parse a typed height into centimetres.
  ///
  /// Metric: a number of cm ("175", "172,5").
  /// Imperial: feet and inches ("5'9", "5' 9\"", "5 ft 9 in", "5 9") or a
  /// plain number of inches ("69").
  static double? parseHeightToCm(String? text) {
    final raw = (text ?? '').trim().toLowerCase().replaceAll(',', '.');
    if (raw.isEmpty) return null;
    if (!useLb) {
      final v = double.tryParse(raw);
      return (v == null || v.isNaN || v.isInfinite) ? null : v;
    }
    final parts = RegExp(r'\d+(?:\.\d+)?')
        .allMatches(raw)
        .map((m) => double.parse(m.group(0)!))
        .toList();
    if (parts.isEmpty || parts.length > 2) return null;
    final hasFeetMark = raw.contains("'") || raw.contains('ft') ||
        raw.contains('′') || parts.length == 2;
    final inches = hasFeetMark
        ? parts[0] * 12 + (parts.length == 2 ? parts[1] : 0)
        : parts[0];
    return inches * cmPerInch;
  }
}
