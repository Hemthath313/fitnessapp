import 'package:fitness_app/utils/managers/radius_manager.dart';
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:fitness_app/utils/managers/app_font.dart';
import 'package:provider/provider.dart';
import '../presentation/auth/providers/auth_provider.dart';
import '../presentation/consumption/providers/consumption_provider.dart';
import '../presentation/in_app_purchases/providers/subscription_provider.dart';
import '../presentation/home/providers/home_provider.dart';
import '../presentation/settings/providers/settings_provider.dart';
import '../presentation/profile/providers/profile_provider.dart';
import '../presentation/home/providers/statistics_provider.dart';
import '../presentation/workouts/providers/workout_provider.dart';
import '../presentation/theme/providers/theme_provider.dart';
import '../presentation/transformation_plans/providers/transformation_provider.dart';

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  TextTheme _buildTextTheme(Color primary, Color secondary) {
    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: AppFonts.displayFamily,
        fontSize: AppType.numeral.sp,
        fontWeight: FontWeight.w700,
        color: primary,
        letterSpacing: -0.3,
      ),
      displayMedium: TextStyle(
        fontFamily: AppFonts.displayFamily,
        fontSize: AppType.display.sp,
        fontWeight: FontWeight.w700,
        color: primary,
        letterSpacing: -0.2,
      ),
      headlineMedium: TextStyle(
        fontFamily: AppFonts.displayFamily,
        fontSize: AppType.headline.sp,
        fontWeight: FontWeight.w700,
        color: primary,
      ),
      titleLarge: TextStyle(
        fontFamily: AppFonts.family,
        fontSize: AppType.title.sp,
        fontWeight: FontWeight.w700,
        color: primary,
      ),
      titleMedium: TextStyle(
        fontFamily: AppFonts.family,
        fontSize: AppType.bodyLarge.sp,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      bodyLarge: TextStyle(
        fontFamily: AppFonts.family,
        fontSize: AppType.bodyLarge.sp,
        color: primary,
      ),
      bodyMedium: TextStyle(
        fontFamily: AppFonts.family,
        fontSize: AppType.body.sp,
        color: primary,
      ),
      bodySmall: TextStyle(
        fontFamily: AppFonts.family,
        fontSize: AppType.caption.sp,
        color: secondary,
      ),
      labelLarge: TextStyle(
        fontFamily: AppFonts.family,
        fontSize: AppType.body.sp,
        fontWeight: FontWeight.w700,
        color: primary,
      ),
    );
  }

  /// Build the light theme with modern fitness colors
  ThemeData _buildLightTheme() {
    return ThemeData(
      useMaterial3: true,
      fontFamily: AppFonts.family,
      textTheme: _buildTextTheme(
        ColorManager.lightTextPrimary,
        ColorManager.lightTextSecondary,
      ),
      colorScheme: AppTheme.lightColorScheme,
      scaffoldBackgroundColor: ColorManager.lightBackground,

      // AppBar Theme
      appBarTheme: AppBarTheme(
        backgroundColor: ColorManager.lightBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        iconTheme: const IconThemeData(color: ColorManager.lightTextPrimary),
        titleTextStyle: TextStyle(
          color: ColorManager.lightTextPrimary,
          fontSize: 20.sp,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),

      // Card Theme (crisp block-based borders across all screens)
      cardTheme: CardThemeData(
        color: ColorManager.lightSurface,
        elevation: 0,
        shadowColor: const Color(0x140F172A),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: const BorderSide(color: ColorManager.lightDivider, width: 1),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),

      // Elevated Button Theme (>= 48dp touch target)
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ColorManager.primary,
          foregroundColor: ColorManager.onMint,
          elevation: 0,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          textStyle: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
      ),

      // Text Button Theme
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: ColorManager.lightPrimaryText,
          textStyle: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // Outlined Button Theme
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ColorManager.lightPrimaryText,
          side: const BorderSide(color: ColorManager.lightPrimaryText, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          textStyle: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // Input Decoration Theme
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ColorManager.lightSurfaceLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.tile),
          borderSide: const BorderSide(color: ColorManager.lightDivider, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.tile),
          borderSide: const BorderSide(color: ColorManager.lightDivider, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.tile),
          borderSide: const BorderSide(color: ColorManager.lightPrimaryText, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.tile),
          borderSide: const BorderSide(color: ColorManager.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.tile),
          borderSide: const BorderSide(color: ColorManager.error, width: 1.8),
        ),
        labelStyle: TextStyle(color: ColorManager.lightTextSecondary),
        hintStyle: TextStyle(color: ColorManager.lightTextTertiary),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),

      // Bottom Navigation Bar Theme
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: ColorManager.lightSurface,
        selectedItemColor: ColorManager.lightPrimaryText,
        unselectedItemColor: ColorManager.lightTextTertiary,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal),
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),

      // Icon Theme
      iconTheme: const IconThemeData(
        color: ColorManager.lightTextPrimary,
        size: 24,
      ),

      // Divider Theme
      dividerTheme: DividerThemeData(
        color: ColorManager.lightTextTertiary.withValues(alpha: 0.2),
        thickness: 1,
        space: 1,
      ),

      // Chip Theme
      chipTheme: ChipThemeData(
        backgroundColor: ColorManager.lightSurfaceDark,
        selectedColor: ColorManager.primary,
        labelStyle: TextStyle(color: ColorManager.lightTextPrimary),
        secondaryLabelStyle: TextStyle(color: ColorManager.onMint),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),

      // Dialog Theme
      dialogTheme: DialogThemeData(
        backgroundColor: ColorManager.lightSurface,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        titleTextStyle: TextStyle(
          color: ColorManager.lightTextPrimary,
          fontSize: 20.sp,
          fontWeight: FontWeight.bold,
        ),
        contentTextStyle: TextStyle(
          color: ColorManager.lightTextSecondary,
          fontSize: 16.sp,
        ),
      ),

      // Bottom Sheet Theme
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: ColorManager.lightSurface,
        elevation: 8,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),

      // Snackbar Theme
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ColorManager.lightSurface,
        contentTextStyle: TextStyle(color: ColorManager.lightTextPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        behavior: SnackBarBehavior.floating,
      ),

      // Progress Indicator Theme
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: ColorManager.primary,
        linearTrackColor: ColorManager.lightSurfaceDark,
      ),

      // Floating Action Button Theme
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: ColorManager.primary,
        foregroundColor: ColorManager.onMint,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }

  /// Build the dark theme with modern fitness colors
  ThemeData _buildDarkTheme() {
    return ThemeData(
      useMaterial3: true,
      fontFamily: AppFonts.family,
      textTheme: _buildTextTheme(
        ColorManager.darkTextPrimary,
        ColorManager.darkTextSecondary,
      ),
      colorScheme: AppTheme.darkColorScheme,
      scaffoldBackgroundColor: ColorManager.darkBackground,

      // AppBar Theme
      appBarTheme: AppBarTheme(
        backgroundColor: ColorManager.darkBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        iconTheme: const IconThemeData(color: ColorManager.darkTextPrimary),
        titleTextStyle: TextStyle(
          color: ColorManager.darkTextPrimary,
          fontSize: 20.sp,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.3,
        ),
      ),

      // Card Theme (crisp block-based slate borders in Dark Mode)
      cardTheme: CardThemeData(
        color: ColorManager.darkSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: const BorderSide(color: ColorManager.darkDivider, width: 1),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),

      // Elevated Button Theme (>= 48dp touch target)
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ColorManager.primary,
          foregroundColor: ColorManager.onMint,
          elevation: 0,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          textStyle: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
      ),

      // Text Button Theme (uses darkPrimaryText for crisp contrast on dark surfaces)
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: ColorManager.darkPrimaryText,
          textStyle: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // Outlined Button Theme
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ColorManager.darkPrimaryText,
          side: const BorderSide(color: ColorManager.darkPrimaryText, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          textStyle: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // Input Decoration Theme
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ColorManager.darkSurfaceDark,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.tile),
          borderSide: const BorderSide(color: ColorManager.darkDivider, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.tile),
          borderSide: const BorderSide(color: ColorManager.darkDivider, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.tile),
          borderSide: const BorderSide(color: ColorManager.darkPrimaryText, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.tile),
          borderSide: const BorderSide(color: ColorManager.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.tile),
          borderSide: const BorderSide(color: ColorManager.error, width: 1.8),
        ),
        labelStyle: TextStyle(color: ColorManager.darkTextSecondary),
        hintStyle: TextStyle(color: ColorManager.darkTextTertiary),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),

      // Bottom Navigation Bar Theme
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: ColorManager.darkSurface,
        selectedItemColor: ColorManager.darkPrimaryText,
        unselectedItemColor: ColorManager.darkTextTertiary,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),

      // Icon Theme
      iconTheme: const IconThemeData(
        color: ColorManager.darkTextPrimary,
        size: 24,
      ),

      // Divider Theme
      dividerTheme: DividerThemeData(
        color: ColorManager.darkTextTertiary.withValues(alpha: 0.2),
        thickness: 1,
        space: 1,
      ),

      // Chip Theme
      chipTheme: ChipThemeData(
        backgroundColor: ColorManager.darkSurface,
        selectedColor: ColorManager.primary,
        labelStyle: TextStyle(color: ColorManager.darkTextPrimary),
        secondaryLabelStyle: TextStyle(color: ColorManager.onMint),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),

      // Dialog Theme
      dialogTheme: DialogThemeData(
        backgroundColor: ColorManager.darkSurface,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        titleTextStyle: TextStyle(
          color: ColorManager.darkTextPrimary,
          fontSize: 20.sp,
          fontWeight: FontWeight.bold,
        ),
        contentTextStyle: TextStyle(
          color: ColorManager.darkTextSecondary,
          fontSize: 16.sp,
        ),
      ),

      // Bottom Sheet Theme
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: ColorManager.darkSurface,
        elevation: 8,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),

      // Snackbar Theme
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ColorManager.darkSurface,
        contentTextStyle: TextStyle(color: ColorManager.darkTextPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        behavior: SnackBarBehavior.floating,
      ),

      // Progress Indicator Theme
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: ColorManager.primary,
        linearTrackColor: ColorManager.darkSurface,
      ),

      // Floating Action Button Theme
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: ColorManager.primary,
        foregroundColor: ColorManager.onMint,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => SettingsProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => HomeProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => WorkoutProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => ConsumptionProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => ProfileProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => SubscriptionProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => StatisticsProvider(),
        ),
        ChangeNotifierProxyProvider<SubscriptionProvider, TransformationProvider>(
          create: (_) => TransformationProvider(),
          update: (_, sub, transformation) =>
              (transformation ?? TransformationProvider())
                ..attachSubscriptionProvider(sub),
        ),
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(),
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          SystemChrome.setSystemUIOverlayStyle(
            SystemUiOverlayStyle(
              systemNavigationBarColor:
                  themeProvider.isDarkMode ? ColorManager.surface : ColorManager.background,
              systemNavigationBarDividerColor: Colors.transparent,
              systemNavigationBarIconBrightness:
                  themeProvider.isDarkMode ? Brightness.light : Brightness.dark,
              statusBarColor: Colors.transparent,
              statusBarIconBrightness:
                  themeProvider.isDarkMode ? Brightness.light : Brightness.dark,
              statusBarBrightness:
                  themeProvider.isDarkMode ? Brightness.dark : Brightness.light,
            ),
          );
          return ScreenUtilInit(
            designSize: const Size(430, 810),
            minTextAdapt: true,
            splitScreenMode: true,
            builder: (context, child) => Directionality(
              textDirection: TextDirection.ltr,
              child: Stack(
                children: [
                  MaterialApp.router(
                    key: ValueKey(themeProvider.isDarkMode),
                    title: 'Fitness App',
                    debugShowCheckedModeBanner: false,
                    theme: _buildLightTheme(),
                    darkTheme: _buildDarkTheme(),
                    themeMode: themeProvider.themeMode,
                    routerConfig: router,
                    builder: (context, child) {
                      return MediaQuery(
                        data: MediaQuery.of(context).copyWith(
                          textScaler: const TextScaler.linear(1.0), // Clamps system text scale factor to standard size
                        ),
                        child: child!,
                      );
                    },
                  ),
                  if (themeProvider.isProcessing)
                    Container(
                      color: Colors.black.withValues(alpha: 0.7),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(
                              color: ColorManager.primary,
                              strokeWidth: 5,
                            ),
                            const SizedBox(height: 24),
                            Text(
                              'Applying Theme...',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18.sp,
                                fontWeight: FontWeight.bold,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ).animate().fadeIn(duration: 200.ms),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
