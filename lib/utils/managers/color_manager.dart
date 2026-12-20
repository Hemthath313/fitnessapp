import 'package:flutter/material.dart';

/// Brand Blue + Graphite palette. Dark is the main theme (see ThemeProvider);
/// Light is an option in Settings. The blue matches the app icon.
///
/// Rules of thumb:
///  * [primary] is the one action colour: Brand Blue #2563EB in both themes,
///    with white text/icons on it ([onMint], 5.2:1).
///  * Accent TEXT/ICONS (links, selected tab, "See all") use [primaryText]:
///    #60A5FA on dark surfaces (7:1), #1D4ED8 on light ones (6.7:1).
///  * Tinted backgrounds for selected chips / soft tiles: [primarySoft].
///  * Flat colours only: no gradients, glows or shadows in dark mode.
///  * Colour means something: Volt = action, orange = calories/streak,
///    cyan = water, green = done, amber = Pro, red = delete/error.
class ColorManager {
  // ═══════════════════════════════════════
  // PRIMARY BRAND COLORS (theme-independent)
  // ═══════════════════════════════════════

  /// Brand Blue (matches the app icon). White text on it: 5.2:1.
  static const Color brand = Color(0xFF2563EB);
  static const Color brandPressed = Color(0xFF1D4ED8);
  /// Blue for text/icons on dark surfaces (7:1 on cards).
  static const Color brandTextDark = Color(0xFF60A5FA);
  /// Blue for text/icons on white / light surfaces (6.7:1).
  static const Color brandTextLight = Color(0xFF1D4ED8);
  /// Blue tint behind icon badges, selected chips and soft tiles.
  static const Color brandSoftDark = Color(0xFF14254D);
  static const Color brandSoftLight = Color(0xFFDBEAFE);
  /// Ink: near-black text on light fills.
  static const Color ink = Color(0xFF141518);

  /// Primary – the action colour (buttons, selected chips, progress, FAB).
  /// Brand Blue in both themes; kept dynamic so screens never need const.
  static Color primary = brand;
  static Color primaryDark = brandPressed;

  /// Light blue for always-dark screens (splash), whatever the theme.
  static const Color primaryLight = brandTextDark;

  /// Old gradient stops. Kept as names only: both are the flat action colour
  /// now (no gradients), so anything still using them renders flat.
  static Color gradientStart = brand;
  static Color gradientEnd = brand;

  /// Accent – Warm coral-orange (PRs, calories, active dot, streaks)
  static const Color accent = Color(0xFFF97316);
  static const Color accentLight = Color(0xFFFB923C);

  /// Old name kept for compatibility (the app no longer uses volt).
  static const Color neonVolt = brand;

  /// Minimalist monochrome & ring tokens
  static const Color ringAmber = Color(0xFFF59E0B);
  static const Color premium = Color(0xFFF59E0B);
  static const Color iconChip = Color(0xFF1A2131);
  static const Color barDim = Color(0xFF2E3A52);
  static const Color barMuted = Color(0xFF1F2738);
  // Programme tones: deep, flat tints (start == end, so no gradient shows)
  // that give each programme its own identity. White text on each is about
  // 15:1, and the blue action button still stands out on them.
  /// Subtle deep-navy top glow for the app background in dark mode.
  /// Change this single color to update the top tint across all pages.
  static const Color darkBackgroundTopGlow = Color(0xFF10223D);

