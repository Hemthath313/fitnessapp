import 'package:fitness_app/presentation/theme/providers/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ThemeProvider> load(WidgetTester tester) async {
    final p = ThemeProvider();
    await tester.pumpAndSettle();
    return p;
  }

  testWidgets('new installs start in dark mode, even on a light phone',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    final p = await load(tester);
    expect(p.choice, ThemeChoice.dark);
    expect(p.isDarkMode, isTrue);
    expect(p.themeMode, ThemeMode.dark);
    p.dispose();
  });

  testWidgets('System still follows the phone when picked', (tester) async {
    SharedPreferences.setMockInitialValues({'theme_choice': 'system'});
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    final p = await load(tester);
    expect(p.choice, ThemeChoice.system);
    expect(p.isDarkMode, isFalse);
    p.dispose();
  });

  testWidgets('people who flipped the old Dark mode switch keep it',
      (tester) async {
    SharedPreferences.setMockInitialValues({'theme_mode': false});
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    final p = await load(tester);
    expect(p.choice, ThemeChoice.light);
    expect(p.isDarkMode, isFalse);
    p.dispose();
  });

  testWidgets('a fixed choice is saved and ignores the phone', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    final p = await load(tester);
    expect(p.isDarkMode, isTrue);

    final done = p.setChoice(ThemeChoice.light);
    await tester.pump(const Duration(milliseconds: 700));
    await done;
    expect(p.isDarkMode, isFalse);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('theme_choice'), 'light');
    p.dispose();
  });
}
