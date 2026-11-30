import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/models/todo_item.dart';
import 'package:yoga_app/models/workout.dart';
import 'package:yoga_app/screens/todo_list_screen.dart';
import 'package:yoga_app/screens/workout_list_screen.dart';
import 'package:yoga_app/services/config_service.dart';
import 'package:yoga_app/services/rutina_service.dart';
import 'package:yoga_app/services/todo_service.dart';
import 'package:yoga_app/services/workout_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('swipe derecha en workout agrega un to-do', (tester) async {
    SharedPreferences.setMockInitialValues({});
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
    expect(find.text('Nuevo to-do'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Comprar banda elástica');
    await tester.tap(find.text('Agregar'));
    await tester.pumpAndSettle();

    expect(todos.pendientesDeWorkout('w1'), 1);
    expect(todos.deWorkout('w1').single.texto, 'Comprar banda elástica');
  });

  testWidgets('To-do muestra pendientes por workout y permite completarlos', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final workouts = WorkoutService();
    await workouts.ready;
    await workouts.addWorkout(Workout(id: 'w1', nombre: 'Piernas'));
    final todos = TodoService();
    await todos.ready;
    await todos.agregar(
      TodoItem(id: 't1', workoutId: 'w1', texto: 'Comprar banda'),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: workouts),
          ChangeNotifierProvider.value(value: todos),
        ],
        child: const MaterialApp(home: TodoListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Piernas'), findsOneWidget);
    expect(find.text('Comprar banda'), findsOneWidget);
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(todos.deWorkout('w1').single.hecho, isTrue);
  });
}
