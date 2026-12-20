import 'package:fitness_app/presentation/workout_splits/splits/split_overview_page.dart';
import 'package:flutter/material.dart';

/// Full body split: the real exercises for each day (3 days a week).
class FullBodyPage extends StatelessWidget {
  const FullBodyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const SplitOverviewPage(
      title: 'Full body',
      days: 3,
      intro: '3 days a week. Every session trains your whole body, so you hit each muscle three times. Best for beginners and busy weeks.',
    );
  }
}
