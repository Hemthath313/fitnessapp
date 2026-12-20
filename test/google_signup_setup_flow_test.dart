import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:fitness_app/presentation/auth/pages/auth_page.dart';
import 'package:fitness_app/presentation/auth/pages/profile_setup_flow.dart';
import 'package:fitness_app/presentation/auth/providers/auth_provider.dart';
import 'package:fitness_app/presentation/home/providers/home_provider.dart';
import 'package:fitness_app/presentation/main/pages/main_page.dart';
import 'package:fitness_app/utils/managers/string_manager.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:fitness_app/utils/units.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A signed-in Google user: email already verified, no profile yet.
class _GoogleUser implements User {
  @override
  bool get emailVerified => true;
  @override
  String get uid => 'google_new_user';
  @override
  String? get email => 'new@gmail.com';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void _viewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 932);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Future<void> _continue(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('profile_setup_continue')));
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Units.setForTesting(false);
    ProfileSetupFlow.debugTestRunDone = true; // keep the debug hook out
    ProfileSetupFlow.finishing = false;
  });

  testWidgets(
      'Google sign-up: saving inside AuthPage still opens "Your plan is ready" '
      '(the dashboard does not replace the flow first)', (tester) async {
    _viewport(tester);

    final auth = AuthProvider(autoInitialize: false)
      ..userOverrideForTesting = _GoogleUser()
      ..userIdOverrideForTesting = 'google_new_user'
      ..hasAgeParameterOverrideForTesting = false; // no profile yet
    var saved = false;
    auth.onAddUserDataForTesting = ({
      required email,
      required name,
      required surname,
      required age,
      required height,
      required weight,
      required gender,
      required activity,
      required bmr,
      required goal,
      required bmi,
    }) async {
      saved = true;
      // From here AuthProvider reports the profile as complete.
      auth.hasAgeParameterOverrideForTesting = null;
    };

    final router = GoRouter(
      initialLocation: '/auth',
      routes: [
        GoRoute(path: '/auth', builder: (_, __) => const AuthPage()),
        GoRoute(
          path: Routes.planReadyRoute,
          builder: (_, __) => const Scaffold(body: Text('PLAN_READY')),
        ),
      ],
    );

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<HomeProvider>(create: (_) => HomeProvider()),
      ],
      child: ScreenUtilInit(
        designSize: const Size(430, 932),
        minTextAdapt: true,
        builder: (context, _) => MaterialApp.router(routerConfig: router),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 500));

    // AuthPage shows the setup flow for a new Google user.
    expect(find.byType(ProfileSetupFlow), findsOneWidget);

    await tester.enterText(find.byKey(const Key('profile_setup_name')), 'Neha');
    await tester.pump();
    await _continue(tester);
    await tester.tap(find.byKey(const Key('profile_setup_gender_female')));
    await tester.pump(const Duration(milliseconds: 800));
    await _continue(tester); // age
    await _continue(tester); // height
    await _continue(tester); // weight
    await tester.tap(find.byKey(Key('profile_setup_goal_${StringsManager.lose}')));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.tap(find.byKey(
        Key('profile_setup_activity_${StringsManager.activityLightHint}')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('profile_setup_continue')));

    // Saved and marked complete, but the flow (not the dashboard) stays.
    await tester.pump(const Duration(milliseconds: 200));
    expect(saved, isTrue);
    expect(auth.hasAgeParameter, isTrue);
    expect(find.byKey(const Key('profile_setup_building')), findsOneWidget);
    expect(find.byType(MainPage), findsNothing);

    // Then "Your plan is ready" opens.
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('PLAN_READY'), findsOneWidget);
    expect(find.byType(MainPage), findsNothing);

    // The hold is released shortly after.
    await tester.pump(const Duration(seconds: 1));
    expect(ProfileSetupFlow.finishing, isFalse);
  });
}
