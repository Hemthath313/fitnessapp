import 'package:fitness_app/data/exercise_data.dart';

/// What the person wants from their plan. Sets the reps, not the exercises.
enum PlanGoal { general, muscle, strength, fatLoss }

/// The job an exercise does in a day. Main lifts get heavier, lower-rep work;
/// extras get lighter, higher-rep work.
enum SlotRole { main, secondary, accessory, core }

/// One exercise slot: the gym exercise and its home (dumbbell / bodyweight /
/// band) swap. Both names are exact names from [ExerciseData].
class PlanSlot {
  const PlanSlot(this.gym, this.home, this.role);

  /// Same exercise at the gym and at home.
  const PlanSlot.both(String name, this.role)
      : gym = name,
        home = name;

  final String gym;
  final String home;
  final SlotRole role;

  String nameFor({required bool home}) => home ? this.home : gym;
}

/// One training day of a split.
class PlanDayTemplate {
  const PlanDayTemplate(this.title, this.slots);

  /// Shown as the day's focus, e.g. "Upper body A".
  final String title;
  final List<PlanSlot> slots;
}

/// A written prescription: "4 sets × 6-10 reps".
class PlanDose {
  const PlanDose(this.sets, this.reps);
  final int sets;
  final String reps;
}

/// Hand-written weekly splits used by the plan builder and the Workout splits
/// pages.
///
/// Each week covers chest, back, shoulders (presses and raises), legs with
/// hamstrings and a hip hinge, calves, arms and core. A and B days differ.
/// Exercises come only from [ExerciseData], so every one has a video and a
/// guide. Picking by hand (not by list order or name keywords) keeps the
/// plans sensible when the exercise list changes.
class PlanTemplates {
  const PlanTemplates._();

  // ---- Reusable slots ----------------------------------------------------

  static const _bench = PlanSlot('Barbell Bench Press', 'Dumbbell Hammer Press', SlotRole.main);
  static const _inclineDb = PlanSlot.both('Incline Dumbbell Press', SlotRole.secondary);
  static const _dips = PlanSlot('Chest Dips', 'Deep Pushups', SlotRole.secondary);
  static const _fly = PlanSlot('Cable Standing Fly', 'Dumbbell Fly', SlotRole.accessory);
  static const _machinePress = PlanSlot('Lever Chest Press', 'Deep Pushups', SlotRole.secondary);

  static const _barbellRow = PlanSlot('Barbell Underhand Bent Over Row', 'Dumbbell Bent Over Row', SlotRole.secondary);
  static const _pulldown = PlanSlot('Cable Pulldown', 'Dumbbell Incline Row', SlotRole.secondary);
  static const _seatedRow = PlanSlot('Cable Seated Row', 'Dumbbell Reverse Grip Row', SlotRole.secondary);
  static const _tBarRow = PlanSlot('Lever T-Bar Row', 'Dumbbell Incline Row', SlotRole.main);
  static const _shrug = PlanSlot.both('Dumbbell Shrug', SlotRole.accessory);

  static const _ohp = PlanSlot('Military Press', 'Dumbbell Bench Seated Press', SlotRole.secondary);
  static const _arnold = PlanSlot.both('Dumbbell Arnold Press', SlotRole.secondary);
  static const _lateral = PlanSlot.both('Dumbbell Seated Lateral Raise', SlotRole.accessory);
  static const _cableLateral = PlanSlot('Cable Lateral Raise', 'Dumbbell Lateral Raises (Alt)', SlotRole.accessory);
  static const _rearDelt = PlanSlot('Lever Seated Reverse Fly', 'Dumbbell Rear Lateral Raise', SlotRole.accessory);
  static const _rearDeltRow = PlanSlot('Cable Rear Delt Row', 'Resistance Band Standing Rear Delt Row', SlotRole.accessory);

  static const _squat = PlanSlot('Classic Barbell Squat', 'Dumbbell Goblet Squat', SlotRole.main);
  static const _frontSquat = PlanSlot('Barbell Front Chest Squat', 'Dumbbell Single Leg Squat', SlotRole.secondary);
  static const _legPress = PlanSlot('Leg Press', 'Dumbbell Lunge', SlotRole.secondary);
  static const _lunge = PlanSlot('Barbell Lunge', 'Dumbbell Lunge', SlotRole.secondary);
  static const _rdl = PlanSlot('Barbell Straight Leg Deadlift', 'Dumbbell Romanian Deadlift', SlotRole.secondary);
  static const _deadlift = PlanSlot('Smith Deadlift', 'Dumbbell Romanian Deadlift', SlotRole.main);
  static const _legCurl = PlanSlot('Lying Leg Curl', 'Dumbbell Lying Femoral Curl', SlotRole.accessory);
  static const _legExtension = PlanSlot('Leg Extension', 'Dumbbell Sumo Squat', SlotRole.accessory);
  static const _calves = PlanSlot('Lever Standing Calf Raise', 'Dumbbell Standing Calf Raise', SlotRole.accessory);
  static const _seatedCalves = PlanSlot('Lever Seated Calf Raise', 'Dumbbell Seated Calf Raise', SlotRole.accessory);

