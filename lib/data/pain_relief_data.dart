import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:flutter/material.dart';

class PainReliefData {
  static const List<String> filters = [
    'All',
    'Post-workout',
    'Desk relief',
    'Mobility',
  ];

  static final List<Map<String, dynamic>> painZones = [
    {
      'id': 'legs',
      'title': 'Leg Pain Relief',
      'subtitle': 'Soreness from running or leg day',
      'icon': Icons.directions_run_rounded,
      'color': ColorManager.warningText,
      'categories': ['Post-workout', 'Mobility'],
      'matchKeywords': ['leg', 'squat', 'quad', 'hamstring', 'calf', 'glute', 'lower', 'run'],
      'routines': [
        {
          'name': 'Calf Stretch',
          'duration': 45,
          'howTo': 'Stand facing a wall with one foot back, heel flat on the floor. Lean your hips forward gently until you feel the stretch in your calf.',
          'breathCue': 'Slow exhales to soften the calf.',
          'sideNote': 'Switch legs halfway',
        },
        {
          'name': 'Hamstring Reach',
          'duration': 60,
          'howTo': 'Sit tall with one leg straight and the other bent in. Hinge from your hips and reach toward your toes with a flat back.',
          'breathCue': 'Inhale tall, exhale a little deeper.',
          'sideNote': 'Switch legs halfway',
        },
        {
          'name': 'Quad Pull',
          'duration': 45,
          'howTo': 'Stand tall holding a wall for balance. Pull your ankle toward your glutes while keeping your knees close together.',
          'breathCue': 'Keep breathing steady and relax your shoulders.',
          'sideNote': 'Switch legs halfway',
        },
        {
          'name': 'Butterfly Stretch',
          'duration': 60,
          'howTo': 'Sit with the soles of your feet together. Let your knees drop gently outward and hinge forward slightly.',
          'breathCue': 'Deep belly breaths as your inner thighs release.',
        },
        {
          'name': 'Legs Up the Wall',
          'duration': 90,
          'howTo': 'Lie on your back with your legs resting straight up against a wall and arms relaxed at your sides.',
          'breathCue': 'Slow 4-second inhales and 6-second exhales.',
        },
      ],
    },
    {
      'id': 'lower_back',
      'title': 'Lower Back Ease',
      'subtitle': 'Relief for desk workers & deadlifts',
      'icon': Icons.weekend_rounded,
      'color': ColorManager.infoText,
      'categories': ['Desk relief', 'Post-workout', 'Mobility'],
      'matchKeywords': ['back', 'deadlift', 'rdl', 'row', 'core', 'spine'],
      'routines': [
        {
          'name': 'Cat-Cow Stretch',
          'duration': 60,
          'howTo': 'On hands and knees, alternate arching your back up toward the ceiling and dipping your belly down smoothly.',
          'breathCue': 'Inhale on cow, exhale on cat.',
        },
        {
          'name': "Child's Pose",
          'duration': 60,
          'howTo': 'Kneel back onto your heels, reach your arms forward on the floor, and rest your forehead down comfortably.',
          'breathCue': 'Breathe wide into your lower ribs and back.',
        },
        {
          'name': 'Cobra Stretch',
          'duration': 45,
          'howTo': 'Lie face down, place hands under your shoulders, and gently press your chest up while keeping hips on the mat.',
          'breathCue': 'Relax your glutes and exhale softly.',
        },
        {
          'name': 'Knee to Chest',
          'duration': 60,
          'howTo': 'Lie on your back and gently hug one knee toward your chest while the other leg stays relaxed.',
          'breathCue': 'Exhale as you draw the knee closer.',
          'sideNote': 'Switch legs halfway',
        },
        {
          'name': 'Spinal Twist',
          'duration': 45,
          'howTo': 'Lie on your back, drop both bent knees gently to one side, and keep both shoulders resting on the floor.',
          'breathCue': 'Slow exhales to unwind tension.',
          'sideNote': 'Switch sides halfway',
        },
      ],
    },
    {
      'id': 'neck_shoulders',
      'title': 'Neck & Shoulders',
      'subtitle': 'Reduce tension and stiffness',
      'icon': Icons.accessibility_new_rounded,
      'color': ColorManager.violet,
      'categories': ['Desk relief', 'Post-workout'],
      'matchKeywords': ['shoulder', 'overhead', 'press', 'trap', 'upper', 'neck'],
      'routines': [
        {
          'name': 'Neck Rolls',
          'duration': 45,
          'howTo': 'Drop your chin to your chest and roll slowly from shoulder to shoulder in gentle half-circles.',
          'breathCue': 'Unclench your jaw and exhale slowly.',
        },
        {
          'name': 'Shoulder Shrugs',
          'duration': 45,
          'howTo': 'Lift both shoulders up toward your ears, hold briefly for 2 seconds, then let them drop completely.',
          'breathCue': 'Inhale up, sigh out as they drop.',
        },
        {
          'name': 'Cross-Body Arm Stretch',
          'duration': 45,
          'howTo': 'Bring one straight arm across your chest and gently pull it in with the opposite hand above or below the elbow.',
          'breathCue': 'Keep the stretched shoulder down away from your ear.',
          'sideNote': 'Switch arms halfway',
        },
        {
          'name': 'Upper Trapezius Stretch',
          'duration': 45,
          'howTo': 'Sit tall and tilt your ear toward one shoulder. Rest the same-side hand lightly on your head for extra stretch.',
          'breathCue': 'Let the opposite shoulder melt downward.',
          'sideNote': 'Switch sides halfway',
        },
      ],
    },
    {
      'id': 'chest_shoulders',
      'title': 'Chest & Front Shoulders',
      'subtitle': 'Open up after bench press or desk work',
      'icon': Icons.self_improvement_rounded,
      'color': ColorManager.primaryText,
      'categories': ['Post-workout', 'Desk relief'],
      'matchKeywords': ['chest', 'bench', 'push', 'pec', 'bicep', 'fly'],
      'routines': [
        {
          'name': 'Doorway Pec Stretch',
          'duration': 60,
          'howTo': 'Place your forearms on a doorframe at shoulder height and step one foot forward gently until your chest opens.',
          'breathCue': 'Steady chest-opening inhales.',
        },
        {
          'name': 'Behind-the-Back Clasp',
          'duration': 45,
          'howTo': 'Interlace your fingers behind your lower back, draw your shoulder blades together, and lift your hands slightly.',
          'breathCue': 'Keep your chin level and exhale slowly.',
        },
        {
          'name': 'Thread the Needle',
          'duration': 60,
          'howTo': 'From all fours, slide one arm under your body until your shoulder rests gently on the mat.',
          'breathCue': 'Relax your neck and breathe into the upper back.',
          'sideNote': 'Switch sides halfway',
        },
        {
          'name': 'Wall Angels',
          'duration': 45,
          'howTo': 'Stand with your upper back and head near a wall. Slowly glide your bent arms up and down like a snow angel.',
          'breathCue': 'Exhale as you lower your elbows.',
        },
      ],
    },
    {
      'id': 'hips_glutes',
      'title': 'Hips & Glutes',
      'subtitle': 'Loosen tight hips from sitting or squats',
      'icon': Icons.airline_seat_recline_extra_rounded,
      'color': ColorManager.accentLight,
      'categories': ['Desk relief', 'Mobility', 'Post-workout'],
      'matchKeywords': ['hip', 'glute', 'squat', 'lunge', 'deadlift', 'leg'],
      'routines': [
        {
          'name': 'Figure-4 Glute Stretch',
          'duration': 60,
          'howTo': 'Lie on your back, cross one ankle over the opposite knee, and gently pull the uncrossed thigh toward you.',
          'breathCue': 'Soften your hip with each exhale.',
          'sideNote': 'Switch sides halfway',
        },
        {
          'name': 'Kneeling Hip Flexor',
          'duration': 60,
          'howTo': 'Kneel on one knee with the front foot flat. Tuck your pelvis slightly and shift forward until the front of the hip stretches.',
          'breathCue': 'Avoid arching your lower back.',
          'sideNote': 'Switch sides halfway',
        },
        {
          'name': '90/90 Hip Switch',
          'duration': 45,
          'howTo': 'Sit with both knees bent at 90° and smoothly rotate both knees side to side while staying upright.',
          'breathCue': 'Move slowly and breathe through the rotation.',
        },
        {
          'name': 'Deep Squat Hold',
          'duration': 45,
          'howTo': 'Lower into a comfortable deep squat, press your elbows gently against your inner knees, and hold a proud chest.',
          'breathCue': 'Use a doorframe or post for balance if needed.',
        },
      ],
    },
    {
      'id': 'knees',
      'title': 'Knee Mobility',
      'subtitle': 'Gentle movements for stiff knees',
      'icon': Icons.airline_seat_legroom_extra_rounded,
      'color': ColorManager.successText,
      'categories': ['Mobility'],
      'matchKeywords': ['knee', 'leg', 'squat', 'lunge', 'run'],
      'routines': [
        {
          'name': 'Seated Leg Lifts',
          'duration': 45,
          'howTo': 'Sit tall in a chair, straighten one knee slowly, squeeze your thigh for 2 seconds, then lower with control.',
          'breathCue': 'Exhale as you lift.',
          'sideNote': 'Switch legs halfway',
        },
        {
          'name': 'Standing Hamstring Curl',
          'duration': 45,
          'howTo': 'Hold a wall or chair for balance and smoothly bend your heel up toward your glute without swinging.',
          'breathCue': 'Keep your thighs side by side.',
          'sideNote': 'Switch legs halfway',
        },
        {
          'name': 'Gentle Calf Raises',
          'duration': 30,
          'howTo': 'Rise smoothly onto the balls of your feet, pause briefly at the top, and lower your heels slowly.',
          'breathCue': 'Steady, controlled tempo.',
        },
        {
          'name': 'Wall Sit (Gentle)',
          'duration': 30,
          'howTo': 'Slide your back down a wall to a shallow, pain-free angle and hold gently to warm up knee support muscles.',
          'breathCue': 'Keep breathing evenly; stop if any sharp pain occurs.',
        },
      ],
    },
    {
      'id': 'wrists_forearms',
      'title': 'Wrists & Forearms',
      'subtitle': 'Relief for heavy lifting & typing',
      'icon': Icons.pan_tool_rounded,
      'color': ColorManager.calorieText,
      'categories': ['Desk relief', 'Mobility'],
      'matchKeywords': ['arm', 'bicep', 'tricep', 'pull', 'row', 'curl', 'forearm', 'wrist'],
      'routines': [
        {
          'name': 'Wrist Flexor Stretch',
          'duration': 40,
          'howTo': 'Extend one arm straight with palm facing up. Gently pull your fingers down and back with the other hand.',
          'breathCue': 'Ease off if it feels sharp; keep it mild.',
          'sideNote': 'Switch hands halfway',
        },
        {
          'name': 'Wrist Extensor Stretch',
          'duration': 40,
          'howTo': 'Extend one arm straight with palm facing down. Gently press the back of your hand toward you.',
          'breathCue': 'Relax your shoulder down.',
          'sideNote': 'Switch hands halfway',
        },
        {
          'name': 'Prayer Wrist Circles',
          'duration': 30,
          'howTo': 'Interlace your fingers in front of your chest and draw slow, smooth figure-eight circles with both wrists.',
          'breathCue': 'Keep the motion smooth and unhurried.',
        },
      ],
    },
  ];

