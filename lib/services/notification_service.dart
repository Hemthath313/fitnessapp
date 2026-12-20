import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:fitness_app/services/notification_copy.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:shared_preferences/shared_preferences.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Handle background messaging actions if necessary
  if (kDebugMode) {
    debugPrint("Handling a background message: ${message.messageId}");
  }
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  @visibleForTesting
  NotificationService.forTesting({
    FlutterLocalNotificationsPlugin? localNotificationsPlugin,
    Future<bool> Function()? permissionChecker,
    Future<AndroidScheduleMode> Function()? scheduleModeResolver,
    DateTime Function()? nowProvider,
    void Function(String route, {bool isGo})? routeNavigator,
    bool Function()? isNavigationReady,
  })  : _customLocalNotificationsPlugin = localNotificationsPlugin,
        _permissionChecker = permissionChecker,
        _scheduleModeResolver = scheduleModeResolver,
        _nowProvider = nowProvider,
        _routeNavigator = routeNavigator,
        _isNavigationReady = isNavigationReady;

  static const int defaultWorkoutReminderHour = 8;
  static const int defaultWorkoutReminderMinute = 0;
  static const String scheduledReminderDaysPrefKey =
      'notif_scheduled_workout_days';
  static const String scheduledWorkoutDaysPrefKey = 'scheduled_workout_days';

  static const List<String> _weekDays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  FlutterLocalNotificationsPlugin? _defaultLocalNotificationsPlugin;
  FlutterLocalNotificationsPlugin? _customLocalNotificationsPlugin;
  FlutterLocalNotificationsPlugin get _localNotificationsPlugin =>
      _customLocalNotificationsPlugin ??
      (_defaultLocalNotificationsPlugin ??= FlutterLocalNotificationsPlugin());

  Future<bool> Function()? _permissionChecker;
  Future<AndroidScheduleMode> Function()? _scheduleModeResolver;
  DateTime Function()? _nowProvider;
  void Function(String route, {bool isGo})? _routeNavigator;
  bool Function()? _isNavigationReady;

  bool _hasHandledColdStartNotification = false;
  String? _handledInitialFcmMessageId;
  bool _isFcmListenersInitialized = false;
  bool _isAppReady = true;
  String? _pendingLaunchPayload;

  @visibleForTesting
  void configureForTesting({
    FlutterLocalNotificationsPlugin? localNotificationsPlugin,
    Future<bool> Function()? permissionChecker,
    Future<AndroidScheduleMode> Function()? scheduleModeResolver,
    DateTime Function()? nowProvider,
    void Function(String route, {bool isGo})? routeNavigator,
    bool Function()? isNavigationReady,
  }) {
    _customLocalNotificationsPlugin = localNotificationsPlugin;
    _permissionChecker = permissionChecker;
    _scheduleModeResolver = scheduleModeResolver;
    _nowProvider = nowProvider;
    _routeNavigator = routeNavigator;
    _isNavigationReady = isNavigationReady;
  }

  @visibleForTesting
  void resetForTesting() {
    _customLocalNotificationsPlugin = null;
    _permissionChecker = null;
    _scheduleModeResolver = null;
    _nowProvider = null;
    _routeNavigator = null;
    _isNavigationReady = null;
    _hasHandledColdStartNotification = false;
    _handledInitialFcmMessageId = null;
    _isFcmListenersInitialized = false;
    _isAppReady = true;
    _pendingLaunchPayload = null;
  }

  /// Defers cold-start notification navigation until [markAppReady] is called.
  void deferNavigationUntilReady() {
    _isAppReady = false;
  }

  /// Marks the router and required application state as ready and flushes any
  /// pending cold-start notification route.
  void markAppReady() {
    _isAppReady = true;
    flushPendingLaunchNavigation();
  }

  /// Flushes any queued cold-start notification payload if navigation is ready.
  void flushPendingLaunchNavigation() {
    if (_pendingLaunchPayload != null && _canNavigateNow()) {
      final pending = _pendingLaunchPayload!;
      _pendingLaunchPayload = null;
      _handleNotificationRoute({'route': pending});
    }
  }

  bool _canNavigateNow() {
    if (_isNavigationReady != null) {
      return _isNavigationReady!();
    }
    return _isAppReady;
  }

  void _routeOrQueueLaunchPayload(String payload) {
    final trimmed = payload.trim();
    if (trimmed.isEmpty) return;
    if (_canNavigateNow()) {
      _pendingLaunchPayload = null;
      _handleNotificationRoute({'route': trimmed});
    } else {
      _pendingLaunchPayload = trimmed;
    }
  }

  tz.TZDateTime _currentTzNow() {
    if (_nowProvider != null) {
      return tz.TZDateTime.from(_nowProvider!(), tz.local);
    }
    return tz.TZDateTime.now(tz.local);
  }

  static String? _normalizeWeekdayName(String raw) {
    final lower = raw.trim().toLowerCase();
    for (final day in _weekDays) {
      if (day.toLowerCase() == lower) {
        return day;
      }
    }
    return null;
  }

  Future<void> initialize() async {
    try {
      // 0. Initialize local notifications first (without intrusive premature prompts)
      await initializeLocalNotifications();

      if (!_isFcmListenersInitialized) {
        _isFcmListenersInitialized = true;

        // 1. Set up Background Message Handler
        FirebaseMessaging.onBackgroundMessage(
            _firebaseMessagingBackgroundHandler);

        // 3. Listen to token refreshes
        _messaging.onTokenRefresh.listen((token) async {
          await _saveToken(token);
        });

        // 4. Handle foreground notifications
        FirebaseMessaging.onMessage.listen((RemoteMessage message) {
          if (kDebugMode) {
            debugPrint('Got a message whilst in the foreground!');
            debugPrint('Message data: ${message.data}');
          }

          if (message.notification != null) {
            if (kDebugMode) {
              debugPrint(
                  'Message also contained a notification: ${message.notification?.title}');
            }
          }
        });

        // 5. Handle notification tap when app is in background but not terminated
        FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
          if (kDebugMode) {
            debugPrint('A new onMessageOpenedApp event was published!');
          }
          _handleNotificationRoute(message.data);
        });
      }

      // 2. Save FCM token for the user if logged in and permitted
      await saveTokenToDatabase();

      // 6. Check if app was opened from terminated state via an FCM notification
      RemoteMessage? initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        final messageId = initialMessage.messageId ??
            '${initialMessage.sentTime?.millisecondsSinceEpoch ?? ''}_${initialMessage.data}';
        if (_handledInitialFcmMessageId != messageId) {
          _handledInitialFcmMessageId = messageId;
          if (kDebugMode) {
            debugPrint(
                'App opened from terminated state via notification: ${initialMessage.messageId}');
          }
          final route = (initialMessage.data['route'] as String? ??
                  initialMessage.data['payload'] as String?)
              ?.trim();
          if (route != null && route.isNotEmpty) {
            _routeOrQueueLaunchPayload(route);
          }
        }
      }

      // 7. Re-verify and restore daily gym alarm if enabled
      await rescheduleDailyGymAlarmIfNeeded();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error initializing NotificationService: $e');
      }
    }
  }

  /// Request permissions contextually when the user enables notifications or configures their routine
  Future<bool> requestNotificationPermissions() async {
    try {
      bool granted = false;

      // iOS Darwin permissions
      final iosResult = await _localNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      if (iosResult == true) granted = true;

      // Android 13+ runtime permissions
      final androidResult = await _localNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      if (androidResult == true) granted = true;

      // Firebase Cloud Messaging permission
      final fcmSettings = await _messaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );
      if (fcmSettings.authorizationStatus == AuthorizationStatus.authorized ||
          fcmSettings.authorizationStatus == AuthorizationStatus.provisional) {
        granted = true;
      }

      await saveTokenToDatabase();
      return granted;
    } catch (e) {
      if (kDebugMode) debugPrint('Error requesting notification permissions: $e');
      return false;
    }
  }

  /// Check current notification permission status
  Future<bool> hasNotificationPermission() async {
    if (_permissionChecker != null) {
      return _permissionChecker!();
    }
    try {
      if (Platform.isAndroid) {
        final androidImplementation = _localNotificationsPlugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        if (androidImplementation != null) {
          final bool? areEnabled =
              await androidImplementation.areNotificationsEnabled();
          return areEnabled ?? false;
        }
        return true;
      } else if (Platform.isIOS) {
        final settings = await _messaging.getNotificationSettings();
        return settings.authorizationStatus == AuthorizationStatus.authorized ||
            settings.authorizationStatus == AuthorizationStatus.provisional;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Checks whether exact alarm scheduling special access is available on Android,
  /// safely falling back to inexactAllowWhileIdle if access is revoked or denied
  /// to avoid SecurityException crashes on Android 12+ (API 31+).
  Future<AndroidScheduleMode> _resolveScheduleMode() async {
    if (_scheduleModeResolver != null) {
      return _scheduleModeResolver!();
    }
    if (Platform.isAndroid) {
      try {
        final androidImplementation = _localNotificationsPlugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        if (androidImplementation != null) {
          final canExact =
              await androidImplementation.canScheduleExactNotifications();
          if (canExact == true) {
            return AndroidScheduleMode.exactAllowWhileIdle;
          }
        }
      } catch (_) {}
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }
    return AndroidScheduleMode.exactAllowWhileIdle;
  }

  void _navigateToRoute(String targetRoute, {bool isGo = false}) {
    if (_routeNavigator != null) {
      _routeNavigator!(targetRoute, isGo: isGo);
      return;
    }
    if (isGo) {
      router.go(targetRoute);
    } else {
      router.push(targetRoute);
    }
  }

  void _handleNotificationRoute(Map<String, dynamic> data) {
    try {
      final String? rawRoute =
          data['route'] as String? ?? data['payload'] as String?;
      final String? route = rawRoute?.trim();
      if (route != null && route.isNotEmpty) {
        // Direct workout notification taps straight to the canonical adaptive session
        if (route == Routes.workoutLogRoute || route == 'workout_session') {
          _navigateToRoute('${Routes.dayWorkoutSessionRoute}?day=today');
        } else if (route.startsWith('workout_day:') ||
            route.startsWith('workout_split:')) {
          final day = route.split(':').last.trim();
          final resolvedDay = day.isEmpty ? 'today' : day;
          _navigateToRoute('${Routes.dayWorkoutSessionRoute}?day=$resolvedDay');
        } else if (route == Routes.mainRoute) {
          _navigateToRoute(Routes.mainRoute, isGo: true);
        } else {
          _navigateToRoute(route);
        }
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Error routing notification: $e');
    }
  }

  void _configureLocalTimeZone() {
    try {
      tz.initializeTimeZones();
      final String timeZoneName = DateTime.now().timeZoneName;
      if (tz.timeZoneDatabase.locations.containsKey(timeZoneName)) {
        tz.setLocalLocation(tz.getLocation(timeZoneName));
        return;
      }
      final localOffset = DateTime.now().timeZoneOffset;
      for (final location in tz.timeZoneDatabase.locations.values) {
        if (location.currentTimeZone.offset == localOffset) {
          tz.setLocalLocation(location);
          return;
        }
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Error configuring local timezone: $e');
    }
  }

  Future<void> initializeLocalNotifications() async {
    _configureLocalTimeZone();
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/launcher_icon');

    // Defer permission requests so user isn't prompted prematurely on splash
    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const InitializationSettings initializationSettings =
        InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsDarwin,
    );

    await _localNotificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        final payload = response.payload?.trim();
        if (payload != null && payload.isNotEmpty) {
          _handleNotificationRoute({'route': payload});
        }
      },
    );

    // Handle cold-start launch from a local notification exactly once
    if (!_hasHandledColdStartNotification) {
      try {
        final launchDetails =
            await _localNotificationsPlugin.getNotificationAppLaunchDetails();
        if (launchDetails != null && launchDetails.didNotificationLaunchApp) {
          _hasHandledColdStartNotification = true;
          final payload = launchDetails.notificationResponse?.payload?.trim();
          if (payload != null && payload.isNotEmpty) {
            _routeOrQueueLaunchPayload(payload);
          }
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Error checking local notification launch details: $e');
        }
      }
    } else {
      flushPendingLaunchNavigation();
    }
  }

  /// Rest-day-aware streak reminder: Scheduled for 48 hours out (allowing 1-2 rest days without guilt warnings)
  // ---- Daily limit for the app's own nudges -------------------------------
  //
  // Alarms the user set (workout-day reminders, the daily gym alarm, water)
  // always fire. The app's own nudges (streak, programme day, check-in,
  // milestone, mid-week) are limited to [maxNudgesPerDay] per day; when a day
  // is full, the most useful one wins and a weaker one is cancelled.

  static const int maxNudgesPerDay = 2;
  static const String _nudgeBudgetKey = 'nudge_budget_v1';

  /// Higher wins when a day is full.
  static const int nudgeProgrammeDay = 5;
  static const int nudgeStreakAtRisk = 4;
  static const int nudgeCheckIn = 3;
  static const int nudgeMidWeek = 3;
  static const int nudgeMilestone = 2;
  static const int nudgeStreak = 2;

  static String _dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Reserves one of the day's nudge slots for notification [id]. Returns
  /// false when the day is already full of more useful nudges.
  @visibleForTesting
  Future<bool> claimNudgeSlot(int id, DateTime when, int priority) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_nudgeBudgetKey);
      final map = raw == null
          ? <String, dynamic>{}
          : Map<String, dynamic>.from(jsonDecode(raw) as Map);
      final today = _dayKey(_nowProvider != null ? _nowProvider!() : DateTime.now());
      map.removeWhere((k, _) => k.compareTo(today) < 0);
      final key = _dayKey(when);
      final slots = [
        for (final e in (map[key] as List? ?? const []))
          Map<String, dynamic>.from(e as Map),
      ]..removeWhere((e) => e['id'] == id);
      if (slots.length >= maxNudgesPerDay) {
        slots.sort((a, b) => (a['p'] as int).compareTo(b['p'] as int));
        if ((slots.first['p'] as int) >= priority) return false;
        try {
          await _localNotificationsPlugin.cancel(id: slots.first['id'] as int);
        } catch (_) {}
        slots.removeAt(0);
      }
      slots.add({'id': id, 'p': priority});
      map[key] = slots;
      await prefs.setString(_nudgeBudgetKey, jsonEncode(map));
      return true;
    } catch (_) {
      // No storage: don't block the reminder.
      return true;
    }
  }

  /// Frees the slot of a cancelled nudge.
  Future<void> _releaseNudgeSlot(int id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_nudgeBudgetKey);
      if (raw == null) return;
      final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      for (final k in map.keys.toList()) {
        final slots = [
          for (final e in (map[k] as List)) Map<String, dynamic>.from(e as Map),
        ]..removeWhere((e) => e['id'] == id);
        map[k] = slots;
      }
      await prefs.setString(_nudgeBudgetKey, jsonEncode(map));
    } catch (_) {}
  }

  static const int _midWeekId = 61;

  /// Thursday 6:30 pm: "2 of 4 workouts done, 2 to go". Only when the week's
  /// target isn't met yet; cancelled otherwise. Uses the streak reminders
  /// setting.
  Future<void> scheduleMidWeekNudge({
    required int done,
    required int target,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool('notif_streak_reminders_enabled') ?? true;
      final now = _currentTzNow();
      final thursday = now.add(Duration(days: DateTime.thursday - now.weekday));
      final at = tz.TZDateTime(
          tz.local, thursday.year, thursday.month, thursday.day, 18, 30);
      if (!enabled || target <= 0 || done >= target || !at.isAfter(now)) {
        await cancelMidWeekNudge();
        return;
      }
      if (!await hasNotificationPermission()) return;
      if (!await claimNudgeSlot(_midWeekId, at, nudgeMidWeek)) return;
      final left = target - done;
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'streak_reminder',
          'Streak Reminders',
          channelDescription: 'Reminds you to keep your streak alive',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      );
      await _localNotificationsPlugin.zonedSchedule(
        id: _midWeekId,
        title: 'Halfway through the week',
        body: done == 0
            ? 'No workouts yet this week. $target to go, there is still time.'
            : '$done of $target workouts done. $left more to finish your week.',
        scheduledDate: at,
        notificationDetails: details,
        payload: '${Routes.dayWorkoutSessionRoute}?day=today',
        androidScheduleMode: await _resolveScheduleMode(),
      );
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to schedule mid-week nudge: $e');
    }
  }

  Future<void> cancelMidWeekNudge() async {
    try {
      await _localNotificationsPlugin.cancel(id: _midWeekId);
    } catch (_) {}
    await _releaseNudgeSlot(_midWeekId);
  }

  Future<void> scheduleStreakReminder() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bool enabled =
          prefs.getBool('notif_streak_reminders_enabled') ?? true;
      if (!enabled) {
        await _localNotificationsPlugin.cancel(id: 1);
        return;
      }

      final hasPerm = await hasNotificationPermission();
      if (!hasPerm) return;

      // Cancel existing streak reminders (ID: 1)
      await _localNotificationsPlugin.cancel(id: 1);

      // Schedule for 48 hours from now (aligned with rest-day allowance)
      final tz.TZDateTime scheduledDate =
          _currentTzNow().add(const Duration(hours: 48));

      const AndroidNotificationDetails androidPlatformChannelSpecifics =
          AndroidNotificationDetails(
              'streak_reminder', 'Streak Reminders',
              channelDescription: 'Reminds you to keep your streak alive',
              importance: Importance.high,
              priority: Priority.high,
              showWhen: true);
      const NotificationDetails platformChannelSpecifics =
          NotificationDetails(android: androidPlatformChannelSpecifics);

      final profile = await NotificationProfile.load();
      final copy = NotificationCopy.streakReminder(
          name: profile.firstName,
          streak: profile.currentStreak,
          longest: profile.longestStreak);

      final scheduleMode = await _resolveScheduleMode();
      if (!await claimNudgeSlot(1, scheduledDate, nudgeStreak)) return;
      await _localNotificationsPlugin.zonedSchedule(
          id: 1,
          title: copy.title,
          body: copy.body,
          scheduledDate: scheduledDate,
          notificationDetails: platformChannelSpecifics,
          payload: '${Routes.dayWorkoutSessionRoute}?day=today',
          androidScheduleMode: scheduleMode);

      if (kDebugMode) {
        debugPrint('Scheduled rest-day aware streak reminder for $scheduledDate');
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to schedule streak reminder: $e');
    }
  }

  Future<void> cancelStreakReminder() async {
    await _localNotificationsPlugin.cancel(id: 1);
    await _releaseNudgeSlot(1);
  }

  static const int _streakAtRiskId = 60;

  /// "Streak at risk" nudge at 7 pm today. Call on app open when a streak is
  /// running, today is a workout day and nothing is logged yet. Finishing a
  /// workout cancels it.
  Future<void> scheduleStreakAtRiskReminder({
    required int streak,
    required int freezesLeft,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bool enabled =
          prefs.getBool('notif_streak_reminders_enabled') ?? true;
      if (!enabled || streak <= 0) {
        await _localNotificationsPlugin.cancel(id: _streakAtRiskId);
        return;
      }
      if (!await hasNotificationPermission()) return;

      final now = _currentTzNow();
      final at = tz.TZDateTime(tz.local, now.year, now.month, now.day, 19);
      if (!at.isAfter(now)) return; // too late today
      if (!await claimNudgeSlot(_streakAtRiskId, at, nudgeStreakAtRisk)) return;

      final profile = await NotificationProfile.load();
      final copy = NotificationCopy.streakAtRisk(
        name: profile.firstName,
        streak: streak,
        freezesLeft: freezesLeft,
      );
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'streak_reminder', 'Streak Reminders',
          channelDescription: 'Reminds you to keep your streak alive',
          importance: Importance.high,
          priority: Priority.high,
        ),
      );
      await _localNotificationsPlugin.cancel(id: _streakAtRiskId);
      await _localNotificationsPlugin.zonedSchedule(
        id: _streakAtRiskId,
        title: copy.title,
        body: copy.body,
        scheduledDate: at,
        notificationDetails: details,
        payload: '${Routes.dayWorkoutSessionRoute}?day=today',
        androidScheduleMode: await _resolveScheduleMode(),
      );
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to schedule streak-at-risk reminder: $e');
    }
  }

  Future<void> cancelStreakAtRiskReminder() async {
    try {
      await _localNotificationsPlugin.cancel(id: _streakAtRiskId);
    } catch (_) {}
    await _releaseNudgeSlot(_streakAtRiskId);
  }

  /// Smart Workout Day Reminders: Schedules recurring weekly reminders for each split day at user's preferred time
  Future<void> scheduleWorkoutDayReminders({
    required List<String> scheduledDays,
    required TimeOfDay time,
    List<String> completedDays = const [],
  }) async {
    try {
      // Cancel previous workout reminders (IDs 20 to 26)
      for (int i = 0; i < 7; i++) {
        await _localNotificationsPlugin.cancel(id: 20 + i);
      }

      final prefs = await SharedPreferences.getInstance();
      final profile = await NotificationProfile.load();
      final normalizedDays = <String>[];
      for (final rawDay in scheduledDays) {
        final canonical = _normalizeWeekdayName(rawDay);
        if (canonical != null && !normalizedDays.contains(canonical)) {
          normalizedDays.add(canonical);
        }
      }
      await prefs.setStringList(scheduledReminderDaysPrefKey, normalizedDays);

      final bool enabled =
          prefs.getBool('notif_workout_reminders_enabled') ?? false;
      if (!enabled) return;

      final hasPerm = await hasNotificationPermission();
      if (!hasPerm) return;

      final tz.TZDateTime now = _currentTzNow();

      for (var day in normalizedDays) {
        final dayIndex = _weekDays.indexOf(day);
        if (dayIndex == -1) continue;

        int targetWeekday = dayIndex + 1;
        int daysUntil = (targetWeekday - now.weekday) % 7;
        if (daysUntil < 0) daysUntil += 7;

        final targetDate = DateTime(now.year, now.month, now.day + daysUntil);
        tz.TZDateTime scheduledDate = tz.TZDateTime(
          tz.local,
          targetDate.year,
          targetDate.month,
          targetDate.day,
          time.hour,
          time.minute,
        );

        // If time already passed today, or if this day's workout is already completed today, advance to next week
        final isAlreadyCompletedToday =
            completedDays.any((d) => d.trim().toLowerCase() == day.toLowerCase());
        if (!scheduledDate.isAfter(now) ||
            (daysUntil == 0 && isAlreadyCompletedToday)) {
          final nextWeekDate =
              DateTime(targetDate.year, targetDate.month, targetDate.day + 7);
          scheduledDate = tz.TZDateTime(
            tz.local,
            nextWeekDate.year,
            nextWeekDate.month,
            nextWeekDate.day,
            time.hour,
            time.minute,
          );
        }

        const AndroidNotificationDetails androidDetails =
            AndroidNotificationDetails(
                'workout_reminders', 'Workout Reminders',
                channelDescription: 'Reminds you when it is time to work out',
                importance: Importance.max,
                priority: Priority.high,
                showWhen: true);
        const NotificationDetails details =
            NotificationDetails(android: androidDetails);

        final scheduleMode = await _resolveScheduleMode();
        await _localNotificationsPlugin.zonedSchedule(
            id: 20 + dayIndex,
            title: NotificationCopy.workoutDay(
                    day: day, name: profile.firstName)
                .title,
            body: NotificationCopy.workoutDay(
                    day: day, name: profile.firstName)
                .body,
            scheduledDate: scheduledDate,
            notificationDetails: details,
            payload: '${Routes.dayWorkoutSessionRoute}?day=$day',
            androidScheduleMode: scheduleMode,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime);
      }

      if (kDebugMode) {
        debugPrint(
            'Scheduled weekly workout reminders for $normalizedDays at $time');
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to schedule workout day reminders: $e');
    }
  }

  Future<void> cancelWorkoutDayReminders() async {
    for (int i = 0; i < 7; i++) {
      await _localNotificationsPlugin.cancel(id: 20 + i);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(scheduledReminderDaysPrefKey);
    } catch (_) {}
  }

  /// When today's workout is completed, advances today's recurring reminder by 7 days
  /// ONLY if today is genuinely a scheduled workout day, without canceling or affecting
  /// any other scheduled training day reminder IDs or creating reminders on rest days.
  Future<void> advanceTodayWorkoutReminderIfScheduled({
    Iterable<String>? scheduledDays,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final profile = await NotificationProfile.load();
      final bool enabled =
          prefs.getBool('notif_workout_reminders_enabled') ?? false;
      if (!enabled) return;

      final hasPerm = await hasNotificationPermission();
      if (!hasPerm) return;

      final tz.TZDateTime now = _currentTzNow();
      final int todayIndex = now.weekday - 1; // 0 for Monday .. 6 for Sunday
      final String todayName = _weekDays[todayIndex];

      // Determine the user's scheduled workout days
      Iterable<String>? rawScheduledDays = scheduledDays;
      if (rawScheduledDays == null) {
        final storedReminderDays =
            prefs.getStringList(scheduledReminderDaysPrefKey);
        if (storedReminderDays != null && storedReminderDays.isNotEmpty) {
          rawScheduledDays = storedReminderDays;
        } else {
          rawScheduledDays = prefs.getStringList(scheduledWorkoutDaysPrefKey);
        }
      }

      if (rawScheduledDays == null) return;

      final bool isTodayScheduled = rawScheduledDays.any(
        (day) => _normalizeWeekdayName(day) == todayName,
      );
      if (!isTodayScheduled) {
        return;
      }

      final int notifId = 20 + todayIndex;

      // Cancel only today's notification ID to prevent duplicates
      await _localNotificationsPlugin.cancel(id: notifId);

      final int hour =
          prefs.getInt('notif_workout_hour') ?? defaultWorkoutReminderHour;
      final int minute =
          prefs.getInt('notif_workout_minute') ?? defaultWorkoutReminderMinute;

      // Advance by 7 calendar days to next week's same weekday (even if completed before today's reminder time)
      final nextWeekDate = DateTime(now.year, now.month, now.day + 7);
      final tz.TZDateTime scheduledDate = tz.TZDateTime(
        tz.local,
        nextWeekDate.year,
        nextWeekDate.month,
        nextWeekDate.day,
        hour,
        minute,
      );

      const AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
              'workout_reminders', 'Workout Reminders',
              channelDescription: 'Reminds you when it is time to work out',
              importance: Importance.max,
              priority: Priority.high,
              showWhen: true);
      const NotificationDetails details =
          NotificationDetails(android: androidDetails);

      final scheduleMode = await _resolveScheduleMode();
      await _localNotificationsPlugin.zonedSchedule(
          id: notifId,
          title: NotificationCopy.workoutDay(
                  day: todayName, name: profile.firstName)
              .title,
          body: NotificationCopy.workoutDay(
                  day: todayName, name: profile.firstName)
              .body,
          scheduledDate: scheduledDate,
          notificationDetails: details,
          payload: '${Routes.dayWorkoutSessionRoute}?day=$todayName',
          androidScheduleMode: scheduleMode,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime);

      if (kDebugMode) {
        debugPrint(
            'Advanced today\'s ($todayName) workout reminder to $scheduledDate without altering other days.');
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to advance today\'s workout reminder: $e');
    }
  }

  /// Rest Day Recovery Notification: Friendly morning tip on planned recovery days
  Future<void> scheduleRestDayReminders({
    required List<String> restDays,
  }) async {
    try {
      // Cancel previous rest reminders (IDs 30 to 36)
      for (int i = 0; i < 7; i++) {
        await _localNotificationsPlugin.cancel(id: 30 + i);
      }

      final prefs = await SharedPreferences.getInstance();
      final profile = await NotificationProfile.load();
      final bool enabled =
          prefs.getBool('notif_recovery_reminders_enabled') ?? false;
      if (!enabled) return;

      final hasPerm = await hasNotificationPermission();
      if (!hasPerm) return;

      const weekDays = [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday',
      ];

      for (var day in restDays) {
        final dayIndex = weekDays.indexOf(day);
        if (dayIndex == -1) continue;

        tz.TZDateTime now = tz.TZDateTime.now(tz.local);
        int targetWeekday = dayIndex + 1;
        int daysUntil = (targetWeekday - now.weekday) % 7;
        if (daysUntil < 0) daysUntil += 7;

        // Morning recovery reminder at 9:00 AM
        tz.TZDateTime scheduledDate = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day + daysUntil,
          9,
          0,
        );

        if (scheduledDate.isBefore(now)) {
          scheduledDate = scheduledDate.add(const Duration(days: 7));
        }

        const AndroidNotificationDetails androidDetails =
            AndroidNotificationDetails(
                'recovery_reminders', 'Recovery Reminders',
                channelDescription: 'Recovery tips on planned rest days',
                importance: Importance.defaultImportance,
                priority: Priority.defaultPriority,
                showWhen: true);
        const NotificationDetails details =
            NotificationDetails(android: androidDetails);

        final scheduleMode = await _resolveScheduleMode();
        await _localNotificationsPlugin.zonedSchedule(
            id: 30 + dayIndex,
            title: NotificationCopy.restDay(name: profile.firstName).title,
            body: NotificationCopy.restDay(name: profile.firstName).body,
            scheduledDate: scheduledDate,
            notificationDetails: details,
            payload: Routes.mainRoute,
            androidScheduleMode: scheduleMode,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime);
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to schedule rest day reminders: $e');
    }
  }

  Future<void> cancelRestDayReminders() async {
    for (int i = 0; i < 7; i++) {
      await _localNotificationsPlugin.cancel(id: 30 + i);
    }
  }

  /// One-shot Sunday 7 PM "week in review" notification (id 50). Scheduled
  /// after each workout, so the numbers always describe the week it fires in.
  /// Skipped when the week is empty, already over, or the user opted out.
  Future<void> scheduleWeeklyRecapNotification({
    required int workoutsThisWeek,
    required int target,
    required int streak,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bool enabled = prefs.getBool('notif_weekly_recap_enabled') ?? true;
      await _localNotificationsPlugin.cancel(id: 50);
      if (!enabled || workoutsThisWeek <= 0) return;

      final hasPerm = await hasNotificationPermission();
      if (!hasPerm) return;

      final tz.TZDateTime now = _currentTzNow();
      final tz.TZDateTime sunday = tz.TZDateTime(
          tz.local, now.year, now.month, now.day + (DateTime.sunday - now.weekday), 19);
      // Sunday 7 PM already passed: next week's recap is scheduled by next workout.
      if (!sunday.isAfter(now)) return;

      final profile = await NotificationProfile.load();
      final copy = NotificationCopy.weeklyRecap(
          name: profile.firstName,
          workouts: workoutsThisWeek,
          target: target,
          streak: streak);

      const AndroidNotificationDetails android = AndroidNotificationDetails(
          'weekly_recap', 'Weekly Recap',
          channelDescription: 'Your week in review, every Sunday evening',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority);
      const NotificationDetails details = NotificationDetails(android: android);

      final scheduleMode = await _resolveScheduleMode();
      await _localNotificationsPlugin.zonedSchedule(
          id: 50,
          title: copy.title,
          body: copy.body,
          scheduledDate: sunday,
          notificationDetails: details,
          payload: Routes.mainRoute,
          androidScheduleMode: scheduleMode);

      if (kDebugMode) debugPrint('Scheduled weekly recap for $sunday');
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to schedule weekly recap: $e');
    }
  }

  Future<void> cancelWeeklyRecapNotification() async {
    await _localNotificationsPlugin.cancel(id: 50);
  }

  Future<void> scheduleWaterReminder() async {
    try {
      // Cancel existing water reminders (ID: 2)
      await _localNotificationsPlugin.cancel(id: 2);

      final prefs = await SharedPreferences.getInstance();
      final bool enabled =
          prefs.getBool('notif_water_reminders_enabled') ?? false;
      if (!enabled) return;

      final hasPerm = await hasNotificationPermission();
      if (!hasPerm) return;

      // User-chosen time (default 6 PM); today, or tomorrow if already past
      final int waterHour =
          (prefs.getInt(NotificationProfile.waterHourKey) ?? 18).clamp(0, 23).toInt();
      final int waterMinute =
          (prefs.getInt(NotificationProfile.waterMinuteKey) ?? 0).clamp(0, 59).toInt();
      final profile = await NotificationProfile.load();
      final waterCopy = NotificationCopy.water(name: profile.firstName);
      tz.TZDateTime now = tz.TZDateTime.now(tz.local);
      tz.TZDateTime scheduledDate = tz.TZDateTime(
          tz.local, now.year, now.month, now.day, waterHour, waterMinute);
      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }

      const AndroidNotificationDetails androidPlatformChannelSpecifics =
          AndroidNotificationDetails(
              'water_reminder', 'Water Reminders',
              channelDescription: 'Reminds you to drink water',
              importance: Importance.defaultImportance,
              priority: Priority.defaultPriority);
      const NotificationDetails platformChannelSpecifics =
          NotificationDetails(android: androidPlatformChannelSpecifics);

      final scheduleMode = await _resolveScheduleMode();
      await _localNotificationsPlugin.zonedSchedule(
          id: 2,
          title: waterCopy.title,
          body: waterCopy.body,
          scheduledDate: scheduledDate,
          notificationDetails: platformChannelSpecifics,
          payload: Routes.addWaterRoute,
          androidScheduleMode: scheduleMode,
          matchDateTimeComponents: DateTimeComponents.time);
              
      if (kDebugMode) debugPrint('Scheduled daily water reminder for $scheduledDate');
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to schedule water reminder: $e');
    }
  }

  Future<void> cancelWaterReminder() async {
    await _localNotificationsPlugin.cancel(id: 2);
    if (kDebugMode) debugPrint('Cancelled water reminder');
  }

  Future<void> scheduleReEngagementNotifications() async {
    try {
      // Cancel existing ones
      await _localNotificationsPlugin.cancel(id: 10);
      await _localNotificationsPlugin.cancel(id: 11);
      await _localNotificationsPlugin.cancel(id: 12);

      const AndroidNotificationDetails androidPlatformChannelSpecifics =
          AndroidNotificationDetails(
              're_engagement', 'Re-engagement',
              channelDescription: 'Reminds you to come back to the app',
              importance: Importance.defaultImportance,
              priority: Priority.defaultPriority);
      const NotificationDetails platformChannelSpecifics =
          NotificationDetails(android: androidPlatformChannelSpecifics);

      final now = tz.TZDateTime.now(tz.local);
      final scheduleMode = await _resolveScheduleMode();
      final profile = await NotificationProfile.load();
      NotificationText comeback(int days) => NotificationCopy.comeback(
          days: days, name: profile.firstName, longest: profile.longestStreak);

      // 3 Days
      await _localNotificationsPlugin.zonedSchedule(
          id: 10,
          title: comeback(3).title,
          body: comeback(3).body,
          scheduledDate: now.add(const Duration(days: 3)),
          notificationDetails: platformChannelSpecifics,
          androidScheduleMode: scheduleMode);

      // 7 Days
      await _localNotificationsPlugin.zonedSchedule(
          id: 11,
          title: comeback(7).title,
          body: comeback(7).body,
          scheduledDate: now.add(const Duration(days: 7)),
          notificationDetails: platformChannelSpecifics,
          androidScheduleMode: scheduleMode);

      // 14 Days
      await _localNotificationsPlugin.zonedSchedule(
          id: 12,
          title: comeback(14).title,
          body: comeback(14).body,
          scheduledDate: now.add(const Duration(days: 14)),
          notificationDetails: platformChannelSpecifics,
          androidScheduleMode: scheduleMode);

      if (kDebugMode) debugPrint('Scheduled re-engagement notifications for 3, 7, and 14 days.');
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to schedule re-engagement notifications: $e');
    }
  }

  Future<void> scheduleDailyGymAlarm(TimeOfDay time) async {
    try {
      // Cancel any existing alarm first
      await cancelDailyGymAlarm();

      final prefs = await SharedPreferences.getInstance();
      final bool enabled = prefs.getBool('gym_alarm_enabled') ?? false;
      if (!enabled) return;

      final hasPerm = await hasNotificationPermission();
      if (!hasPerm) return;

      _configureLocalTimeZone();
      tz.TZDateTime now = _currentTzNow();
      tz.TZDateTime scheduledDate =
          tz.TZDateTime(tz.local, now.year, now.month, now.day, time.hour, time.minute);
      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }

      // Ensure high-priority alarm notification channel is registered on Android
      try {
        final androidImpl = _localNotificationsPlugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        if (androidImpl != null) {
          const AndroidNotificationChannel alarmChannel = AndroidNotificationChannel(
            'gym_alarm',
            'Gym Alarm',
            description: 'Daily alarm for your gym session',
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
            audioAttributesUsage: AudioAttributesUsage.alarm,
          );
          await androidImpl.createNotificationChannel(alarmChannel);
        }
      } catch (e) {
        if (kDebugMode) debugPrint('Error creating alarm channel: $e');
      }

      final AndroidNotificationDetails androidPlatformChannelSpecifics =
          AndroidNotificationDetails(
              'gym_alarm', 'Gym Alarm',
              channelDescription: 'Daily alarm for your gym session',
              importance: Importance.max,
              priority: Priority.max,
              playSound: true,
              enableVibration: true,
              // No fullScreenIntent: Play only allows it for calling and
              // alarm-clock apps. The alarm channel still rings loudly.
              category: AndroidNotificationCategory.alarm,
              audioAttributesUsage: AudioAttributesUsage.alarm);
      
      final NotificationDetails platformChannelSpecifics =
          NotificationDetails(android: androidPlatformChannelSpecifics);

      final scheduleMode = await _resolveScheduleMode();
      await _localNotificationsPlugin.zonedSchedule(
          id: 3, // ID for gym alarm
          title: '⏰ Gym Time!',
          body: 'It\'s time for your daily workout. Let\'s get it!',
          scheduledDate: scheduledDate,
          notificationDetails: platformChannelSpecifics,
          payload: '${Routes.dayWorkoutSessionRoute}?day=today',
          androidScheduleMode: scheduleMode,
          matchDateTimeComponents: DateTimeComponents.time);

      if (kDebugMode) debugPrint('Scheduled daily gym alarm for $scheduledDate');
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to schedule gym alarm: $e');
    }
  }

  Future<void> rescheduleDailyGymAlarmIfNeeded() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bool enabled = prefs.getBool('gym_alarm_enabled') ?? false;
      if (enabled) {
        final hour = prefs.getInt('gym_alarm_hour') ?? 6;
        final minute = prefs.getInt('gym_alarm_minute') ?? 0;
        await scheduleDailyGymAlarm(TimeOfDay(hour: hour, minute: minute));
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to reschedule daily gym alarm: $e');
    }
  }

  Future<void> cancelDailyGymAlarm() async {
    await _localNotificationsPlugin.cancel(id: 3);
    if (kDebugMode) debugPrint('Cancelled daily gym alarm');
  }

  Future<void> saveTokenToDatabase() async {
    try {
      String? token = await _messaging.getToken();
      if (token != null) {
        await _saveToken(token);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error getting FCM token: $e');
      }
    }
  }

  Future<void> _saveToken(String token) async {
    User? currentUser = _auth.currentUser;
    if (currentUser != null) {
      try {
        await _firestore.collection('users').doc(currentUser.uid).set({
          'fcm_tokens': FieldValue.arrayUnion([token]),
          'last_token_update': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        if (kDebugMode) {
          debugPrint('FCM Token successfully saved/updated in Firestore: $token');
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Error saving FCM token to Firestore: $e');
        }
      }
    }
  }

  /// Schedule weekly check-in reminder for transformation programmes
  Future<void> scheduleTransformationWeeklyCheckIn({
    required int weekNumber,
    required DateTime scheduledDate,
  }) async {
    try {
      final hasPermission = await hasNotificationPermission();
      if (!hasPermission) return;

      const androidDetails = AndroidNotificationDetails(
        'transformation_reminders',
        'Transformation Reminders',
        channelDescription: 'Reminders for weekly transformation check-ins and milestones',
        importance: Importance.high,
        priority: Priority.high,
      );
      const iosDetails = DarwinNotificationDetails();
      const platformChannelSpecifics = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      final scheduleMode = await _resolveScheduleMode();

      final tzScheduled = tz.TZDateTime.from(scheduledDate, tz.local);

      if (!tzScheduled.isAfter(_currentTzNow())) return;
      if (!await claimNudgeSlot(40, tzScheduled, nudgeCheckIn)) return;
      await _localNotificationsPlugin.zonedSchedule(
        id: 40,
        title: 'Week $weekNumber check-in',
        body: 'Log your weight and measurements. It takes a minute and keeps your plan on track.',
        scheduledDate: tzScheduled,
        notificationDetails: platformChannelSpecifics,
        payload: Routes.transformationRoadmapRoute,
        androidScheduleMode: scheduleMode,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to schedule transformation check-in reminder: $e');
    }
  }

  /// Schedule transformation milestone reminder
  Future<void> scheduleTransformationMilestoneReminder({
    required String milestoneTitle,
    required DateTime scheduledDate,
  }) async {
    try {
      final hasPermission = await hasNotificationPermission();
      if (!hasPermission) return;

      const androidDetails = AndroidNotificationDetails(
        'transformation_reminders',
        'Transformation Reminders',
        channelDescription: 'Milestone notifications for transformation programmes',
        importance: Importance.high,
        priority: Priority.high,
      );
      const iosDetails = DarwinNotificationDetails();
      const platformChannelSpecifics = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      final scheduleMode = await _resolveScheduleMode();

      final tzScheduled = tz.TZDateTime.from(scheduledDate, tz.local);

      if (!tzScheduled.isAfter(_currentTzNow())) return;
      if (!await claimNudgeSlot(42, tzScheduled, nudgeMilestone)) return;
      await _localNotificationsPlugin.zonedSchedule(
        id: 42,
        title: 'Almost there: $milestoneTitle',
        body: 'One more day of your plan to reach this milestone. Keep going.',
        scheduledDate: tzScheduled,
        notificationDetails: platformChannelSpecifics,
        payload: Routes.transformationRoadmapRoute,
        androidScheduleMode: scheduleMode,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to schedule milestone reminder: $e');
    }
  }

  /// Schedules a daily accountability reminder for the transformation programme
  Future<void> scheduleTransformationDailyAccountabilityReminder({
    TimeOfDay reminderTime = const TimeOfDay(hour: 20, minute: 0),
    String planTitle = 'Transformation Programme',
  }) async {
    try {
      final now = _nowProvider != null ? _nowProvider!() : DateTime.now();

      tz.TZDateTime scheduledDate = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        reminderTime.hour,
        reminderTime.minute,
      );

      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }

      const androidDetails = AndroidNotificationDetails(
        'transformation_reminders',
        'Transformation Reminders',
        channelDescription: 'Daily accountability reminders for transformation programmes',
        importance: Importance.high,
        priority: Priority.high,
      );
      const iosDetails = DarwinNotificationDetails();
      const platformChannelSpecifics = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      final scheduleMode = await _resolveScheduleMode();

      await _localNotificationsPlugin.zonedSchedule(
        id: 43,
        title: 'Daily check-in: $planTitle',
        body: 'Tick off today\'s workout, food and recovery in your plan.',
        scheduledDate: scheduledDate,
        notificationDetails: platformChannelSpecifics,
        payload: Routes.transformationRoadmapRoute,
        androidScheduleMode: scheduleMode,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to schedule daily accountability reminder: $e');
    }
  }

  /// Cancel transformation daily accountability reminder
  Future<void> cancelTransformationDailyAccountabilityReminder() async {
    await _localNotificationsPlugin.cancel(id: 43);
  }

  /// Schedules a reminder for a specific scheduled or rescheduled transformation workout
  Future<void> scheduleTransformationWorkoutReminder({
    required int dayNumber,
    required DateTime scheduledDate,
    required String dayName,
    String planTitle = 'Transformation Programme',
  }) async {
    try {
      final now = _nowProvider != null ? _nowProvider!() : DateTime.now();

      tz.TZDateTime tzScheduled = tz.TZDateTime(
        tz.local,
        scheduledDate.year,
        scheduledDate.month,
        scheduledDate.day,
        8,
        0, // 8:00 AM on scheduled workout morning
      );

      // If scheduled time has already passed today, don't schedule
      if (tzScheduled.isBefore(now)) return;

      const androidDetails = AndroidNotificationDetails(
        'transformation_reminders',
        'Transformation Reminders',
        channelDescription: 'Workout reminders for transformation programmes',
        importance: Importance.high,
        priority: Priority.high,
      );
      const iosDetails = DarwinNotificationDetails();
      const platformChannelSpecifics = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      final scheduleMode = await _resolveScheduleMode();

      final notificationId = 400 + dayNumber;

      if (!await claimNudgeSlot(notificationId, tzScheduled, nudgeProgrammeDay)) return;
      await _localNotificationsPlugin.zonedSchedule(
        id: notificationId,
        title: 'Day $dayNumber of your plan',
        body: 'Today is $dayName in $planTitle. Ready when you are.',
        scheduledDate: tzScheduled,
        notificationDetails: platformChannelSpecifics,
        payload: Routes.transformationRoadmapRoute,
        androidScheduleMode: scheduleMode,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to schedule workout reminder for day $dayNumber: $e');
    }
  }

  /// Cancels workout reminder for a specific transformation day
  Future<void> cancelTransformationWorkoutReminder(int dayNumber) async {
    try {
      await _localNotificationsPlugin.cancel(id: 400 + dayNumber);
    } catch (_) {}
  }

  /// Cancel all transformation reminders
  Future<void> cancelTransformationReminders() async {
    try {
      await _localNotificationsPlugin.cancel(id: 40);
      // 41: retired photo check-in reminder; still cancelled for old installs.
      await _localNotificationsPlugin.cancel(id: 41);
      await _localNotificationsPlugin.cancel(id: 42);
      await _localNotificationsPlugin.cancel(id: 43);
      for (int i = 1; i <= 100; i++) {
        await _localNotificationsPlugin.cancel(id: 400 + i);
      }
    } catch (_) {}
  }
}