  static const _curl = PlanSlot('Barbell Curl', 'Dumbbell Biceps Curl', SlotRole.accessory);
  static const _hammerCurl = PlanSlot.both('Dumbbell Crossbody Hammer Curl', SlotRole.accessory);
  static const _inclineCurl = PlanSlot('EZ Barbell Biceps Curl', 'Dumbbell Incline Curl', SlotRole.accessory);
  static const _pushdown = PlanSlot('Cable Rope Pushdown', 'Close Grip Push-up', SlotRole.accessory);
  static const _overheadExt = PlanSlot('Cable Overhead Triceps Extension', 'Dumbbell Seated Triceps Extension', SlotRole.accessory);
  static const _closeGrip = PlanSlot('Barbell Close Grip Bench Press', 'Dumbbell Close Grip Press', SlotRole.secondary);
  static const _skullCrusher = PlanSlot('EZ Barbell Lying Extension', 'Dumbbell Lying Triceps Extension', SlotRole.accessory);

  static const _crunch = PlanSlot('Cable Kneeling Crunch', 'Twisting Crunch', SlotRole.core);
  static const _legRaise = PlanSlot('Vertical Leg Raise', 'V-Up', SlotRole.core);

  static PlanSlot _asMain(PlanSlot s) => PlanSlot(s.gym, s.home, SlotRole.main);

  // ---- Splits --------------------------------------------------------------

  /// 3 days: full body A / B / C.
  static final List<PlanDayTemplate> fullBody = [
    const PlanDayTemplate('Full body A', [_bench, _squat, _seatedRow, _lateral, _legCurl, _crunch]),
    PlanDayTemplate('Full body B', [_asMain(_rdl), _pulldown, _ohp, _inclineDb, _curl, _pushdown]),
    PlanDayTemplate('Full body C', [_asMain(_legPress), _barbellRow, _dips, _arnold, _calves, _legRaise]),
  ];

  /// 4 days: upper / lower, twice.
  static final List<PlanDayTemplate> upperLower = [
    const PlanDayTemplate('Upper body A', [_bench, _barbellRow, _ohp, _pulldown, _lateral, _curl]),
    const PlanDayTemplate('Lower body A', [_squat, _rdl, _legPress, _legCurl, _calves, _crunch]),
    PlanDayTemplate('Upper body B', [_asMain(_ohp), _tBarRow, _inclineDb, _seatedRow, _rearDelt, _overheadExt, _hammerCurl]),
    const PlanDayTemplate('Lower body B', [_deadlift, _frontSquat, _lunge, _legExtension, _seatedCalves, _legRaise]),
  ];

  /// 5 days: one body part a day.
  static final List<PlanDayTemplate> bro = [
    const PlanDayTemplate('Chest', [_bench, _inclineDb, _dips, _fly, _pushdown]),
    PlanDayTemplate('Back', [_asMain(_barbellRow), _pulldown, _seatedRow, _rdl, _shrug]),
    const PlanDayTemplate('Legs', [_squat, _legPress, _legCurl, _legExtension, _calves, _crunch]),
    PlanDayTemplate('Shoulders', [_asMain(_ohp), _arnold, _lateral, _rearDelt, _legRaise]),
    const PlanDayTemplate('Arms', [_closeGrip, _curl, _overheadExt, _inclineCurl, _skullCrusher, _hammerCurl]),
  ];

  /// 6 days: push / pull / legs, twice, with different A and B days.
  static final List<PlanDayTemplate> pushPullLegs = [
    const PlanDayTemplate('Push A', [_bench, _ohp, _inclineDb, _lateral, _pushdown]),
    PlanDayTemplate('Pull A', [_asMain(_barbellRow), _pulldown, _rearDelt, _curl, _hammerCurl]),
    const PlanDayTemplate('Legs A', [_squat, _rdl, _legPress, _legCurl, _calves, _crunch]),
    PlanDayTemplate('Push B', [_asMain(_ohp), _machinePress, _fly, _cableLateral, _overheadExt]),
    const PlanDayTemplate('Pull B', [_tBarRow, _seatedRow, _rearDeltRow, _shrug, _inclineCurl]),
    const PlanDayTemplate('Legs B', [_deadlift, _frontSquat, _lunge, _legExtension, _seatedCalves, _legRaise]),
  ];

  /// The split for a number of training days (3 to 6).
  static List<PlanDayTemplate> forDays(int days) {
    if (days <= 3) return fullBody;
    if (days == 4) return upperLower;
    if (days == 5) return bro;
    return pushPullLegs;
  }

