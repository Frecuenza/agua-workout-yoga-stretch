import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/models/rutina.dart';
import 'package:yoga_app/models/todo_item.dart';
import 'package:yoga_app/models/workout.dart';
import 'package:yoga_app/screens/todo_list_screen.dart';
import 'package:yoga_app/screens/workout_list_screen.dart';
import 'package:yoga_app/services/config_service.dart';
import 'package:yoga_app/services/rutina_service.dart';
import 'package:yoga_app/services/todo_service.dart';
import 'package:yoga_app/services/workout_service.dart';

import 'test_locale.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('swipe derecha en workout lo agrega a una lista', (tester) async {
    SharedPreferences.setMockInitialValues({'idioma_app': 'es'});
    final workouts = WorkoutService();
    await workouts.ready;
    await workouts.addWorkout(Workout(id: 'w1', nombre: 'Piernas'));
    final rutinas = RutinaService();
    await rutinas.ready;
    final config = ConfigService();
    await config.ready;
    final todos = TodoService();
    await todos.ready;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => testLocaleService()),
          ChangeNotifierProvider.value(value: workouts),
          ChangeNotifierProvider.value(value: rutinas),
          ChangeNotifierProvider.value(value: config),
          ChangeNotifierProvider.value(value: todos),
        ],
        child: const MaterialApp(home: WorkoutListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.text('Piernas'), const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(find.text('Agregar al plan'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Lunes');
    await tester.tap(find.text('Agregar'));
    await tester.pumpAndSettle();

    expect(todos.cantidadDeWorkout('w1'), 1);
    expect(todos.deWorkout('w1').single.lista, 'Lunes');
  });

  testWidgets('Plan agrupa por lista y permite iniciar el workout', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'idioma_app': 'es'});
    final workouts = WorkoutService();
    await workouts.ready;
    await workouts.addWorkout(
      Workout(id: 'w1', nombre: 'Piernas', rutinaIds: const ['r1']),
    );
    final rutinas = RutinaService();
    await rutinas.ready;
    await rutinas.addRutina(
      Rutina(id: 'r1', nombre: 'Sentadilla', duracion: 30, repeticiones: 0),
    );
    final config = ConfigService();
    await config.ready;
    final todos = TodoService();
    await todos.ready;
    await todos.agregar(TodoItem(id: 't1', workoutId: 'w1', lista: 'Lunes'));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => testLocaleService()),
          ChangeNotifierProvider.value(value: workouts),
          ChangeNotifierProvider.value(value: rutinas),
          ChangeNotifierProvider.value(value: config),
          ChangeNotifierProvider.value(value: todos),
        ],
        child: const MaterialApp(home: TodoListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Lunes'), findsOneWidget);
    expect(find.text('Piernas'), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
  });

  test('reorderListas cambia el orden de los planes', () async {
    SharedPreferences.setMockInitialValues({'idioma_app': 'es'});
    final todos = TodoService();
    await todos.ready;
    await todos.agregar(TodoItem(id: '1', workoutId: 'w1', lista: 'Lunes'));
    await todos.agregar(TodoItem(id: '2', workoutId: 'w2', lista: 'Martes'));
    await todos.agregar(TodoItem(id: '3', workoutId: 'w3', lista: 'Miércoles'));

    await todos.reorderListas(['Miércoles', 'Lunes', 'Martes']);

    expect(todos.listas(), ['Miércoles', 'Lunes', 'Martes']);
  });
}
