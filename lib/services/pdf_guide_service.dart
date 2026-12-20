import 'dart:convert';

import 'package:fitness_app/data/plan_templates.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

/// Available personalized Pro PDF guides.
enum GuideGoal {
  weightLoss,
  weightGain,
  leanMuscle,
  strength,
}

extension GuideGoalMeta on GuideGoal {
  String get id => switch (this) {
        GuideGoal.weightLoss => 'weight_loss',
        GuideGoal.weightGain => 'weight_gain',
        GuideGoal.leanMuscle => 'lean_muscle',
        GuideGoal.strength => 'strength',
      };

  String get title => switch (this) {
        GuideGoal.weightLoss => 'Weight Loss (Cutting)',
        GuideGoal.weightGain => 'Weight Gain (Bulking)',
        GuideGoal.leanMuscle => 'Lean Muscle Gain',
        GuideGoal.strength => 'Strength Building',
      };

  String get subtitle => switch (this) {
        GuideGoal.weightLoss =>
          'Calorie deficit, high protein & fat-loss workout split',
        GuideGoal.weightGain =>
          'Calorie surplus, carb-fueled meals & hypertrophy split',
        GuideGoal.leanMuscle =>
          'Modest surplus for lean tissue with progressive overload',
        GuideGoal.strength =>
          'Heavy compound focus, lower reps & recovery protocol',
      };

  String get fileName => switch (this) {
        GuideGoal.weightLoss => 'gym_buddy_weight_loss_guide.pdf',
        GuideGoal.weightGain => 'gym_buddy_weight_gain_guide.pdf',
        GuideGoal.leanMuscle => 'gym_buddy_lean_muscle_guide.pdf',
        GuideGoal.strength => 'gym_buddy_strength_guide.pdf',
      };

  int get calorieOffset => switch (this) {
        GuideGoal.weightLoss => -450,
        GuideGoal.weightGain => 400,
        GuideGoal.leanMuscle => 200,
        GuideGoal.strength => 150,
      };

  double get proteinPerKg => switch (this) {
        GuideGoal.weightLoss => 2.0,
        GuideGoal.weightGain => 1.8,
        GuideGoal.leanMuscle => 2.0,
        GuideGoal.strength => 1.8,
      };

  double get fatShare => 0.25;

  int get recommendedDays => switch (this) {
        GuideGoal.weightLoss => 4,
        GuideGoal.weightGain => 5,
        GuideGoal.leanMuscle => 4,
        GuideGoal.strength => 4,
      };

  PlanGoal get planGoal => switch (this) {
        GuideGoal.weightLoss => PlanGoal.fatLoss,
        GuideGoal.weightGain => PlanGoal.muscle,
        GuideGoal.leanMuscle => PlanGoal.muscle,
        GuideGoal.strength => PlanGoal.strength,
      };

  String get restGuidance => switch (this) {
        GuideGoal.weightLoss => '60-90 sec between sets | 10 min incline walk finisher',
        GuideGoal.weightGain => '90-120 sec on main lifts | 60 sec on accessories',
        GuideGoal.leanMuscle => '90 sec on compounds | 60 sec on isolation lifts',
        GuideGoal.strength => '2-3 min on main lifts | 90 sec on accessories',
      };

  String get dietAssetFile => switch (this) {
        GuideGoal.weightLoss => 'assets/json/cuttingdiet.json',
        GuideGoal.weightGain => 'assets/json/bulkingdiet.json',
        GuideGoal.leanMuscle => 'assets/json/maintaindiet.json',
        GuideGoal.strength => 'assets/json/maintaindiet.json',
      };

  List<String> get keyTips => switch (this) {
        GuideGoal.weightLoss => const [
            'Aim to lose 0.4-0.6 kg per week to protect muscle.',
            'Hit your daily protein target first at every meal.',
            'Walk 8,000-10,000 steps daily for steady extra burn.',
            'Sleep 7-9 hours to manage hunger hormones and recovery.',
          ],
        GuideGoal.weightGain => const [
            'Aim for a steady 0.25-0.5 kg gain per week.',
            'Spread protein evenly across 4-5 meals a day.',
            'Add liquid calories (milk/oats/banana shake) if appetite is low.',
            'Focus on progressive overload: add 1 rep or 1-2.5 kg weekly.',
          ],
        GuideGoal.leanMuscle => const [
            'Keep the surplus small to minimize fat gain.',
            'Prioritize whole foods around your training window.',
            'Track working sets in Gym Buddy to beat last week.',
            'Take 1-2 rest days weekly for muscle repair.',
          ],
        GuideGoal.strength => const [
            'Rest fully (2-3 min) before heavy main-lift sets.',
            'Stop sets with 1-2 clean reps in reserve for safe progression.',
            'Warm up with lighter ramp-up sets before top weight.',
            'Deload (reduce weight ~10-15%) every 6-8 weeks.',
          ],
      };
}