  /// Shared full-screen background decoration (subtle top gradient in dark
  /// mode, flat surface in light mode).
  static BoxDecoration appBackgroundDecoration({required bool isDark}) {
    if (!isDark) {
      return const BoxDecoration(color: lightBackground);
    }
    return const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          darkBackgroundTopGlow,
          darkBackground,
          darkBackground,
        ],
        stops: [0.0, 0.42, 1.0],
      ),
    );
  }

  /// Navy: Muscle building (and generic dark hero cards).
  static const Color heroTealStart = Color(0xFF0E1E36);
  static const Color heroTealMid = Color(0xFF0E1E36);
  /// Warm brown: Weight loss.
  static const Color coralStart = Color(0xFF2E1F1A);
  static const Color coralEnd = Color(0xFF2E1F1A);
  /// Deep green: Beginner.
  static const Color heroGreen = Color(0xFF17271F);
  /// Deep violet: Strength and challenges.
  static const Color heroPurple = Color(0xFF221D33);

  /// Light-mode versions of the programme tones: soft tints that take dark
  /// text, so programme cards don't sit as heavy dark blocks on a white page.
  static const Color heroTealSoft = Color(0xFFE4ECFA);
  static const Color coralSoft = Color(0xFFFBEBE3);
  static const Color heroGreenSoft = Color(0xFFE3F3EA);
  static const Color heroPurpleSoft = Color(0xFFEDE9FA);

  /// The soft light-mode tint for a deep programme tone.
  static Color softTone(Color deep) {
    if (deep == heroTealStart || deep == heroTealMid) return heroTealSoft;
    if (deep == coralStart || deep == coralEnd) return coralSoft;
    if (deep == heroGreen) return heroGreenSoft;
    if (deep == heroPurple) return heroPurpleSoft;
    return Color.lerp(deep, Colors.white, 0.88)!;
  }

  /// Text/icons placed ON the [primary] fill: white. Name kept for
  /// compatibility.
  static Color onMint = Colors.white;

  /// Soft tint of the action colour (icon badges, selected chip, soft tile).
  static Color primarySoft = brandSoftDark;

  /// Dark ink for text on LIGHT fills (gold Pro button, amber, light plates, inverted dark CTAs).
  static const Color inkOnLight = Color(0xFF141518);

  /// Soft icy tint for text/icons on surfaces that are ALWAYS dark (splash,
  /// video overlays, dark hero cards) regardless of theme.
  static const Color primaryOnDark = Color(0xFFE5E7EB);

  /// Crisp off-white primary text/icons on dark-mode cards (15.9:1 on darkSurface).
  static const Color darkPrimaryText = Color(0xFFF4F5F7);

  /// Metric identity colours (Today's Snapshot, diet rings, header chips).
  /// Use these for tints (`.withValues(alpha: 0.12)`); for icons, arcs and
  /// text use [calorieText] / [waterText], which adapt to the theme.
  static const Color calorie = Color(0xFFF97316); // warm orange – calories / streak
  static const Color water = Color(0xFF0EA5E9);   // clean cyan – hydration

  /// Extra category colour (fats, drop sets, misc. menu icons).
  static const Color violet = Color(0xFF8B5CF6);

  /// Readable text/icon colour for any solid fill: dark ink on light fills
  /// (gold, amber), white on darker ones.
  static Color onColor(Color background) =>
      background.computeLuminance() > 0.4 ? inkOnLight : Colors.white;

  /// Brighter secondary text for dark surfaces (readable on `surface`).
  static const Color textMuted = Color(0xFFB5B7BD);

  /// Old name kept for callers: a FLAT fill of [primary] (both stops equal).
  static LinearGradient get mintGradient =>
      LinearGradient(colors: [primary, primary]);

  /// Success – Emerald (completed sets, goals met).
  static const Color success = Color(0xFF22C55E);
  static const Color successLight = Color(0xFF4ADE80);
  /// Deep emerald for text on white / 'done' fills (white on it: 5.5:1).
  static const Color successDark = Color(0xFF047857);
  /// Very dark emerald tint behind 'completed' chips on dark hero cards.
  static const Color successDeep = Color(0xFF0F3D2E);
  /// Near-white emerald for text on [successDeep].
  static const Color successOnDeep = Color(0xFFE6F7EF);

  /// Warning
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFBBF24);

  /// Error
  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFF87171);

  /// Info
  static const Color info = Color(0xFF0EA5E9);

  // ═══════════════════════════════════════
  // LIGHT THEME (Pulsemind off-white + black pills)
  // ═══════════════════════════════════════
  static const Color lightBackground = Color(0xFFF5F6F8);
  static const Color lightBackgroundDark = Color(0xFFEBEDF1);
  static const Color lightBackgroundLight = Color(0xFFFFFFFF);

  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceDark = Color(0xFFF0F1F4);
  static const Color lightSurfaceLight = Color(0xFFF9FAFB);

  static const Color lightTextPrimary = Color(0xFF141518);
  static const Color lightTextSecondary = Color(0xFF525660);
  static const Color lightTextTertiary = Color(0xFF6B707B);
  static const Color lightTextDisabled = Color(0xFFD1D5DB);

  static const Color lightDivider = Color(0xFFE5E7EB);

  /// Deep obsidian ink that stays crisp on white or off-white cards (18.1:1).
  /// Used for light-mode text buttons and outlines.
  static const Color lightPrimaryText = Color(0xFF141518);

  /// Status colours that stay readable as TEXT on white / off-white (>= 4.8:1).
  /// The bright [success] / [warning] / [info] are fills and dark-mode text.
  static const Color lightSuccessText = Color(0xFF047857);
  static const Color lightWarningText = Color(0xFF92400E);
  static const Color lightInfoText = Color(0xFF0369A1);
  static const Color darkInfoText = Color(0xFF38BDF8);

  /// Whisper-soft card shadow for light mode (borderless Pulsemind elevation).
  static const List<BoxShadow> lightCardShadow = [
    BoxShadow(color: Color(0x0D141518), blurRadius: 20, offset: Offset(0, 6)),
    BoxShadow(color: Color(0x06141518), blurRadius: 3, offset: Offset(0, 1)),
  ];

  // ═══════════════════════════════════════
  // DARK THEME (Deep navy: page, cards and the brand blue share one
  // blue undertone)
  // ═══════════════════════════════════════
  static const Color darkBackground = Color(0xFF0A0E15);
  static const Color darkBackgroundDark = Color(0xFF06090E);
  static const Color darkBackgroundLight = Color(0xFF0F1520);

  static const Color darkSurface = Color(0xFF121824);
  static const Color darkSurfaceDark = Color(0xFF1A2131);
  static const Color darkSurfaceLight = Color(0xFF222B3D);

  static const Color darkTextPrimary = Color(0xFFF8F9FA);
  // Cool greys to match the navy (≥ 5.7:1 on cards, ≥ 4.5:1 everywhere).
  static const Color darkTextSecondary = Color(0xFFA3ABBA);
  static const Color darkTextTertiary = Color(0xFF8A93A6);
  static const Color darkTextDisabled = Color(0xFF4A5366);

  static const Color darkDivider = Color(0xFF1F2738);

  // ═══════════════════════════════════════
  // DYNAMIC THEME COLORS (updated at runtime)
  // ═══════════════════════════════════════
  // Start values are overwritten by updateTheme() before the first frame.
  static Color background = darkBackground;
  static Color backgroundDark = darkBackgroundDark;
  static Color backgroundLight = darkBackgroundLight;
  static Color surface = darkSurface;
  static Color surfaceDark = darkSurfaceDark;
  static Color surfaceLight = darkSurfaceLight;
  static Color textPrimary = darkTextPrimary;
  static Color textSecondary = darkTextSecondary;
  static Color textTertiary = darkTextTertiary;
  static Color textDisabled = darkTextDisabled;
  static Color divider = darkDivider;

  /// Accent text/icons on theme surfaces: light blue in dark, deep blue in light.
  static Color primaryText = brandTextDark;

  /// Green / amber / blue for status TEXT on theme surfaces (dark in light
  /// mode, bright in dark mode).
  static Color successText = lightSuccessText;
  static Color warningText = lightWarningText;
  static Color infoText = lightInfoText;

  /// Calorie / water colour for icons, rings and text on theme surfaces
  /// (coral 6.0:1 and sky 7.9:1 on dark cards; deeper shades on white).
  static Color calorieText = const Color(0xFFC2410C);

  /// Red / coral for TEXT on theme surfaces. The [error] and [accent] fills
  /// are only 3.8:1 and 2.8:1 on white, so text uses these instead.
  static Color errorText = const Color(0xFFB91C1C);
  static Color accentText = const Color(0xFFC2410C);
  static Color violetText = const Color(0xFF6D28D9);
  static Color waterText = const Color(0xFF0369A1);

  /// Neutral circle behind icons / empty ring tracks. Dark grey in dark mode,
  /// light grey in light mode (the fixed [iconChip] is dark-mode only).
  static Color chipBackground = lightSurfaceDark;

  /// Card shadow for the current theme (empty in dark mode).
  static List<BoxShadow> cardShadow = lightCardShadow;

  /// Call this whenever the theme mode changes
  /// True while the dark theme is on (set by [updateTheme]).
  static bool isDark = true;

  static void updateTheme(bool isDarkMode) {
    isDark = isDarkMode;
    if (isDarkMode) {
      background = darkBackground;
      backgroundDark = darkBackgroundDark;
      backgroundLight = darkBackgroundLight;
      surface = darkSurface;
      surfaceDark = darkSurfaceDark;
      surfaceLight = darkSurfaceLight;
      textPrimary = darkTextPrimary;
      textSecondary = darkTextSecondary;
      textTertiary = darkTextTertiary;
      textDisabled = darkTextDisabled;
      divider = darkDivider;
      primary = brand;
      primaryDark = brandPressed;
      onMint = Colors.white;
      primarySoft = brandSoftDark;
      gradientStart = brand;
      gradientEnd = brand;
      primaryText = brandTextDark;
      successText = successLight;
      warningText = ringAmber;
      infoText = darkInfoText;
      calorieText = calorie;
      waterText = const Color(0xFF38BDF8);
      errorText = errorLight;
      accentText = accent;
      violetText = const Color(0xFFA78BFA);
      chipBackground = iconChip;
      cardShadow = const [];
    } else {
      background = lightBackground;
      backgroundDark = lightBackgroundDark;
      backgroundLight = lightBackgroundLight;
      surface = lightSurface;
      surfaceDark = lightSurfaceDark;
      surfaceLight = lightSurfaceLight;
      textPrimary = lightTextPrimary;
      textSecondary = lightTextSecondary;
      textTertiary = lightTextTertiary;
      textDisabled = lightTextDisabled;
      divider = lightDivider;
      primary = brand;
      primaryDark = brandPressed;
      onMint = Colors.white;
      primarySoft = brandSoftLight;
      gradientStart = brand;
      gradientEnd = brand;
      primaryText = brandTextLight;
      successText = lightSuccessText;
      warningText = lightWarningText;
      infoText = lightInfoText;
      calorieText = const Color(0xFFC2410C);
      waterText = const Color(0xFF0369A1);
      errorText = const Color(0xFFB91C1C);
      accentText = const Color(0xFFC2410C);
      violetText = const Color(0xFF6D28D9);
      chipBackground = lightSurfaceDark;
      cardShadow = lightCardShadow;
    }

    // Sync legacy aliases
    _syncLegacy(isDarkMode);
  }

  static void _syncLegacy(bool isDarkMode) {
    // 'black' = background color; 'white' = primary text color — both adapt to theme
    black    = isDarkMode ? darkBackground  : lightBackground;
    black54  = isDarkMode ? const Color.fromARGB(138, 18, 19, 20) : const Color.fromARGB(138, 245, 246, 242);
    black87  = isDarkMode ? const Color.fromARGB(222, 18, 19, 20) : const Color.fromARGB(222, 245, 246, 242);
    white    = isDarkMode ? darkTextPrimary  : lightTextPrimary;
    white70  = isDarkMode ? darkTextSecondary : lightTextSecondary;
    white2   = isDarkMode ? darkTextTertiary  : lightTextTertiary;
    darkGrey = isDarkMode ? darkBackgroundLight : lightSurfaceDark;
    grey     = isDarkMode ? darkTextTertiary    : lightTextTertiary;
    lighGrey = isDarkMode ? darkTextSecondary   : lightTextSecondary;
    grey3    = isDarkMode ? darkSurface  : lightSurface;
    limerGreen2   = primary;
    drinkDarkGrey = isDarkMode ? darkSurfaceDark : lightSurfaceDark;
    grey2         = isDarkMode ? darkTextTertiary : lightTextTertiary;
    brightThemeGrey = isDarkMode ? darkTextSecondary : lightTextSecondary;
    secondary     = accent;
    secondaryDark = accentLight;
    secondaryLight = accentLight;
  }

  // ═══════════════════════════════════════
  // LEGACY ALIASES (backward compatibility)
  // ═══════════════════════════════════════
  static Color black = lightBackground;
  static Color black54 = const Color.fromARGB(138, 245, 246, 242);
  static Color black87 = const Color.fromARGB(222, 245, 246, 242);
  static Color white = lightTextPrimary;          // adapts: dark bg→white text, light bg→dark text
  static Color white70 = lightTextSecondary;
  static Color white2 = lightTextTertiary;
  static Color darkGrey = lightSurfaceDark;
  static Color grey = lightTextTertiary;
  static Color lighGrey = lightTextSecondary;
  static Color grey3 = lightSurface;
  static Color limerGreen2 = primary;
  static Color drinkDarkGrey = lightSurfaceDark;
  static Color grey2 = lightTextTertiary;
  static Color brightThemeGrey = lightTextSecondary;
  // secondary / secondaryDark kept for backward compat — mapped to accent
  static Color secondary = accent;
  static Color secondaryDark = accentLight;
  static Color secondaryLight = accentLight;

  // ═══════════════════════════════════════
  // UTILITY ALIASES
  // ═══════════════════════════════════════
  static const Color red = error;
  static const Color yellow = warning;
  static const Color blue = info;
  static const Color orange = accent;
  static const Color orange2 = Color.fromARGB(67, 249, 115, 22);
  static Color get limeGreen => primary;
  static const Color limeGreenOp = Color.fromARGB(60, 20, 21, 24);

  // Overlays
  static Color overlay = const Color.fromARGB(160, 0, 0, 0);
  static Color overlayLight = const Color.fromARGB(100, 0, 0, 0);
}

