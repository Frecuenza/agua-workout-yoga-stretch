import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';

import 'rutina_list_screen.dart';
import 'stats_screen.dart';
import 'todo_list_screen.dart';
import 'workout_list_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _indice = 0; // Plan por defecto
  final Set<int> _visitadas = {0};

  static const _paginas = [
    TodoListScreen(),
    WorkoutListScreen(),
    RutinaListScreen(),
    StatsScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    _visitadas.add(_indice);
    return Scaffold(
      // Carga diferida por pestaña: arranca rápido (solo Plan) y luego preserva
      // el estado de las pestañas visitadas para navegación fluida.
      body: IndexedStack(
        index: _indice,
        children: List.generate(_paginas.length, (i) {
          return _visitadas.contains(i) ? _paginas[i] : const SizedBox.shrink();
        }),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indice,
        onDestinationSelected: (i) => setState(() => _indice = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.checklist),
            label: context.tr('nav_plan'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.fitness_center),
            label: context.tr('nav_workouts'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.format_list_bulleted),
            label: context.tr('nav_routines'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.bar_chart),
            label: context.tr('nav_stats'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings),
            label: context.tr('nav_settings'),
          ),
        ],
      ),
    );
  }
}
