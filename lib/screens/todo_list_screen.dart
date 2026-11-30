import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../models/todo_item.dart';
import '../services/todo_service.dart';
import '../services/workout_service.dart';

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
      body: Consumer2<TodoService, WorkoutService>(
        builder: (context, todos, workoutsService, _) {
          final workouts = workoutsService.workouts;
          final conPendientes = workouts
              .where((w) => todos.deWorkout(w.id).isNotEmpty)
              .toList();

          if (conPendientes.isEmpty) {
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
                      'Sin pendientes',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Deslizá un workout hacia la derecha para agregar un to-do.',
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
            itemCount: conPendientes.length,
            itemBuilder: (context, index) {
              final workout = conPendientes[index];
              final items = todos.deWorkout(workout.id);
              final pendientes = items.where((i) => !i.hecho).length;
              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              workout.nombre,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                          if (pendientes > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF6B8E5A).withAlpha(30),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$pendientes',
                                style: const TextStyle(
                                  color: Color(0xFF6B8E5A),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          IconButton(
                            icon: const Icon(Icons.add, size: 20),
                            tooltip: 'Agregar to-do',
                            onPressed: () => mostrarDialogoAgregarTodo(
                              context,
                              workout.id,
                              workout.nombre,
                            ),
                          ),
                        ],
                      ),
                      ...items.map(
                        (item) => Dismissible(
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
                          child: CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            value: item.hecho,
                            onChanged: (_) => todos.toggleHecho(item.id),
                            title: Text(
                              item.texto,
                              style: TextStyle(
                                decoration: item.hecho
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: item.hecho
                                    ? Theme.of(context).colorScheme.outline
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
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
  final controller = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Nuevo to-do'),
        content: Column(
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
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: '¿Qué hay que hacer?',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => Navigator.pop(context, true),
            ),
          ],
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
  if (ok == true && controller.text.trim().isNotEmpty) {
    context.read<TodoService>().agregar(
      TodoItem(
        id: const Uuid().v4(),
        workoutId: workoutId,
        texto: controller.text.trim(),
      ),
    );
  }
  WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
}
