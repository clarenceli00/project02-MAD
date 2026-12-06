import 'package:flutter/material.dart';

import '../features/workouts/log_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _logTabIndex = 1;
  static const _destinations = [
    NavigationDestination(icon: Icon(Icons.dynamic_feed), label: 'Feed'),
    NavigationDestination(icon: Icon(Icons.fitness_center), label: 'Log'),
    NavigationDestination(icon: Icon(Icons.flag_outlined), label: 'Challenges'),
    NavigationDestination(icon: Icon(Icons.show_chart), label: 'Progress'),
    NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
  ];

  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final title = _destinations[_selectedIndex].label;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          for (final (index, destination) in _destinations.indexed)
            if (index == _logTabIndex)
              const LogScreen()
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