  /// Split name for a number of training days.
  static String splitNameFor(int days) {
    if (days <= 3) return 'Full body';
    if (days == 4) return 'Upper / lower';
    if (days == 5) return 'Bro split';
    return 'Push / pull / legs';
  }

  // ---- Goals and doses -----------------------------------------------------

  /// Maps the plan builder's goal label to a [PlanGoal].
  static PlanGoal goalFromLabel(String label) {
    final l = label.toLowerCase();
    if (l.contains('strength')) return PlanGoal.strength;
    if (l.contains('fat') || l.contains('loss')) return PlanGoal.fatLoss;
    if (l.contains('muscle') || l.contains('hypertrophy')) return PlanGoal.muscle;
    return PlanGoal.general;
  }

  /// Sets and reps for a slot. Main lifts are heavier and lower-rep;
  /// beginners do a set less on the big lifts, advanced lifters a set more.
  static PlanDose doseFor(SlotRole role, PlanGoal goal, {String level = 'Beginner'}) {
    final PlanDose dose;
    switch (goal) {
      case PlanGoal.strength:
        dose = switch (role) {
          SlotRole.main => const PlanDose(5, '5 reps'),
          SlotRole.secondary => const PlanDose(4, '6-8 reps'),
          SlotRole.accessory => const PlanDose(3, '8-12 reps'),
          SlotRole.core => const PlanDose(3, '10-15 reps'),
        };
      case PlanGoal.muscle:
        dose = switch (role) {
          SlotRole.main => const PlanDose(4, '6-10 reps'),
          SlotRole.secondary => const PlanDose(3, '8-12 reps'),
          SlotRole.accessory => const PlanDose(3, '10-15 reps'),
          SlotRole.core => const PlanDose(3, '12-15 reps'),
        };
      case PlanGoal.fatLoss:
        dose = switch (role) {
          SlotRole.main => const PlanDose(3, '10-12 reps'),
          SlotRole.secondary => const PlanDose(3, '12-15 reps'),
          SlotRole.accessory => const PlanDose(3, '12-15 reps'),
          SlotRole.core => const PlanDose(3, '15-20 reps'),
        };
      case PlanGoal.general:
        dose = switch (role) {
          SlotRole.main => const PlanDose(3, '8-10 reps'),
          SlotRole.secondary => const PlanDose(3, '8-12 reps'),
          SlotRole.accessory => const PlanDose(3, '10-12 reps'),
          SlotRole.core => const PlanDose(3, '12-15 reps'),
        };
    }
    final lvl = level.toLowerCase();
    final bigLift = role == SlotRole.main || role == SlotRole.secondary;
    if (bigLift && lvl.startsWith('beginner') && dose.sets > 3) {
      return PlanDose(dose.sets - 1, dose.reps);
    }
    if (role == SlotRole.main && lvl.startsWith('advanced')) {
      return PlanDose(dose.sets + 1, dose.reps);
    }
    return dose;
  }

  /// Fat-loss finisher: real cardio. Beginners at home get jumping jacks,
  /// everyone else at home burpees; the gym uses the bike.
  static String cardioFinisher({required bool home, String level = 'Beginner'}) {
    if (!home) return 'Stationary Bike';
    return level.toLowerCase().startsWith('beginner') ? 'Jumping Jack' : 'Burpee';
  }

  /// Rep range from a plan's reps text: "8-12 reps" → (8, 12), "5 reps"
  /// → (5, 5). Null for minutes ("10 min") or anything unreadable.
  static ({int min, int max})? parseRepRange(String? text) {
    if (text == null || parseMinutes(text) != null) return null;
    final m = RegExp(r'(\d+)\s*(?:[-–]\s*(\d+))?').firstMatch(text);
    if (m == null) return null;
    final lo = int.tryParse(m.group(1)!);
    final hi = int.tryParse(m.group(2) ?? m.group(1)!);
    if (lo == null || hi == null || lo <= 0) return null;
    return hi >= lo ? (min: lo, max: hi) : (min: hi, max: lo);
  }

  /// Minutes from a timed entry such as "10 min". Null otherwise.
  static int? parseMinutes(String? text) {
    if (text == null) return null;
    final m = RegExp(r'(\d+)\s*min', caseSensitive: false).firstMatch(text);
    final v = m == null ? null : int.tryParse(m.group(1)!);
    return v != null && v > 0 ? v : null;
  }

  /// The catalogue entry for a slot (null only if the name went missing).
  static Exercise? exerciseFor(PlanSlot slot, {required bool home}) =>
      ExerciseData.findByName(slot.nameFor(home: home));

  /// Every name used by the templates (for a consistency test).
  static Set<String> get allNames => {
        for (final split in [fullBody, upperLower, bro, pushPullLegs])
          for (final day in split)
            for (final slot in day.slots) ...[slot.gym, slot.home],
        'Stationary Bike',
        'Jumping Jack',
        'Burpee',
      };
}
