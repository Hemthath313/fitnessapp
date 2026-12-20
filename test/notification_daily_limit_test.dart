import 'package:fitness_app/services/notification_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime(2026, 12, 17, 9); // Thursday morning
  final evening = DateTime(2026, 12, 17, 19);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the app sends at most two of its own nudges a day; the most useful win',
      () async {
    final service = NotificationService.forTesting(nowProvider: () => now);

    expect(await service.claimNudgeSlot(1, evening, NotificationService.nudgeStreak), isTrue);
    expect(await service.claimNudgeSlot(60, evening, NotificationService.nudgeStreakAtRisk), isTrue);

    // Day is full: a more useful nudge replaces the weakest one...
    expect(await service.claimNudgeSlot(61, evening, NotificationService.nudgeMidWeek), isTrue);
    // ...a less useful one is dropped.
    expect(await service.claimNudgeSlot(42, evening, NotificationService.nudgeMilestone), isFalse);

    // Another day has its own two slots.
    final friday = evening.add(const Duration(days: 1));
    expect(await service.claimNudgeSlot(42, friday, NotificationService.nudgeMilestone), isTrue);
  });

  test('rescheduling the same nudge does not use a second slot', () async {
    final service = NotificationService.forTesting(nowProvider: () => now);
    expect(await service.claimNudgeSlot(60, evening, NotificationService.nudgeStreakAtRisk), isTrue);
    expect(await service.claimNudgeSlot(60, evening, NotificationService.nudgeStreakAtRisk), isTrue);
    expect(await service.claimNudgeSlot(1, evening, NotificationService.nudgeStreak), isTrue);
  });
}
