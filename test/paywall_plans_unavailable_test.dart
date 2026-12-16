import 'package:fitness_app/presentation/in_app_purchases/premimum_screen.dart';
import 'package:fitness_app/services/iap_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('each store problem gets its own plain message', () {
    expect(plansUnavailableText(StoreProblem.storeUnavailable).title,
        "Google Play isn't available");
    expect(plansUnavailableText(StoreProblem.productsNotFound).title,
        "Plans aren't available yet");
    expect(plansUnavailableText(StoreProblem.queryFailed).body,
        contains('internet connection'));
  });

  test('iPhone says App Store', () {
    expect(
        plansUnavailableText(StoreProblem.storeUnavailable, iOS: true).body,
        contains('the App Store'));
  });
}
