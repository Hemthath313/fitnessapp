import 'package:fitness_app/presentation/workout_splits/splits/split_overview_page.dart';
import 'package:flutter/material.dart';

/// Upper / lower split: the real exercises for each day (4 days a week).
class UpperLowerPage extends StatelessWidget {
  const UpperLowerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const SplitOverviewPage(
      title: 'Upper / lower',
      days: 4,
      intro: '4 days a week. Upper body and lower body take turns, so each is trained twice with a rest day in between.',
    );
  }
}