/// Calculated daily targets personalized to the user's profile.
class PdfGuideTargets {
  const PdfGuideTargets({
    required this.userName,
    required this.weightKg,
    required this.heightCm,
    required this.age,
    required this.activityLabel,
    required this.tdee,
    required this.calories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
    required this.waterLiters,
  });

  final String userName;
  final double weightKg;
  final double heightCm;
  final int age;
  final String activityLabel;
  final int tdee;
  final int calories;
  final int proteinGrams;
  final int carbsGrams;
  final int fatGrams;
  final double waterLiters;

  static double _activityMultiplier(String raw) {
    final a = raw.trim().toUpperCase();
    if (a.contains('SEDENT') || a.contains('LOW')) return 1.2;
    if (a.contains('LIGHT')) return 1.375;
    if (a.contains('VERY') || a.contains('EXTRA') || a.contains('HIGH')) {
      return 1.725;
    }
    if (a.contains('ACTIVE')) return 1.55;
    return 1.55; // Moderate default
  }

  static String _prettyActivity(String raw) {
    final a = raw.trim();
    if (a.isEmpty) return 'Moderate';
    return a[0].toUpperCase() + a.substring(1).toLowerCase();
  }

  /// Calculates personalized targets from `HomeProvider.userData`.
  static PdfGuideTargets calculate({
    required GuideGoal goal,
    required Map<String, dynamic> userData,
  }) {
    final firstName = (userData['first name'] ?? userData['name'] ?? '')
        .toString()
        .trim();
    final userName = firstName.isNotEmpty ? firstName : 'Athlete';

    final rawWeight = (userData['weight'] as num?)?.toDouble() ?? 70.0;
    final weightKg = rawWeight > 20 ? rawWeight : 70.0;

    final rawHeight = (userData['height'] as num?)?.toDouble() ?? 175.0;
    final heightCm = rawHeight > 100 ? rawHeight : 175.0;

    final rawAge = (userData['age'] as num?)?.toInt() ?? 26;
    final age = rawAge > 12 ? rawAge : 26;

    final gender = (userData['gender'] ?? 'male').toString().toLowerCase();
    final activityRaw = (userData['activity'] ?? 'MODERATE').toString();

    // Mifflin-St Jeor BMR
    final genderOffset = gender.startsWith('f') ? -161 : 5;
    final bmr = (10 * weightKg) + (6.25 * heightCm) - (5 * age) + genderOffset;
    final tdee = (bmr * _activityMultiplier(activityRaw)).round();

    final calories = (tdee + goal.calorieOffset).clamp(1200, 6000);
    final proteinGrams = (weightKg * goal.proteinPerKg).round().clamp(60, 320);
    final fatGrams = ((calories * goal.fatShare) / 9).round().clamp(35, 180);
    final remainingKcal = calories - (proteinGrams * 4) - (fatGrams * 9);
    final carbsGrams =
        (remainingKcal > 0 ? remainingKcal / 4 : 50).round().clamp(50, 800);
    final waterLiters = ((weightKg * 0.035) * 10).round() / 10;

    return PdfGuideTargets(
      userName: userName,
      weightKg: weightKg,
      heightCm: heightCm,
      age: age,
      activityLabel: _prettyActivity(activityRaw),
      tdee: tdee,
      calories: calories,
      proteinGrams: proteinGrams,
      carbsGrams: carbsGrams,
      fatGrams: fatGrams,
      waterLiters: waterLiters.clamp(2.0, 5.0),
    );
  }
}

/// Generates personalized, offline A4 PDF workout + nutrition guides.
class PdfGuideService {
  const PdfGuideService._();

