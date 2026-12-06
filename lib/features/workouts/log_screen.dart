import 'package:flutter/material.dart';

import 'workout_edit_screen.dart';

class LogScreen extends StatelessWidget {
  const LogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO: Load workout history and open the editor for existing workouts.
    // TODO: Add loading and retry states and a Next Workout entry point.
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('No workouts logged yet.'),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const WorkoutEditScreen(),
                ),
              );
            },
            icon: const Icon(Icons.add),
            label: const Text('New Workout'),
          ),
        ],
      ),
    );
  }
}
