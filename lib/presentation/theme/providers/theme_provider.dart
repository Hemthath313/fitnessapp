import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the user picked in Settings → Theme.
enum ThemeChoice { system, light, dark }

/// App theme: Dark by default (the app is designed dark-first). Users can
/// pick Light, or System to follow the phone, in Settings.
///
/// [isDarkMode] is always the theme actually on screen, so the rest of the
/// app (ColorManager, status bar) never has to know about "System".
class ThemeProvider extends ChangeNotifier with WidgetsBindingObserver {
  /// Old bool key from the Dark mode switch: only written when the user
  /// flipped it, so if it exists we keep their explicit choice.
  static const String _legacyKey = 'theme_mode';
  static const String _choiceKey = 'theme_choice';

  ThemeChoice _choice = ThemeChoice.dark;
  late bool _isDarkMode = _resolveDark();

  ThemeProvider() {
    ColorManager.updateTheme(_isDarkMode);
    WidgetsBinding.instance.addObserver(this);
    _loadThemePreference();
  }

  ThemeChoice get choice => _choice;

  /// The theme actually shown right now.
  bool get isDarkMode => _isDarkMode;

  ThemeMode get themeMode => _isDarkMode ? ThemeMode.dark : ThemeMode.light;

  bool _isProcessing = false;
  bool get isProcessing => _isProcessing;

  bool _resolveDark() {
    switch (_choice) {
      case ThemeChoice.light:
        return false;
      case ThemeChoice.dark:
        return true;
      case ThemeChoice.system:
        return WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark;
    }
  }

  /// Re-applies the theme; returns true when light/dark actually changed.
  bool _apply() {
    final dark = _resolveDark();
    if (dark == _isDarkMode) return false;
    _isDarkMode = dark;
    ColorManager.updateTheme(_isDarkMode);
    return true;
  }

  /// A phone light/dark switch that arrived while the app was in use.
  bool _pendingSystemChange = false;

  /// The phone switched light/dark (quick toggle, or auto night mode).
  ///
  /// A theme change rebuilds every screen, so if it happens on its own while
  /// the app is in use (e.g. at sunset mid-workout) it waits until the app is
  /// next left and reopened. Pulling down the quick settings already takes
  /// the app out of "resumed", so a manual toggle applies at once.
  @override
  void didChangePlatformBrightness() {
    if (_choice != ThemeChoice.system) return;
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      _pendingSystemChange = true;
      return;
    }
    if (_apply()) notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !_pendingSystemChange) return;
    _pendingSystemChange = false;
    if (_choice == ThemeChoice.system && _apply()) notifyListeners();
  }

  /// Called from Settings.
  Future<void> setChoice(ThemeChoice choice) async {
    if (choice == _choice) return;
    final willChange = () {
      final old = _choice;
      _choice = choice;
      final dark = _resolveDark();
      _choice = old;
      return dark != _isDarkMode;
    }();

    if (willChange) {
      // Short loader so the whole-app repaint doesn't flash.
      _isProcessing = true;
      notifyListeners();
      await Future.delayed(const Duration(milliseconds: 600));
    }
    _choice = choice;
    _pendingSystemChange = false;
    _apply();
    await _saveThemePreference();
    _isProcessing = false;
    notifyListeners();
  }

  /// Kept for older callers: flips to a fixed Light/Dark.
  Future<void> toggleTheme() =>
      setChoice(_isDarkMode ? ThemeChoice.light : ThemeChoice.dark);

  /// Kept for older callers: sets a fixed Light/Dark.
  Future<void> setThemeMode(bool isDark) =>
      setChoice(isDark ? ThemeChoice.dark : ThemeChoice.light);

  Future<void> _loadThemePreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_choiceKey);
      final legacy = prefs.getBool(_legacyKey);
      if (saved != null) {
        _choice = ThemeChoice.values.firstWhere(
          (c) => c.name == saved,
          orElse: () => ThemeChoice.dark,
        );
      } else if (legacy != null) {
        _choice = legacy ? ThemeChoice.dark : ThemeChoice.light;
      } else {
        // Never picked a theme: dark-first default.
        _choice = ThemeChoice.dark;
      }
      _apply();
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading theme preference: $e');
    }
  }

  Future<void> _saveThemePreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_choiceKey, _choice.name);
    } catch (e) {
      debugPrint('Error saving theme preference: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