  static Future<List<Map<String, dynamic>>> _loadSampleMeals(
    GuideGoal goal,
  ) async {
    try {
      final raw = await rootBundle.loadString(goal.dietAssetFile);
      final decoded = jsonDecode(raw);
      if (decoded is Map && decoded['meals'] is List) {
        return (decoded['meals'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (_) {}
    return const [];
  }

  /// Tailored safety notes included inside the PDF when the user selects
  /// active conditions.
  static List<String> notesForConditions(List<String> conditions) {
    final notes = <String>[];
    for (final c in conditions) {
      final lower = c.toLowerCase();
      if (lower.contains('knee')) {
        notes.add(
          'Knee friendly: Control the lowering phase, swap deep squats for box squats or shallow goblet squats if sore, and stop on sharp joint pain.',
        );
      } else if (lower.contains('back')) {
        notes.add(
          'Lower back care: Brace your core before every lift, avoid rounding your spine, and favor chest-supported rows over heavy bent-over rows.',
        );
      } else if (lower.contains('shoulder')) {
        notes.add(
          'Shoulder care: Warm up rotator cuffs first, use a neutral grip on presses, and stop just short of pain at the bottom of bench or dips.',
        );
      } else if (lower.contains('beginner')) {
        notes.add(
          'Beginner pace: Start light for the first 2 weeks, focus on clean form, and leave 2-3 reps in reserve on every working set.',
        );
      }
    }
    return notes;
  }

  /// Generates the full multi-page PDF bytes for [goal].
  static Future<Uint8List> generateGuidePdfBytes({
    required GuideGoal goal,
    required Map<String, dynamic> userData,
    required bool homeWorkout,
    int? daysPerWeekOverride,
    List<String> conditions = const [],
    List<Map<String, dynamic>>? mealsOverride,
  }) async {
    final targets = PdfGuideTargets.calculate(goal: goal, userData: userData);
    final meals = mealsOverride ?? await _loadSampleMeals(goal);
    final days = (daysPerWeekOverride != null && daysPerWeekOverride >= 3 && daysPerWeekOverride <= 6)
        ? daysPerWeekOverride
        : goal.recommendedDays;
    final splitDays = PlanTemplates.forDays(days);
    final conditionNotes = notesForConditions(conditions);
    final dateStr = DateFormat('d MMM yyyy').format(DateTime.now());
    final envLabel = homeWorkout ? 'Home Edition' : 'Gym Edition';

    final brandBlue = PdfColor.fromHex('#2563EB');
    final darkNavy = PdfColor.fromHex('#0F172A');
    final muted = PdfColor.fromHex('#64748B');
    final lightBg = PdfColor.fromHex('#F1F5F9');
    final border = PdfColor.fromHex('#CBD5E1');

    final pdf = pw.Document(
      title: '${goal.title} - ${targets.userName}',
      author: 'Gym Buddy Pro',
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        footer: (ctx) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 10),
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: border, width: 0.6)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Generated for ${targets.userName} | ${targets.weightKg.round()} kg | Gym Buddy Pro',
                style: pw.TextStyle(fontSize: 8.5, color: muted),
              ),
              pw.Text(
                'Page ${ctx.pageNumber} of ${ctx.pagesCount} | $dateStr',
                style: pw.TextStyle(fontSize: 8.5, color: muted),
              ),
            ],
          ),
        ),
        build: (ctx) => [
          // Header banner
          pw.Container(
            padding: const pw.EdgeInsets.all(18),
            decoration: pw.BoxDecoration(
              color: darkNavy,
              borderRadius: pw.BorderRadius.circular(10),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'MY PLAN BLUEPRINT | $envLabel'.toUpperCase(),
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromHex('#60A5FA'),
                          letterSpacing: 1.0,
                        ),
                      ),
                      pw.SizedBox(height: 6),
                      pw.Text(
                        goal.title,
                        style: pw.TextStyle(
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        goal.subtitle,
                        style: const pw.TextStyle(
                          fontSize: 10.5,
                          color: PdfColors.grey300,
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(width: 12),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      targets.userName,
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      '${targets.weightKg.round()} kg | ${targets.heightCm.round()} cm | ${targets.age}y',
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey300,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      targets.activityLabel,
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey400,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),

          // Daily Nutrition Targets
          pw.Text(
            'Your Daily Nutrition Targets',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: darkNavy,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            children: [
              _statBox('Calories', '${targets.calories} kcal',
                  'TDEE ${targets.tdee}', brandBlue, lightBg),
              pw.SizedBox(width: 8),
              _statBox('Protein', '${targets.proteinGrams} g',
                  '${(targets.proteinGrams * 4)} kcal', brandBlue, lightBg),
              pw.SizedBox(width: 8),
              _statBox('Carbs', '${targets.carbsGrams} g',
                  '${(targets.carbsGrams * 4)} kcal', brandBlue, lightBg),
              pw.SizedBox(width: 8),
              _statBox('Fats', '${targets.fatGrams} g',
                  'Water ${targets.waterLiters} L', brandBlue, lightBg),
            ],
          ),
          pw.SizedBox(height: 18),

          // Sample Meal Plan
          if (meals.isNotEmpty) ...[
            pw.Text(
              'Sample Daily Meal Structure',
              style: pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
                color: darkNavy,
              ),
            ),
            pw.SizedBox(height: 6),
            pw.Table(
              border: pw.TableBorder.all(color: border, width: 0.6),
              columnWidths: const {
                0: pw.FlexColumnWidth(2.2),
                1: pw.FlexColumnWidth(1.0),
                2: pw.FlexColumnWidth(0.9),
                3: pw.FlexColumnWidth(3.2),
              },
              children: [
                pw.TableRow(
                  decoration: pw.BoxDecoration(color: lightBg),
                  children: [
                    _cell('Meal', bold: true),
                    _cell('Calories', bold: true),
                    _cell('Protein', bold: true),
                    _cell('Example Foods', bold: true),
                  ],
                ),
                for (final m in meals.take(6))
                  pw.TableRow(
                    children: [
                      _cell((m['name'] ?? '').toString(), bold: true),
                      _cell('${m['calories'] ?? 0} kcal'),
                      _cell('${m['protein'] ?? 0} g'),
                      _cell(
                        (m['foods'] is List)
                            ? (m['foods'] as List).take(4).join(', ')
                            : '',
                      ),
                    ],
                  ),
              ],
            ),
            pw.SizedBox(height: 18),
          ],

          // Weekly Workout Split
          pw.Text(
            'Weekly Workout Plan ($days Days / Week | $envLabel)',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: darkNavy,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Rest: ${goal.restGuidance}',
            style: pw.TextStyle(fontSize: 9.5, color: muted),
          ),
          pw.SizedBox(height: 8),

          for (var i = 0; i < splitDays.length; i++) ...[
            pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 10),
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: border, width: 0.7),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Day ${i + 1}: ${splitDays[i].title}',
                    style: pw.TextStyle(
                      fontSize: 11.5,
                      fontWeight: pw.FontWeight.bold,
                      color: brandBlue,
                    ),
                  ),
                  pw.SizedBox(height: 5),
                  for (final slot in splitDays[i].slots)
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
                      child: pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Expanded(
                            child: pw.Text(
                              '- ${slot.nameFor(home: homeWorkout)}',
                              style: const pw.TextStyle(fontSize: 9.5),
                            ),
                          ),
                          pw.Text(
                            () {
                              final dose = PlanTemplates.doseFor(
                                slot.role,
                                goal.planGoal,
                              );
                              return '${dose.sets} x ${dose.reps}';
                            }(),
                            style: pw.TextStyle(
                              fontSize: 9.5,
                              fontWeight: pw.FontWeight.bold,
                              color: darkNavy,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],

          if (conditionNotes.isNotEmpty) ...[
            pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 10),
              padding: const pw.EdgeInsets.all(11),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#FEF3C7'),
                borderRadius: pw.BorderRadius.circular(8),
                border: pw.Border.all(
                  color: PdfColor.fromHex('#F59E0B'),
                  width: 0.7,
                ),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Active Conditions & Safety Notes (${conditions.join(', ')})',
                    style: pw.TextStyle(
                      fontSize: 10.5,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromHex('#92400E'),
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  for (final n in conditionNotes)
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 2.5),
                      child: pw.Text(
                        '- $n',
                        style: pw.TextStyle(
                          fontSize: 9,
                          color: PdfColor.fromHex('#78350F'),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],

          pw.SizedBox(height: 4),
          // Coaching Checklist
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: lightBg,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Key Coaching Tips & Recovery Checklist',
                  style: pw.TextStyle(
                    fontSize: 11.5,
                    fontWeight: pw.FontWeight.bold,
                    color: darkNavy,
                  ),
                ),
                pw.SizedBox(height: 6),
                for (final tip in goal.keyTips)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 3),
                    child: pw.Text(
                      '[ ]  $tip',
                      style: const pw.TextStyle(fontSize: 9.5),
                    ),
                  ),
                pw.SizedBox(height: 6),
                pw.Text(
                  'Track daily weights, meals, timers & PRs inside the Gym Buddy app.',
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontStyle: pw.FontStyle.italic,
                    color: muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  static pw.Widget _statBox(
    String label,
    String value,
    String sub,
    PdfColor accent,
    PdfColor bg,
  ) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: bg,
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              label,
              style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.blueGrey),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: accent,
              ),
            ),
            pw.SizedBox(height: 1),
            pw.Text(
              sub,
              style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.blueGrey),
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _cell(String text, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 8.5,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  /// Generates and opens the OS share / save-to-Files / print sheet.
  static Future<void> shareGuidePdf({
    required GuideGoal goal,
    required Map<String, dynamic> userData,
    required bool homeWorkout,
    int? daysPerWeekOverride,
    List<String> conditions = const [],
  }) async {
    final bytes = await generateGuidePdfBytes(
      goal: goal,
      userData: userData,
      homeWorkout: homeWorkout,
      daysPerWeekOverride: daysPerWeekOverride,
      conditions: conditions,
    );
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            bytes,
            mimeType: 'application/pdf',
            name: goal.fileName,
          ),
        ],
        subject: 'My Plan Blueprint - ${goal.title}',
        text: 'Your personalized ${goal.title} blueprint from Gym Buddy Pro.',
      ),
    );
  }
}
