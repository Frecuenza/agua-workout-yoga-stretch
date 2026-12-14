import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/config_service.dart';
import '../services/rutina_service.dart';
import '../services/todo_service.dart';
import '../services/workout_service.dart';
import '../utils/colores_tema.dart';
import '../utils/duracion_workout.dart';
import 'todo_list_screen.dart';
import 'workout_form_screen.dart';
import '../l10n/app_strings.dart';
import '../l10n/locale_service.dart';
import 'workout_player_screen.dart';

class WorkoutListScreen extends StatelessWidget {
  const WorkoutListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('workouts_title')),
        backgroundColor: const Color(0xFF6B8E5A),
        foregroundColor: Colors.white,
      ),
      body: Consumer4<WorkoutService, RutinaService, ConfigService, TodoService>(
        builder: (context, service, rutinasService, config, todos, child) {
          final workouts = service.workouts;
          if (workouts.isEmpty) {
            return Center(child: Text(context.tr('no_workouts')));
          }
          return ReorderableListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: workouts.length,
            buildDefaultDragHandles: false,
            onReorder: (oldIndex, newIndex) {
              if (newIndex > oldIndex) newIndex -= 1;
              final nuevoOrden = workouts.map((w) => w.id).toList();
              final id = nuevoOrden.removeAt(oldIndex);
              nuevoOrden.insert(newIndex, id);
              service.reorderWorkouts(nuevoOrden);
            },
            itemBuilder: (context, index) {
              final w = workouts[index];
              final totalSegundos = segundosTotalesWorkout(
                w,
                rutinas: rutinasService.rutinas,
                descansoSegundos:
                    w.descansoSegundos ?? config.descansoGlobalSegundos,
                intervaloRepeticiones: config.intervaloRepeticiones,
              );
              final enListas = todos.cantidadDeWorkout(w.id);
              return Dismissible(
                key: ValueKey(w.id),
                direction: DismissDirection.horizontal,
                background: Container(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.only(left: 20),
                  color: const Color(0xFF6B8E5A),
                  child: Row(
                    children: [
                      const Icon(Icons.checklist, color: Colors.white),
                      const SizedBox(width: 8),
                      Text(
                        context.tr('plan_chip'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                secondaryBackground: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  color: Theme.of(context).colorScheme.error,
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                confirmDismiss: (direction) async {
                  if (direction == DismissDirection.startToEnd) {
                    await mostrarDialogoAgregarTodo(context, w.id, w.nombre);
                    return false;
                  }
                  final confirmado = await showDialog<bool>(
                    context: context,
                    builder: (context) {
                      return AlertDialog(
                        title: Text(context.tr('delete_workout')),
                        content: Text(
                          context.tr(
                            'delete_workout_confirm',
                            params: {'name': w.nombre},
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: Text(context.tr('cancel')),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .error,
                            ),
                            onPressed: () => Navigator.pop(context, true),
                            child: Text(context.tr('delete')),
                          ),
                        ],
                      );
                    },
                  );
                  return confirmado ?? false;
                },
                onDismissed: (_) {
                  context.read<TodoService>().eliminarDeWorkout(w.id);
                  service.deleteWorkout(w.id);
                },
                child: Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  child: ListTile(
                    leading: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ReorderableDragStartListener(
                          index: index,
                          child: const Padding(
                            padding: EdgeInsets.only(right: 8),
                            child: Icon(
                              Icons.drag_indicator,
                              color: Color(0xFF8B7355),
                            ),
                          ),
                        ),
                        CircleAvatar(
                          backgroundColor: ColoresTema.bordePanel(context),
                          child: Icon(
                            Icons.fitness_center,
                            color: ColoresTema.textoSecundario(context),
                          ),
                        ),
                      ],
                    ),
                    title: Row(
                      children: [
                        Expanded(child: Text(w.nombre)),
                        if (enListas > 0)
                          Container(
                            margin: const EdgeInsets.only(left: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF6B8E5A).withAlpha(30),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$enListas',
                              style: const TextStyle(
                                color: Color(0xFF6B8E5A),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    subtitle: Text(
                      '${context.tr('routine_count_short', params: {'n': '${w.rutinaIds.length}'})} · '
                      '${formatearDuracionTotal(totalSegundos, lang: context.read<LocaleService>().language)}'
                      '${w.descripcion != null && w.descripcion!.isNotEmpty ? ' · ${w.descripcion}' : ''}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: IconButton(
                      icon: const Icon(
                        Icons.play_circle_filled,
                        color: Color(0xFF6B8E5A),
                        size: 32,
                      ),
                      tooltip: context.tr('start_workout_tooltip'),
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
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => WorkoutFormScreen(workout: w),
                        ),
                      );
                    },
                  ),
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
