import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/models/instruccion.dart';
import 'package:yoga_app/models/rutina.dart';
import 'package:yoga_app/models/workout.dart';
import 'package:yoga_app/screens/workout_list_screen.dart';
import 'package:yoga_app/services/config_service.dart';
import 'package:yoga_app/services/rutina_service.dart';
import 'package:yoga_app/services/todo_service.dart';
import 'package:yoga_app/services/workout_service.dart';
import 'package:yoga_app/utils/duracion_workout.dart';

import 'test_locale.dart';

void main() {
  test('suma ejecución, preparación y descansos; ignora rutinas faltantes', () {
    final rutinas = [
      Rutina(id: 'r1', nombre: 'Uno', duracion: 90, repeticiones: 0),
      Rutina(id: 'r2', nombre: 'Dos', duracion: 0, repeticiones: 5),
    ];
    final workout = Workout(
      id: 'w',
      nombre: 'W',
      rutinaIds: const ['r1', 'r2', 'inexistente'],
      descansoSegundos: 10,
    );

    final total = segundosTotalesWorkout(
      workout,
      rutinas: rutinas,
      descansoSegundos: workout.descansoSegundos!,
      intervaloRepeticiones: 3,
    );

    // 90 s + (5 x 3 s) + 2 descansos de 10 s (preparación y entre rutinas).
    expect(total, 125);
    expect(formatearDuracionTotal(total), '2 min');
  });

  test('las instrucciones suman tiempo y repeticiones', () {
    final rutina = Rutina(
      id: 'r1',
      nombre: 'Mixta',
      duracion: 10,
      repeticiones: 4,
      instrucciones: const [
        Instruccion(texto: 'Inhala', duracionSegundos: 10),
        Instruccion(texto: 'Salta', repeticiones: 4),
      ],
    );
    final workout = Workout(
      id: 'w',
      nombre: 'W',
      rutinaIds: const ['r1'],
      descansoSegundos: 0,
    );

    final total = segundosTotalesWorkout(
      workout,
      rutinas: [rutina],
      descansoSegundos: 0,
      intervaloRepeticiones: 3,
    );

    expect(total, 22);
    expect(formatearDuracionTotal(22), '0 min');
    expect(formatearDuracionTotal(3660), '61 min');
  });

  testWidgets('el listado muestra el total con el descanso global', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'idioma_app': 'es'});
    final config = ConfigService();
    await config.ready;
    final rutinas = RutinaService();
    await rutinas.ready;
    await rutinas.addRutina(
      Rutina(id: 'r1', nombre: 'Uno', duracion: 60, repeticiones: 0),
    );
    await rutinas.addRutina(
      Rutina(id: 'r2', nombre: 'Dos', duracion: 0, repeticiones: 2),
    );
    final workouts = WorkoutService();
    await workouts.ready;
    await workouts.addWorkout(
      Workout(id: 'w', nombre: 'Mi workout', rutinaIds: const ['r1', 'r2']),
    );
    final todos = TodoService();
    await todos.ready;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => testLocaleService()),
          ChangeNotifierProvider.value(value: rutinas),
          ChangeNotifierProvider.value(value: workouts),
          ChangeNotifierProvider.value(value: config),
          ChangeNotifierProvider.value(value: todos),
        ],
        child: const MaterialApp(home: WorkoutListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // 60 s + 2 x 6 s + 2 descansos globales de 15 s = 102 s → 1 min.
    expect(find.textContaining('2 rut · 1 min'), findsOneWidget);
    expect(find.textContaining('Total aprox.'), findsNothing);

    await workouts.updateWorkout(
      workouts.workouts.first.copyWith(descansoSegundos: 5),
    );
    await tester.pumpAndSettle();

    // 60 s + 12 s + 2 x 5 s = 82 s → 1 min.
    expect(find.textContaining('2 rut · 1 min'), findsOneWidget);
  });
}
