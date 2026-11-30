import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../models/rutina.dart';
import '../models/todo_item.dart';
import '../services/config_service.dart';
import '../services/rutina_service.dart';
import '../services/todo_service.dart';
import '../services/workout_service.dart';
import '../utils/duracion_workout.dart';
import 'workout_player_screen.dart';

class TodoListScreen extends StatelessWidget {
  const TodoListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('To-do'),
        backgroundColor: const Color(0xFF6B8E5A),
        foregroundColor: Colors.white,
      ),
      body: Consumer4<TodoService, WorkoutService, RutinaService, ConfigService>(
        builder: (context, todos, workoutsService, rutinasService, config, _) {
          final listas = todos.listas();
          if (listas.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.checklist,
                      size: 64,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Sin listas',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Deslizá un workout hacia la derecha para agregarlo a una lista.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: listas.length,
            itemBuilder: (context, index) {
              final nombreLista = listas[index];
              final items = todos.deLista(nombreLista);
              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8, bottom: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                nombreLista,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                            Text(
                              '${items.length}',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.outline,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ...items.map((item) {
                        final workout = workoutsService.getWorkout(item.workoutId);
                        if (workout == null) {
                          return const SizedBox.shrink();
                        }
                        final rutinas = workout.rutinaIds
                            .map(rutinasService.getRutina)
                            .whereType<Rutina>()
                            .toList();
                        final totalSegundos = segundosTotalesWorkout(
                          workout,
                          rutinas: rutinas,
                          descansoSegundos:
                              workout.descansoSegundos ??
                              config.descansoGlobalSegundos,
                          intervaloRepeticiones: config.intervaloRepeticiones,
                        );
                        return Dismissible(
                          key: ValueKey(item.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 12),
                            color: Theme.of(context).colorScheme.error,
                            child: const Icon(
                              Icons.delete,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          onDismissed: (_) => todos.eliminar(item.id),
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.fitness_center,
                              color: Color(0xFF6B8E5A),
                            ),
                            title: Text(workout.nombre),
                            subtitle: Text(
                              '${rutinas.length} rut · ${formatearDuracionTotal(totalSegundos)}',
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.play_arrow_rounded),
                              tooltip: 'Iniciar',
                              onPressed: rutinas.isEmpty
                                  ? null
                                  : () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => WorkoutPlayerScreen(
                                          workout: workout,
                                        ),
                                      ),
                                    ),
                            ),
                            onTap: rutinas.isEmpty
                                ? null
                                : () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => WorkoutPlayerScreen(
                                        workout: workout,
                                      ),
                                    ),
                                  ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

Future<void> mostrarDialogoAgregarTodo(
  BuildContext context,
  String workoutId,
  String workoutNombre,
) async {
  final todos = context.read<TodoService>();
  final listas = todos.listas();
  final controller = TextEditingController();
  final seleccionada = ValueNotifier<String?>(null);

  final ok = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Agregar a lista'),
        content: ValueListenableBuilder<String?>(
          valueListenable: seleccionada,
          builder: (context, sel, _) {
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    workoutNombre,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.outline,
                      fontSize: 13,
                    ),
                  ),
                  if (listas.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final l in listas)
                          ChoiceChip(
                            label: Text(l),
                            selected: sel == l,
                            onSelected: (_) {
                              seleccionada.value = l;
                              controller.text = l;
                            },
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Nombre de la lista',
                      hintText: 'Ej: Lunes',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (v) {
                      final t = v.trim();
                      seleccionada.value = listas.contains(t) ? t : null;
                    },
                    onSubmitted: (_) => Navigator.pop(context, true),
                  ),
                ],
              ),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Agregar'),
          ),
        ],
      );
    },
  );

  final nombre = controller.text.trim();
  if (ok == true && nombre.isNotEmpty) {
    todos.agregar(
      TodoItem(id: const Uuid().v4(), workoutId: workoutId, lista: nombre),
    );
  }
  WidgetsBinding.instance.addPostFrameCallback((_) {
    controller.dispose();
    seleccionada.dispose();
  });
}
