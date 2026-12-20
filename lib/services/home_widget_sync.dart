import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';

/// What the Android home-screen widget shows for today.
@immutable
class HomeWidgetToday {
  const HomeWidgetToday({
    required this.title,
    required this.detail,
    this.done = false,
    this.rest = false,
  });

  /// A plan day: "Chest day", "6 exercises".
  factory HomeWidgetToday.workout({
    required String title,
    required int exercises,
    int? minutes,
    bool done = false,
  }) {
    final parts = <String>[
      '$exercises ${exercises == 1 ? 'exercise' : 'exercises'}',
      if (minutes != null && minutes > 0) 'about $minutes min',
    ];
    return HomeWidgetToday(
      title: title,
      detail: done ? 'Nice work. See you next time.' : parts.join(' · '),
      done: done,
    );
  }

  /// A rest day, with the next workout when there is one.
  factory HomeWidgetToday.restDay({String? next, String? title}) =>
      HomeWidgetToday(
        title: title ?? 'Rest day',
        detail: next == null || next.isEmpty
            ? 'Recover and stretch'
            : 'Next up: $next',
        rest: true,
      );

  /// No weekly plan yet.
  static const HomeWidgetToday noPlan = HomeWidgetToday(
    title: 'No plan yet',
    detail: 'Tap to build your week',
  );

  final String title;
  final String detail;
  final bool done;
  final bool rest;

  /// Small line above the title.
  String get status => done ? 'Done today ✓' : (rest ? 'Rest day' : 'Today');

  @override
  bool operator ==(Object other) =>
      other is HomeWidgetToday &&
      other.title == title &&
      other.detail == detail &&
      other.done == done &&
      other.rest == rest;

  @override
  int get hashCode => Object.hash(title, detail, done, rest);
}

/// Keeps the home-screen widget in step with the Today tab and opens the
/// app on Today when the widget is tapped. Android only; does nothing in
/// tests and on other platforms.
class HomeWidgetSync {
  HomeWidgetSync._();

  static const String androidName = 'FitnessWidgetProvider';

  static HomeWidgetToday? _last;
  static String? _lastDate;
  static StreamSubscription<Uri?>? _tapSub;

  /// Tests read what would have been sent.
  @visibleForTesting
  static HomeWidgetToday? get lastPushed => _last;

  @visibleForTesting
  static void resetForTesting() {
    _last = null;
    _lastDate = null;
  }

  static bool get _supported {
    if (kIsWeb) return false;
    try {
      if (Platform.environment.containsKey('FLUTTER_TEST')) return false;
      return Platform.isAndroid;
    } catch (_) {
      return false;
    }
  }

  /// Safe to call from build: sends after the frame, and only when
  /// something changed.
  static void pushAfterFrame(HomeWidgetToday today, {DateTime? now}) {
    final date = DateFormat('yyyy-MM-dd').format(now ?? DateTime.now());
    if (today == _last && date == _lastDate) return;
    _last = today;
    _lastDate = date;
    if (!_supported) return;
    WidgetsBinding.instance
        .addPostFrameCallback((_) => unawaited(_write(today, date)));
  }

  static Future<void> _write(HomeWidgetToday t, String date) async {
    try {
      await HomeWidget.saveWidgetData<String>('today_status', t.status);
      await HomeWidget.saveWidgetData<String>('today_title', t.title);
      await HomeWidget.saveWidgetData<String>('today_detail', t.detail);
      await HomeWidget.saveWidgetData<bool>('today_done', t.done);
      // The widget ignores these lines once the day is over, so a stale
      // "Done today" never shows tomorrow.
      await HomeWidget.saveWidgetData<String>('today_date', date);
      await HomeWidget.updateWidget(androidName: androidName);
    } catch (e) {
      debugPrint('Home widget update failed: $e');
    }
  }

  /// On log out: the widget stops showing the last person's workout and
  /// streak ("Open Gym Buddy" until the next account opens the app).
  static Future<void> clearForSignOut() async {
    _last = null;
    _lastDate = null;
    if (!_supported) return;
    try {
      await HomeWidget.saveWidgetData<String>('today_date', '');
      await HomeWidget.saveWidgetData<int>('streak', 0);
      await HomeWidget.updateWidget(androidName: androidName);
    } catch (e) {
      debugPrint('Home widget clear failed: $e');
    }
  }

  /// Calls [openToday] when the app was opened, or is brought back, by a
  /// tap on the widget.
  static Future<void> listenForTaps(VoidCallback openToday) async {
    if (!_supported) return;
    try {
      final initial = await HomeWidget.initiallyLaunchedFromHomeWidget();
      if (initial != null) openToday();
      _tapSub ??= HomeWidget.widgetClicked.listen((uri) {
        if (uri != null) openToday();
      });
    } catch (e) {
      debugPrint('Home widget tap listener failed: $e');
    }
  }
}
