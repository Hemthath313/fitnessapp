import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitness_app/presentation/diet_nutrition/diet_plan_screen.dart';
import 'package:fitness_app/presentation/diet_nutrition/nutrition_targets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Today's goal meal plan (bulking / cutting / maintenance): the meals from
/// the plan file with today's swaps and ticks, read from and saved to the
/// same `users/{uid}/mealRecords/{yyyy-MM-dd}` record the plan screen uses,
/// so a tick made on the Food screen and on the plan screen is the same tick.
class GoalMealPlanStore {
  GoalMealPlanStore._();

  /// The plan for a profile goal (GAIN / LOSE / MAINTAIN), or null.
  static DietPlanConfig? configForGoal(String? goal) {
    switch ((goal ?? '').toUpperCase()) {
      case 'GAIN':
        return DietPlanConfig.bulking;
      case 'LOSE':
        return DietPlanConfig.cutting;
      case 'MAINTAIN':
        return DietPlanConfig.maintain;
    }
    return null;
  }

  static String today() => DateFormat('yyyy-MM-dd').format(DateTime.now());

  static String? _uid() {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null; // Firebase not set up (tests)
    }
  }

  /// Tests replace the saved record with this.
  @visibleForTesting
  static Map<String, dynamic>? Function(String date)? recordForTesting;

  /// Today's meals, each a map with name, image, foods, calories, protein,
  /// carbs, fats, isCompleted (and isCustom for added meals).
  static Future<List<Map<String, dynamic>>> loadToday(DietPlanConfig plan,
      {String? date}) async {
    final day = date ?? today();
    final raw = await rootBundle.loadString('assets/json/${plan.assetFile}');
    final data = json.decode(raw) as Map<String, dynamic>;
    var meals = [
      for (final m in data['meals'] as List)
        {...Map<String, dynamic>.from(m as Map), 'isCompleted': false},
    ];

    Map<String, dynamic>? record;
    if (recordForTesting != null) {
      record = recordForTesting!(day);
    } else {
      final uid = _uid();
      if (uid != null) {
        try {
          final doc = await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .collection('mealRecords')
              .doc(day)
              .get();
          record = doc.data();
        } catch (e) {
          debugPrint('GoalMealPlanStore: could not load today: $e');
        }
      }
    }
    if (record != null) {
      final saved = record['swappedMeals'];
      if (saved is List && saved.isNotEmpty) {
        meals = [for (final m in saved) Map<String, dynamic>.from(m as Map)];
      }
      final done = List<String>.from(record['completedMeals'] ?? const []);
      for (final m in meals) {
        m['isCompleted'] = done.contains(m['name']);
      }
    }
    return meals;
  }

  /// Plan totals from the ticked meals.
  static ({int calories, int protein, int carbs, int fats}) eaten(
      List<Map<String, dynamic>> meals) {
    int kcal = 0, p = 0, c = 0, f = 0;
    for (final m in meals.where((m) => m['isCompleted'] == true)) {
      kcal += (m['calories'] as num?)?.toInt() ?? 0;
      p += (m['protein'] as num?)?.toInt() ?? 0;
      c += (m['carbs'] as num?)?.toInt() ?? 0;
      f += (m['fats'] as num?)?.toInt() ?? 0;
    }
    return (calories: kcal, protein: p, carbs: c, fats: f);
  }

  /// Saves today's ticks (and the meal list, keeping swaps and added meals)
  /// in the same shape the plan screen writes.
  static Future<void> saveToday(
    List<Map<String, dynamic>> meals,
    NutritionTargetSet targets, {
    String? date,
  }) async {
    final uid = _uid();
    if (uid == null) return;
    final day = date ?? today();
    final e = eaten(meals);
    int left(int goal, int used) => goal - used < 0 ? 0 : goal - used;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('mealRecords')
        .doc(day)
        .set({
      'completedMeals': [
        for (final m in meals.where((m) => m['isCompleted'] == true))
          m['name'] as String,
      ],
      'consumedCalories': e.calories,
      'consumedProtein': e.protein,
      'consumedCarbs': e.carbs,
      'consumedFats': e.fats,
      'remainingCalories': left(targets.calories, e.calories),
      'remainingProtein': left(targets.protein, e.protein),
      'remainingCarbs': left(targets.carbs, e.carbs),
      'remainingFats': left(targets.fats, e.fats),
      'swappedMeals': [
        for (final m in meals)
          {
            'name': m['name'],
            'image': m['image'],
            'calories': m['calories'],
            'protein': m['protein'],
            'carbs': m['carbs'],
            'fats': m['fats'],
            'foods': m['foods'] ?? const [],
            'isCompleted': m['isCompleted'] == true,
            'isCustom': m['isCustom'] ?? false,
          },
      ],
      'timestamp': FieldValue.serverTimestamp(),
      'lastUpdated': day,
    }, SetOptions(merge: true));
  }
}
