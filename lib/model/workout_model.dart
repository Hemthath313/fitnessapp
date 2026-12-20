class WorkoutModel {
  final String id;
  final String name;
  final int setNumber;
  final int repNumber;
  final DateTime dateTime;

  /// The plan's reps as written, e.g. "8-12", "5" or "10 min". Null for
  /// plans saved before this existed (the workout then uses its defaults).
  final String? reps;

  WorkoutModel({
    required this.id,
    required this.name,
    required this.repNumber,
    required this.setNumber,
    required this.dateTime,
    this.reps,
  });

  /// "10 min" for timed cardio, else "3 × 8-12" (or "3 × 8" for old plans).
  String get doseText {
    final r = reps;
    if (r != null && r.contains('min')) return r;
    return '$setNumber × ${r ?? repNumber}';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'repNumber': repNumber,
      'setNumber': setNumber,
      'dateTime': dateTime.toIso8601String(),
      if (reps != null) 'reps': reps,
    };
  }

  factory WorkoutModel.fromMap(Map<String, dynamic> map) {
    DateTime parsedDate;
    final dt = map['dateTime'];
    if (dt is String) {
      parsedDate = DateTime.tryParse(dt) ?? DateTime.now();
    } else if (dt is DateTime) {
      parsedDate = dt;
    } else {
      parsedDate = DateTime.now();
    }
    return WorkoutModel(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      repNumber: (map['repNumber'] as num?)?.toInt() ?? 0,
      setNumber: (map['setNumber'] as num?)?.toInt() ?? 0,
      dateTime: parsedDate,
      reps: map['reps']?.toString(),
    );
  }
}
