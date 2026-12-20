import 'package:fitness_app/data/workout_splits_data.dart';
import 'package:fitness_app/presentation/diet_nutrition/food_screen.dart';
import 'package:fitness_app/model/transformation_plan_model.dart';
import 'package:fitness_app/presentation/auth/pages/profile_setup_flow.dart';
import 'package:fitness_app/presentation/auth/pages/auth_page.dart';
import 'package:fitness_app/presentation/auth/pages/forgot_password_page.dart';
import 'package:fitness_app/presentation/auth/pages/login_or_register_page.dart';
import 'package:fitness_app/presentation/auth/pages/plan_ready_screen.dart';
import 'package:fitness_app/presentation/auth/providers/auth_provider.dart';
import 'package:fitness_app/presentation/boarding/pages/boarding_page.dart';
import 'package:fitness_app/presentation/in_app_purchases/onboarding_paywall.dart';
import 'package:fitness_app/presentation/in_app_purchases/premimum_screen.dart';
import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:fitness_app/presentation/transformation_plans/pages/transformation_hub_screen.dart';
import 'package:fitness_app/presentation/transformation_plans/pages/transformation_onboarding_screen.dart';
import 'package:fitness_app/presentation/transformation_plans/pages/transformation_plan_detail_screen.dart';
import 'package:fitness_app/presentation/transformation_plans/pages/transformation_roadmap_screen.dart';
import 'package:fitness_app/presentation/transformation_plans/pages/transformation_progress_screen.dart';
import 'package:fitness_app/presentation/transformation_plans/pages/transformation_weekly_check_in_screen.dart';
import 'package:fitness_app/presentation/transformation_plans/pages/transformation_completion_screen.dart';
import 'package:fitness_app/presentation/transformation_plans/pages/transformation_nutrition_screen.dart';
import 'package:provider/provider.dart';
import 'package:fitness_app/presentation/body_parts/pages/abs.dart';
import 'package:fitness_app/presentation/body_parts/pages/biceps.dart';
import 'package:fitness_app/presentation/body_parts/pages/body_parts.dart';
import 'package:fitness_app/presentation/body_parts/pages/chest.dart';
import 'package:fitness_app/presentation/body_parts/pages/lats.dart';
import 'package:fitness_app/presentation/body_parts/pages/legs.dart';
import 'package:fitness_app/presentation/body_parts/pages/shoulder.dart';
import 'package:fitness_app/presentation/body_parts/pages/triceps.dart';
import 'package:fitness_app/presentation/cardio_workouts/cardio.dart';
import 'package:fitness_app/presentation/challenges/30_days_sixpack.dart';
import 'package:fitness_app/presentation/challenges/daily_challenge.dart';
import 'package:fitness_app/presentation/consumption/pages/drink_page.dart';
import 'package:fitness_app/presentation/consumption/pages/new_meal_page.dart';
import 'package:fitness_app/presentation/diet_nutrition/bulking_diet.dart';
import 'package:fitness_app/presentation/diet_nutrition/cutting_diet/cutting_diet.dart';
import 'package:fitness_app/presentation/diet_nutrition/diet_main.dart';
import 'package:fitness_app/presentation/workouts/pages/choose_plan_screen.dart';
import 'package:fitness_app/presentation/diet_nutrition/maintain_diet/maintain_diet.dart';
import 'package:fitness_app/presentation/email_verification/email_verify.dart';
import 'package:fitness_app/presentation/main/pages/main_page.dart';
import 'package:fitness_app/presentation/post_workout/recovery.dart';
import 'package:fitness_app/presentation/guides/pro_pdf_guides_page.dart';
import 'package:fitness_app/presentation/profile/pages/change_measurements_page.dart';
import 'package:fitness_app/presentation/profile/pages/change_weight_page.dart';
import 'package:fitness_app/presentation/profile/pages/edit_profile_page.dart';
import 'package:fitness_app/presentation/profile/pages/reminders_page.dart';
import 'package:fitness_app/presentation/settings/pages/change_email_page.dart';
import 'package:fitness_app/presentation/settings/pages/change_password_page.dart';
import 'package:fitness_app/presentation/settings/pages/delete_account_page.dart';
import 'package:fitness_app/presentation/splash_screen/splashscreen.dart';
import 'package:fitness_app/presentation/workout_splits/splits/bro_splits.dart';
import 'package:fitness_app/presentation/workout_splits/splits/full_body_split.dart';
import 'package:fitness_app/presentation/workout_splits/splits/ppl_splits.dart';
import 'package:fitness_app/presentation/workout_splits/splits/upper_lower_splits.dart';
import 'package:fitness_app/presentation/workout_splits/workout_splits.dart';
import 'package:fitness_app/presentation/workouts/pages/new_exercise_page.dart';
import 'package:fitness_app/model/workout_session_model.dart';
import 'package:fitness_app/presentation/workout_logs/workout_log_screen.dart';
import 'package:fitness_app/presentation/workout_logs/workout_log_history_page.dart';
import 'package:fitness_app/presentation/workout_logs/workout_session_detail_page.dart';
import 'package:fitness_app/presentation/custom_workouts/workout_session_launcher_page.dart';
import 'package:fitness_app/presentation/workout_logs/exercise_tracker_page.dart';
import 'package:fitness_app/presentation/workout_logs/strength_analytics_page.dart';
import 'package:fitness_app/presentation/profile/pages/monthly_comparison_page.dart';
import 'package:fitness_app/presentation/diet_nutrition/pages/protein_chart_page.dart';
import 'package:fitness_app/presentation/progress/muscle_analytics_page.dart';
import 'package:fitness_app/presentation/challenges/exercise_of_the_week.dart';
import 'package:fitness_app/presentation/ai_coach/workout_generator_screen.dart';
import 'package:fitness_app/utils/managers/string_manager.dart';
import 'package:fitness_app/utils/widgets/page_transition.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class Routes {
  static const String splashScreen = '/';
  static const String boardingRoute = '/boardingRoute';
  static const String mainRoute = '/main';
  static const String loginRoute = '/login';
  static const String authRoute = '/auth';
  static const String cardioRoute = '/cardio';
  static const String bodypartsPage = '/bodypartsPage';
  static const String forgotPasswordRoute = '/forgotPassword';
  static const String changePasswordRoute = '/changePassword';
  static const String changeEmailRoute = '/changeEmail';
  static const String deleteAccRoute = '/deleteAcc';
  static const String newMealRoute = '/newMeal';

  /// The one place to pick a workout plan (starter, builder, split, programme).
  static const String choosePlanRoute = '/choosePlan';

  /// The one place for today's food (Pro): totals, today's plan, food log.
  static const String mealsTodayRoute = '/mealsToday';
  static const String addDataRoute = '/addData';
  static const String planReadyRoute = '/planReady';
  static const String onboardingPaywallRoute = '/onboardingPaywall';
  static const String addWaterRoute = '/addWater';
  static const String addNewExerciseRoute = '/addExercise';
  static const String changeWeightRoute = '/changeWeight';
  static const String changeMeasurementsRoute = '/changeMeasurements';
  static const String editProfileRoute = '/editProfile';
  static const String remindersRoute = '/reminders';
  static const String chestExerciseRoute = '/chestExercises';
  static const String bicepsRoute = '/bicepsExercises';
  static const String tricepsRoute = '/tricepsExercises';
  static const String shouldersRoute = '/shouldersExercises';
  static const String legsRoute = '/legsExercises';
  static const String absRoute = '/absExercises';
  static const String backRoute = '/backRoutes';
  static const String dietRoute = '/diet';
  /// One screen for food and water (calories, macros, water, meal tools).
  static const String foodRoute = '/food';
  static const String bulkingDietRoute = '/bulkingDietRoute';
  static const String cuttingDietRoute = '/cuttingDietRoute';
  static const String maintainDietRoute = '/maintainDietRoute';
  static const String sixPackChallengeRoute = '/sixPackChallenge';
  static const String dailyExerciseRoute = '/dailyExerciseRoute';
  static const String premiumScreen = '/premiumScreen';
  static const String workoutSplitsRoute = '/workoutSplitsRoute';
  static const String emailVerify = 'emailVerify';
  static const String broSplit = '/broSplit';
  static const String pushPullLegsSplit = '/pushPullLegsSplit';
  static const String fullBodySplit = '/fullBodySplit';
  static const String upperLowerSplit = '/upperLowerSplit';
  static const String recoveryRoute = '/recovery';
  static const String proPdfGuidesRoute = '/proPdfGuides';
  static const String workoutLogRoute = '/workoutLog';
  static const String workoutHistoryRoute = '/workoutHistory';
  static const String exerciseOfTheWeekRoute = '/exerciseOfTheWeek';
  static const String workoutGeneratorRoute = '/workoutGenerator';
  static const String monthlyComparisonRoute = '/monthlyComparison';
  static const String proteinChartRoute = '/proteinChart';
  static const String exerciseTracker = '/exerciseTracker';
  static const String strengthAnalyticsRoute = '/strengthAnalytics';
  static const String muscleAnalyticsRoute = '/muscleAnalytics';
  static const String workoutSessionDetailRoute = '/workoutSessionDetail';
  static const String dayWorkoutSessionRoute = '/dayWorkoutSession';
  static const String transformationPlansRoute = '/transformation-plans';
  static const String transformationPlanDetailRoute = '/transformation-plans/detail';
  static const String transformationOnboardingRoute = '/transformation-plans/onboarding';
  static const String transformationRoadmapRoute = '/transformation-plans/roadmap';
  static const String transformationProgressRoute = '/transformation-plans/progress';
  static const String transformationCompletionRoute = '/transformation-plans/completion';
  static const String transformationCheckInRoute = '/transformation-plans/check-in';
  static const String transformationNutritionRoute = '/transformation-plans/nutrition';
}

