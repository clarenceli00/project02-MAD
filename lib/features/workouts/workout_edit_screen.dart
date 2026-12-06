import 'package:flutter/material.dart';

class WorkoutEditScreen extends StatelessWidget {
  const WorkoutEditScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO: Show the draft date, duration, and exercise list.
    // TODO: Open Exercise Edit, then validate and save through WorkoutRepository.
    return Scaffold(appBar: AppBar(title: const Text('New Workout')));
  }
}
