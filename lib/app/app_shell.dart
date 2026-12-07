import 'package:flutter/material.dart';

import '../features/feed/feed_screen.dart';
import '../features/next_workout/next_workout_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/progress/progress_screen.dart';
import '../features/workouts/log_screen.dart';
import '../features/workouts/workout.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _feedTabIndex = 0;
  static const _logTabIndex = 1;
  static const _progressTabIndex = 3;
  static const _profileTabIndex = 4;
  static const _destinations = [
    NavigationDestination(icon: Icon(Icons.dynamic_feed), label: 'Feed'),
    NavigationDestination(icon: Icon(Icons.fitness_center), label: 'Log'),
    NavigationDestination(icon: Icon(Icons.flag_outlined), label: 'Challenges'),
    NavigationDestination(icon: Icon(Icons.show_chart), label: 'Progress'),
    NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
  ];

  int _selectedIndex = _feedTabIndex;
  WeightUnit _preferredWeightUnit = WeightUnit.lb;
  final _workouts = <Workout>[];

  Future<void> _openNextWorkout() async {
    final workout = await Navigator.of(context).push<Workout>(
      MaterialPageRoute<Workout>(
        builder: (_) => NextWorkoutScreen(
          workouts: _workouts,
          preferredWeightUnit: _preferredWeightUnit,
        ),
      ),
    );
    if (!mounted || workout == null) return;
    _saveWorkout(workout, null);
  }

  void _saveWorkout(Workout workout, int? index) {
    // TODO: Load and save workout history through WorkoutRepository.
    setState(() {
      if (index == null) {
        _workouts.insert(0, workout);
      } else {
        _workouts[index] = workout;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = _destinations[_selectedIndex].label;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (_selectedIndex == _feedTabIndex)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: TextButton.icon(
                onPressed: () {
                  // TODO: Open ShareWorkoutScreen with the user's saved workouts.
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Workout sharing is coming soon.'),
                    ),
                  );
                },
                icon: const Icon(Icons.add),
                label: const Text('New Post'),
              ),
            ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          for (final (index, destination) in _destinations.indexed)
            if (index == _feedTabIndex)
              const FeedScreen()
            else if (index == _logTabIndex)
              LogScreen(
                workouts: _workouts,
                onWorkoutSaved: _saveWorkout,
                onNextWorkout: _openNextWorkout,
                preferredWeightUnit: _preferredWeightUnit,
              )
            else if (index == _progressTabIndex)
              ProgressScreen(
                workouts: _workouts,
                weightUnit: _preferredWeightUnit,
                onNextWorkout: _openNextWorkout,
              )
            else if (index == _profileTabIndex)
              ProfileScreen(
                onWeightUnitChanged: (unit) {
                  setState(() => _preferredWeightUnit = unit);
                },
              )
            else
              Center(child: Text('${destination.label} is coming soon.')),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: _destinations,
      ),
    );
  }
}
