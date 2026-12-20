import 'package:fitness_app/presentation/auth/providers/auth_provider.dart';
import 'package:fitness_app/presentation/profile/providers/profile_provider.dart';
import 'package:fitness_app/presentation/transformation_plans/providers/transformation_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('profile data is cleared on log out and listeners hear it', () {
    final profile = ProfileProvider();
    var notified = 0;
    profile.addListener(() => notified++);
    profile.clearUserData();
    expect(profile.weightEntries, isEmpty);
    expect(profile.measurementHistory, isEmpty);
    expect(notified, 1);
  });

  test('auth state clears at once, so the router sees "signed out"', () {
    final auth = AuthProvider(autoInitialize: false);
    var notified = 0;
    auth.addListener(() => notified++);
    auth.clearState();
    expect(auth.user, isNull);
    expect(auth.isLoading, isFalse);
    expect(notified, 1);
  });

  test('reloading the programme with nobody signed in leaves none', () async {
    final tp = TransformationProvider(autoLoad: false);
    await tp.loadTransformation();
    expect(tp.hasActiveTransformation, isFalse);
    expect(tp.isReady, isTrue);
  });
}
