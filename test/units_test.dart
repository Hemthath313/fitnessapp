import 'package:fitness_app/presentation/profile/profile_data.dart';
import 'package:fitness_app/presentation/progress/progress_data.dart';
import 'package:fitness_app/utils/units.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => Units.setForTesting(false));

  test('kg mode prints exactly what the old code printed', () {
    Units.setForTesting(false);
    expect(Units.label, 'kg');
    expect(Units.fmt(62.5, 1), '62.5');
    expect(Units.fmtSmart(60), '60');
    expect(Units.fmtSmart(62.5), '62.5');
    expect(Units.intOf(59.9), 59);
    expect(Units.parseToKg('80'), 80);
  });

  test('lb mode converts for display and back to kg for saving', () {
    Units.setForTesting(true);
    expect(Units.label, 'lb');
    expect(Units.fmt(100, 1), '220.5');
    // Inputs are rounded to the nearest 0.5 lb.
    expect(Units.inputText(60), '132.5');
    expect(Units.parseToKg('225')!, closeTo(102.06, 0.01));
    expect(Units.parseToKg('abc'), isNull);
  });

  test('empty or zero weight gives an empty input', () {
    expect(Units.inputText(0), '');
  });

  group('Metric / Imperial for body weight, height and measurements', () {
    test('metric text is unchanged', () {
      Units.setForTesting(false);
      expect(Units.systemName, 'Metric');
      expect(Units.weightText(72.5), '72.5 kg');
      expect(Units.deltaText(-2.5), '-2.5 kg');
      expect(Units.deltaText(1.0), '+1.0 kg');
      expect(Units.lengthText(90), '90.0 cm');
      expect(Units.heightText(175), '175 cm');
      expect(Units.parseHeightToCm('175'), 175);
      expect(Units.parseLengthToCm('98,5'), 98.5);
    });

    test('imperial converts lengths and weights for display', () {
      Units.setForTesting(true);
      expect(Units.systemName, 'Imperial');
      expect(Units.weightText(100), '220.5 lb');
      expect(Units.lengthText(2.54 * 38), '38.0 in');
      expect(Units.heightText(175.26), '5 ft 9 in');
      expect(Units.heightInputText(175.26), "5'9");
      expect(Units.lengthInputText(101.6), '40');
    });

    test('imperial height accepts the ways people type it', () {
      Units.setForTesting(true);
      const nine = 69 * 2.54;
      for (final typed in ["5'9", "5' 9\"", '5 ft 9 in', '5 9', '69']) {
        expect(Units.parseHeightToCm(typed)!, closeTo(nine, 0.01), reason: typed);
      }
      expect(Units.parseHeightToCm("6'"), closeTo(72 * 2.54, 0.01));
      expect(Units.parseHeightToCm('tall'), isNull);
      expect(Units.parseHeightToCm(''), isNull);
    });

    test('validators read input in the chosen unit', () {
      Units.setForTesting(true);
      expect(ProgressData.validateWeight('160'), isNull); // 72.6 kg
      expect(ProgressData.validateWeight('30'), isNotNull); // 13.6 kg
      expect(ProgressData.validateWeight('881'), isNull); // just under 400 kg
      expect(ProgressData.parseWeightKg('220.5')!, closeTo(100, 0.05));
      expect(ProgressData.validateMeasurement('38', 'Chest'), isNull);
      expect(ProgressData.parseMeasurementCm('10')!, closeTo(25.4, 0.001));
      expect(ProfileData.validateHeight("5'9"), isNull);
      expect(ProfileData.validateHeight("2'0"), isNotNull);
      expect(ProgressData.goalProgressText(75, 70), '11.0 lb to lose');
    });

    test('metric validator messages are unchanged', () {
      Units.setForTesting(false);
      expect(ProgressData.validateWeight(''), 'Enter your weight in kg, e.g. 72.5');
      expect(ProgressData.validateWeight('401'), 'Weight must be between 20 and 400 kg');
      expect(ProfileData.validateHeight('90'), 'Height must be between 100 and 250 cm');
    });
  });

  test('first-launch units follow the phone region', () {
    expect(Units.defaultImperialFor('US'), isTrue);
    expect(Units.defaultImperialFor('us'), isTrue);
    expect(Units.defaultImperialFor('IN'), isFalse);
    expect(Units.defaultImperialFor('GB'), isFalse);
    expect(Units.defaultImperialFor(null), isFalse);
  });
}
