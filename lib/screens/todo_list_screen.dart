import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../models/rutina.dart';
import '../models/todo_item.dart';
import '../services/config_service.dart';
import '../services/rutina_service.dart';
import '../services/todo_service.dart';
import '../services/workout_service.dart';
import '../l10n/app_strings.dart';
import '../l10n/locale_service.dart';
import '../utils/duracion_workout.dart';
import 'workout_player_screen.dart';

class TodoListScreen extends StatelessWidget {
  const TodoListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('plan_title')),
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
                      context.tr('no_plans'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.tr('no_plans_hint'),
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

          return ReorderableListView.builder(
            padding: const EdgeInsets.all(16),
            buildDefaultDragHandles: false,
            itemCount: listas.length,
            onReorder: (oldIndex, newIndex) {
              if (newIndex > oldIndex) newIndex -= 1;
              final nuevoOrden = List<String>.from(listas);
              final item = nuevoOrden.removeAt(oldIndex);
              nuevoOrden.insert(newIndex, item);
              todos.reorderListas(nuevoOrden);
            },
            itemBuilder: (context, index) {
              final nombreLista = listas[index];
              final items = todos.deLista(nombreLista);
              return Card(
                key: ValueKey('plan-$nombreLista'),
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
                            ReorderableDragStartListener(
                              index: index,
                              child: const Padding(
                                padding: EdgeInsets.only(right: 8),
                                child: Icon(Icons.drag_handle, size: 20),
                              ),
                            ),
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
                        final workout = workoutsService.getWorkout(
                          item.workoutId,
                        );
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
                              '${context.tr('routine_count_short', params: {'n': '${rutinas.length}'})} · ${formatearDuracionTotal(totalSegundos, lang: context.read<LocaleService>().language)}',
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.play_arrow_rounded),
                              tooltip: context.tr('start_workout'),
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
                                      builder: (_) =>
                                          WorkoutPlayerScreen(workout: workout),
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
        title: Text(context.tr('add_to_plan')),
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
                    decoration: InputDecoration(
                      labelText: context.tr('plan_name'),
                      hintText: context.tr('plan_name_hint'),
                      border: const OutlineInputBorder(),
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
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('add')),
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