  static int totalDurationSeconds(Map<String, dynamic> zone) {
    final routines = zone['routines'] as List<dynamic>? ?? const [];
    var total = 0;
    for (final item in routines) {
      total += (item['duration'] as num?)?.toInt() ?? 0;
    }
    return total;
  }

  static String formatTotalMinutes(Map<String, dynamic> zone) {
    final secs = totalDurationSeconds(zone);
    final mins = (secs / 60).ceil();
    return '~$mins min';
  }

  /// Matches a workout label (e.g. "Chest day", "Back and biceps thickness")
  /// to the most relevant pain relief zone, or null if no strong match exists.
  static Map<String, dynamic>? recommendedZoneForWorkout(String? workoutName) {
    final query = workoutName?.trim().toLowerCase() ?? '';
    if (query.isEmpty) return null;

    Map<String, dynamic>? bestZone;
    var bestScore = 0;
    for (final zone in painZones) {
      final keywords = (zone['matchKeywords'] as List<dynamic>? ?? const [])
          .map((e) => e.toString().toLowerCase());
      var score = 0;
      for (final kw in keywords) {
        if (query.contains(kw)) score++;
      }
      if (score > bestScore) {
        bestScore = score;
        bestZone = zone;
      }
    }
    return bestZone;
  }
}
