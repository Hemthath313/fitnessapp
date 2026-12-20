import 'package:fitness_app/presentation/in_app_purchases/providers/subscription_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Simulate Pro turns Pro on and off in debug builds', () async {
    final sub = SubscriptionProvider(autoInitialize: false);
    expect(sub.isPremium, isFalse);

    await sub.setDebugSimulatePro(true);
    expect(sub.debugSimulatePro, isTrue);
    expect(sub.isPremium, isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(SubscriptionProvider.debugSimulateProKey), isTrue);

    await sub.setDebugSimulatePro(false);
    expect(sub.isPremium, isFalse);
  });
}
