import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/workout_service.dart';
import 'workout_form_screen.dart';
import 'workout_player_screen.dart';

class WorkoutListScreen extends StatelessWidget {
  const WorkoutListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Workouts'),
        backgroundColor: const Color(0xFF6B8E5A),
        foregroundColor: Colors.white,
      ),
      body: Consumer<WorkoutService>(
        builder: (context, service, child) {
          final workouts = service.workouts;
          if (workouts.isEmpty) {
            return const Center(
              child: Text('No hay workouts. ¡Crea uno!'),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: workouts.length,
            itemBuilder: (context, index) {
              final w = workouts[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE8D5C4),
                    child: Icon(Icons.fitness_center, color: Color(0xFF8B7355)),
                  ),
                  title: Text(w.nombre),
                  subtitle: Text(
                    '${w.rutinaIds.length} ${w.rutinaIds.length == 1 ? 'rutina' : 'rutinas'}'
                    '${w.descripcion != null && w.descripcion!.isNotEmpty ? ' · ${w.descripcion}' : ''}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.play_circle_filled,
                            color: Color(0xFF6B8E5A), size: 32),
                        tooltip: 'Iniciar workout',
                        onPressed: w.rutinaIds.isEmpty
                            ? null
                            : () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        WorkoutPlayerScreen(workout: w),
                                  ),
                                );
                              },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () => service.deleteWorkout(w.id),
                      ),
                    ],
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => WorkoutFormScreen(workout: w),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF6B8E5A),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const WorkoutFormScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
