import 'package:fitness_app/services/home_widget_sync.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(HomeWidgetSync.resetForTesting);

  test('a plan day shows the workout and its size', () {
    final t = HomeWidgetToday.workout(title: 'Chest day', exercises: 6, minutes: 45);
    expect(t.status, 'Today');
    expect(t.title, 'Chest day');
    expect(t.detail, '6 exercises · about 45 min');
    expect(t.done, isFalse);
  });

  test('a finished day shows the done tick', () {
    final t = HomeWidgetToday.workout(title: 'Leg day', exercises: 5, done: true);
    expect(t.status, 'Done today ✓');
    expect(t.detail, 'Nice work. See you next time.');
  });

  test('a rest day points at the next workout', () {
    final t = HomeWidgetToday.restDay(next: 'Back day on Thursday');
    expect(t.status, 'Rest day');
    expect(t.title, 'Rest day');
    expect(t.detail, 'Next up: Back day on Thursday');
    expect(HomeWidgetToday.restDay().detail, 'Recover and stretch');
  });

  test('no plan asks the user to build one', () {
    expect(HomeWidgetToday.noPlan.title, 'No plan yet');
    expect(HomeWidgetToday.noPlan.detail, 'Tap to build your week');
  });

  test('pushAfterFrame keeps the latest value and is safe in tests', () {
    final a = HomeWidgetToday.workout(title: 'Chest day', exercises: 6);
    HomeWidgetSync.pushAfterFrame(a, now: DateTime(2026, 12, 19));
    expect(HomeWidgetSync.lastPushed, a);
    final b = HomeWidgetToday.workout(title: 'Chest day', exercises: 6, done: true);
    HomeWidgetSync.pushAfterFrame(b, now: DateTime(2026, 12, 19));
    expect(HomeWidgetSync.lastPushed, b);
  });
}