extension HexColor on Color {
  static Color fromHex(String hexColorString) {
    hexColorString = hexColorString.replaceAll('#', '');
    if (hexColorString.length == 6) {
      hexColorString = 'FF$hexColorString';
    }
    return Color(int.parse(hexColorString, radix: 16));
  }
}

/// App Theme — centralized Material ColorScheme + Gradients
class AppTheme {
  // ── LIGHT COLOR SCHEME ──
  static const ColorScheme lightColorScheme = ColorScheme.light(
    primary: ColorManager.brand,
    onPrimary: Colors.white,
    secondary: ColorManager.accent,
    onSecondary: Colors.white,
    surface: ColorManager.lightSurface,
    onSurface: ColorManager.lightTextPrimary,
    error: ColorManager.error,
    onError: Colors.white,
    brightness: Brightness.light,
    tertiary: ColorManager.success,
    onTertiary: Colors.white,
    surfaceTint: Colors.transparent,
  );

  // ── DARK COLOR SCHEME ──
  static const ColorScheme darkColorScheme = ColorScheme.dark(
    primary: ColorManager.brand,
    onPrimary: Colors.white,
    secondary: ColorManager.accent,
    onSecondary: Colors.white,
    surface: ColorManager.darkSurface,
    onSurface: ColorManager.darkTextPrimary,
    error: ColorManager.error,
    onError: Colors.white,
    brightness: Brightness.dark,
    tertiary: ColorManager.success,
    onTertiary: Colors.white,
  );

  /// Legacy default → now points to light
  static const ColorScheme colorScheme = lightColorScheme;

  // ── GRADIENTS ──
  /// Flat (both stops equal): the app uses no gradients.
  static LinearGradient get primaryGradient => LinearGradient(
        colors: [ColorManager.primary, ColorManager.primary],
      );

  /// Flat graphite (both stops equal).
  static const LinearGradient heroGradient = LinearGradient(
    colors: [ColorManager.heroTealStart, ColorManager.heroTealStart],
  );

  static const LinearGradient secondaryGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [ColorManager.accent, ColorManager.accentLight],
  );

  static const LinearGradient successGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [ColorManager.success, ColorManager.successLight],
  );
}