final GoRouter router = GoRouter(
  initialLocation: Routes.splashScreen,
  redirect: (BuildContext context, GoRouterState state) {
    // Don't redirect from splash screen - let it handle navigation
    if (state.uri.path == Routes.splashScreen) {
      return null;
    }

    // Try to get AuthProvider - if not available yet, allow navigation
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      // Wait for initial auth state to load
      if (authProvider.isLoading) {
        return Routes.splashScreen;
      }

      final user = authProvider.user;
      final hasAgeParameter = authProvider.hasAgeParameter;
      final emailIsVerified = user?.emailVerified ?? false;

      // If user is logged in and has completed profile, redirect away from auth/login pages
      if (user != null && hasAgeParameter == true && emailIsVerified) {
        if (state.uri.path == Routes.loginRoute ||
            state.uri.path == Routes.authRoute ||
            state.uri.path == Routes.boardingRoute) {
          return Routes.mainRoute;
        }
      }

      // If user is logged in but needs to add data
      if (user != null && hasAgeParameter == false && emailIsVerified) {
        if (state.uri.path == Routes.loginRoute ||
            state.uri.path == Routes.authRoute ||
            state.uri.path == Routes.boardingRoute) {
          return Routes.addDataRoute;
        }
      }

      // If user is not logged in, redirect away from protected routes
      if (user == null) {
        if (state.uri.path == Routes.mainRoute) {
          return Routes.boardingRoute;
        }
      }

      return null; // No redirect needed
    } catch (e) {
      // Provider not available yet, allow navigation
      return null;
    }
  },
  routes: [
    GoRoute(
        path: Routes.boardingRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, BoardingPage())),
    GoRoute(
        path: Routes.splashScreen,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, SplashScreen())),
    GoRoute(
        path: Routes.mainRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, MainPage())),
    GoRoute(
        path: Routes.loginRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, LoginPage())),
    GoRoute(
        path: Routes.authRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, AuthPage())),
    GoRoute(
        path: Routes.recoveryRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, PostWorkoutRecoveryPage())),
    GoRoute(
        path: Routes.proPdfGuidesRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, const ProPdfGuidesPage())),
    GoRoute(
        path: Routes.emailVerify,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, VerifyEmailScreen())),
    GoRoute(
        path: Routes.cardioRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, CardioExercisesPage())),
    GoRoute(
      path: Routes.dailyExerciseRoute,
      pageBuilder: (context, state) {
        final day = int.tryParse(state.uri.queryParameters['day'] ?? '1') ?? 1;
        return PageTransitions.buildPageWithSlideTransition(
          state.pageKey,
          DailyExercisePage(
            day: day,
            onComplete: () {},
          ),
        );
      },
    ),
    GoRoute(
        path: Routes.bodypartsPage,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, BodyPartsScreen())),
    GoRoute(
        path: Routes.chestExerciseRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, ChestExercisesPage())),
    GoRoute(
        path: Routes.bicepsRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, BicepsExercisesPage())),
    GoRoute(
        path: Routes.tricepsRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, TricepsExercisesPage())),
    GoRoute(
        path: Routes.shouldersRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, ShoulderExercisesPage())),
    GoRoute(
        path: Routes.legsRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, LegExercisesPage())),
    GoRoute(
        path: Routes.absRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, AbsExercisesPage())),
    GoRoute(
        path: Routes.workoutSplitsRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(state.pageKey,
                WorkoutSplitListPage(workoutSplits: workoutSplits))),
    GoRoute(
        path: Routes.broSplit,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, BroSplitPage())),
    GoRoute(
        path: Routes.fullBodySplit,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, FullBodyPage())),
    GoRoute(
        path: Routes.pushPullLegsSplit,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, PPLPage())),
    GoRoute(
        path: Routes.upperLowerSplit,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, UpperLowerPage())),

    GoRoute(
        path: Routes.sixPackChallengeRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, const SixPackChallengeSelectionScreen())),
    GoRoute(
        path: Routes.backRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, LatExercisesPage())),
    GoRoute(
        path: Routes.foodRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, const FoodScreen())),
    GoRoute(
        path: Routes.dietRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, DietMain())),
    GoRoute(
        path: Routes.bulkingDietRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, BulkingDietScreen())),
    GoRoute(
        path: Routes.cuttingDietRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, CuttingDietScreen())),
    GoRoute(
        path: Routes.maintainDietRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, MaintainDietScreen())),
    GoRoute(
        path: Routes.forgotPasswordRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, ForgotPasswordPage())),
    GoRoute(
        path: Routes.changePasswordRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, ChangePasswordPage())),
    GoRoute(
        path: Routes.changeEmailRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, ChangeEmailPage())),
    GoRoute(
        path: Routes.deleteAccRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, DeleteAccountPage())),

    GoRoute(
        path: Routes.newMealRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, NewMealPage())),
    GoRoute(
        path: Routes.choosePlanRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, const ChoosePlanScreen())),
    GoRoute(
        // "Meals today" now lives on the Food screen (one place to log
        // food); old links to this path land there.
        path: Routes.mealsTodayRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, const FoodScreen())),
    GoRoute(
        path: Routes.addDataRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, const ProfileSetupFlow())),
    GoRoute(
        path: Routes.planReadyRoute,
        // Without the data from the profile form there is nothing to show.
        redirect: (context, state) =>
            state.extra is PlanReadyArgs ? null : Routes.mainRoute,
        pageBuilder: (context, state) {
          final router = GoRouter.of(context);
          final args = state.extra as PlanReadyArgs;
          var leaving = false;
          // Both buttons pass through the one-time onboarding paywall
          // (free users with store plans only), then carry on where the
          // user was heading.
          Future<void> leave({required bool buildWorkout}) async {
            if (leaving) return;
            leaving = true;
            final sub = Provider.of<SubscriptionProvider>(context, listen: false);
            final uid = sub.currentUserId;
            final show = await OnboardingPaywall.shouldShow(
              isPremium: sub.isPremium,
              uid: uid,
              hasPlans: sub.plans.isNotEmpty,
            );
            if (!show) {
              router.go(Routes.mainRoute);
              if (buildWorkout) router.push(Routes.workoutGeneratorRoute);
              return;
            }
            await OnboardingPaywall.markSeen(uid!);
            router.go(
              Routes.onboardingPaywallRoute,
              extra: OnboardingPaywallArgs(
                goal: args.goal,
                calories: args.calories,
                buildWorkout: buildWorkout,
              ),
            );
          }

          return PageTransitions.buildPageWithSlideTransition(
            state.pageKey,
            PlanReadyScreen(
              args: args,
              // Continue → Pro screen (free users, once) → dashboard.
              onContinue: () => leave(buildWorkout: false),
            ),
          );
        }),
    GoRoute(
        path: Routes.onboardingPaywallRoute,
        // Only reachable from the plan screen, with its data.
        redirect: (context, state) =>
            state.extra is OnboardingPaywallArgs ? null : Routes.mainRoute,
        pageBuilder: (context, state) {
          final router = GoRouter.of(context);
          final args = state.extra as OnboardingPaywallArgs;
          return PageTransitions.buildPageWithSlideInFromBottomTransition(
            state.pageKey,
            PremiumScreen(
              onboarding: args,
              onFinish: () {
                router.go(Routes.mainRoute);
                if (args.buildWorkout) router.push(Routes.workoutGeneratorRoute);
              },
            ),
          );
        }),
    GoRoute(
        path: Routes.addWaterRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, DrinkPage())),
    GoRoute(
        path: Routes.addNewExerciseRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, NewExercisePage())),
    GoRoute(
        path: Routes.changeWeightRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, ChangeWeightPage())),
    GoRoute(
        path: Routes.remindersRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, const ReminderSettingsPage())),
    GoRoute(
        path: Routes.editProfileRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, const EditProfilePage())),
    GoRoute(
        path: Routes.changeMeasurementsRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, ChangeMeasurementsPage())),
    GoRoute(
        path: Routes.premiumScreen,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, const PremiumScreen())),
    GoRoute(
        path: Routes.workoutLogRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey,
                // extra: a DateTime (a day tapped in History) or
                // {'date': DateTime, 'day': 'Monday'} ("I already did this").
                WorkoutLogScreen(
                    initialDate: state.extra is DateTime
                        ? state.extra as DateTime
                        : (state.extra is Map
                            ? (state.extra as Map)['date'] as DateTime?
                            : null),
                    planDay: state.extra is Map
                        ? (state.extra as Map)['day'] as String?
                        : null))),
    GoRoute(
        path: Routes.workoutHistoryRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey,
                const WorkoutLogHistoryPage(showBackButton: true))),
    GoRoute(
        path: Routes.exerciseTracker,
        pageBuilder: (context, state) {
          final exerciseName = state.uri.queryParameters['exerciseName'] ?? 'Exercise';
          return PageTransitions.buildPageWithSlideTransition(
              state.pageKey, ExerciseTrackerPage(exerciseName: exerciseName));
        }),
    GoRoute(
        path: Routes.exerciseOfTheWeekRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, const ExerciseOfTheWeekScreen())),
    GoRoute(
        path: Routes.workoutGeneratorRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey,
                WorkoutGeneratorScreen(
                  initialDays:
                      int.tryParse(state.uri.queryParameters['days'] ?? ''),
                ))),
    GoRoute(
        path: Routes.monthlyComparisonRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, const MonthlyComparisonPage())),
    GoRoute(
        path: Routes.proteinChartRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, const ProteinChartPage())),
    GoRoute(
        path: Routes.strengthAnalyticsRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, const StrengthAnalyticsPage())),
    GoRoute(
        path: Routes.muscleAnalyticsRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, const MuscleAnalyticsPage())),
    GoRoute(
        path: Routes.workoutSessionDetailRoute,
        pageBuilder: (context, state) {
          final session = state.extra as WorkoutSession?;
          final sessionId = state.uri.queryParameters['sessionId'];
          return PageTransitions.buildPageWithSlideTransition(
              state.pageKey,
              WorkoutSessionDetailPage(
                session: session,
                sessionId: sessionId,
              ));
        }),
    GoRoute(
        path: Routes.dayWorkoutSessionRoute,
        pageBuilder: (context, state) {
          final extraMap = state.extra is Map
              ? Map<String, dynamic>.from(state.extra as Map)
              : null;
          final extraDay = state.extra is String ? state.extra as String : null;
          final day = state.uri.queryParameters['day'] ??
              extraMap?['dayName']?.toString() ??
              extraDay ??
              'today';
          final workouts = extraMap?['workouts'] as List<dynamic>?;
          final planId = state.uri.queryParameters['planId'] ??
              extraMap?['planId']?.toString();
          final planDay = int.tryParse(state.uri.queryParameters['planDay'] ?? '') ??
              (extraMap?['planDay'] as num?)?.toInt();
          return PageTransitions.buildPageWithSlideTransition(
              state.pageKey,
              WorkoutSessionLauncherPage(
                dayName: day,
                initialWorkouts: workouts,
                planId: planId,
                planDay: planDay,
                title: extraMap?['title']?.toString(),
              ));
        }),
    GoRoute(
        path: Routes.transformationPlansRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, const TransformationHubScreen())),
    GoRoute(
        path: Routes.transformationPlanDetailRoute,
        pageBuilder: (context, state) {
          final plan = state.extra is TransformationPlanBlueprint
              ? state.extra as TransformationPlanBlueprint
              : null;
          final planId = state.uri.queryParameters['planId'];
          return PageTransitions.buildPageWithSlideTransition(
              state.pageKey,
              TransformationPlanDetailScreen(
                plan: plan,
                planId: planId,
              ));
        }),
    GoRoute(
        path: Routes.transformationOnboardingRoute,
        pageBuilder: (context, state) {
          final plan = state.extra is TransformationPlanBlueprint
              ? state.extra as TransformationPlanBlueprint
              : null;
          final planId = state.uri.queryParameters['planId'];
          return PageTransitions.buildPageWithSlideTransition(
              state.pageKey,
              TransformationOnboardingScreen(
                plan: plan,
                planId: planId,
              ));
        }),
    GoRoute(
        path: Routes.transformationRoadmapRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, const TransformationRoadmapScreen())),
    GoRoute(
        path: Routes.transformationProgressRoute,
        pageBuilder: (context, state) =>
            PageTransitions.buildPageWithSlideTransition(
                state.pageKey, const TransformationProgressScreen())),
    GoRoute(
        path: Routes.transformationCompletionRoute,
        pageBuilder: (context, state) {
          final completedState = state.extra is UserTransformationState
              ? state.extra as UserTransformationState
              : null;
          return PageTransitions.buildPageWithSlideTransition(
              state.pageKey,
              TransformationCompletionScreen(
                completedState: completedState,
              ));
        }),
    GoRoute(
        path: Routes.transformationCheckInRoute,
        pageBuilder: (context, state) {
          final weekNumber = state.extra is int
              ? state.extra as int
              : int.tryParse(state.uri.queryParameters['week'] ?? '');
          return PageTransitions.buildPageWithSlideTransition(
              state.pageKey,
              TransformationWeeklyCheckInScreen(
                weekNumber: weekNumber,
              ));
        }),
    GoRoute(
        path: Routes.transformationNutritionRoute,
        pageBuilder: (context, state) {
          final dayNumber = state.extra is int
              ? state.extra as int
              : int.tryParse(state.uri.queryParameters['day'] ?? '');
          return PageTransitions.buildPageWithSlideTransition(
              state.pageKey,
              TransformationNutritionScreen(
                initialDayNumber: dayNumber,
              ));
        }),
  ],
  errorBuilder: (context, state) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(StringsManager.noRouteFound),
      ),
      body: const Center(
        child: Text(StringsManager.noRouteFound),
      ),
    );
  },
);
