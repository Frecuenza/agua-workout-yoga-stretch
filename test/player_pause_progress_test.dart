import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/models/progreso_workout.dart';
import 'package:yoga_app/models/rutina.dart';
import 'package:yoga_app/models/workout.dart';
import 'package:yoga_app/screens/workout_player_screen.dart';
import 'package:yoga_app/services/beep_service.dart';
import 'package:yoga_app/services/config_service.dart';
import 'package:yoga_app/services/rutina_service.dart';
import 'package:yoga_app/services/tts_service.dart';
import 'package:yoga_app/services/workout_service.dart';

import 'test_locale.dart';

class _BeepSilencioso extends BeepService {
  @override
  Future<void> aviso() async {}

  @override
  Future<void> repeticion() async {}

  @override
  Future<void> fin() async {}

  @override
  Future<void> confirmacion() async {}
}

Future<WorkoutService> _armarPlayer(
  WidgetTester tester, {
  required List<Rutina> rutinas,
  int descanso = 6,
}) async {
  SharedPreferences.setMockInitialValues({'idioma_app': 'es'});
  final config = ConfigService();
  await config.ready;
  await config.setModoLecturaVoz(ModoLecturaVoz.ninguno);

  final rutinaService = RutinaService();
  await rutinaService.ready;
  for (final rutina in rutinas) {
    await rutinaService.addRutina(rutina);
  }
  final workouts = WorkoutService();
  await workouts.ready;

  final workout = Workout(
    id: 'w',
    nombre: 'Piernas',
    rutinaIds: rutinas.map((r) => r.id).toList(),
    descansoSegundos: descanso,
  );
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => testLocaleService()),
        ChangeNotifierProvider.value(value: rutinaService),
        ChangeNotifierProvider.value(value: workouts),
        ChangeNotifierProvider.value(value: config),
        Provider<TtsService>.value(value: TtsService(config: config)),
      ],
      child: MaterialApp(
        home: WorkoutPlayerScreen(workout: workout, beeps: _BeepSilencioso()),
      ),
    ),
  );
  await tester.pump();
  return workouts;
}

Rutina _rutina() =>
    Rutina(id: 'r', nombre: 'Sentadillas', duracion: 30, repeticiones: 0);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('la preparación se pausa y se reanuda sin perder el tiempo', (
    tester,
  ) async {
    await _armarPlayer(tester, rutinas: [_rutina()]);

    expect(find.text('Preparación'), findsOneWidget);
    expect(find.text('00:06'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    expect(find.text('00:04'), findsOneWidget);

    await tester.tap(find.text('Pausar'));
    await tester.pump();
    expect(find.text('Reanudar'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    expect(find.text('00:04'), findsOneWidget);

    await tester.tap(find.text('Reanudar'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('00:02'), findsOneWidget);
  });

  testWidgets('el contador grande no tapa los botones al pausar', (
    tester,
  ) async {
    await _armarPlayer(tester, rutinas: [_rutina()]);

    await tester.pump(const Duration(seconds: 3));
    expect(find.text('00:03'), findsOneWidget);
    expect(find.text('3'), findsOneWidget); // número grande del aviso

    // Aunque el número ocupe toda la pantalla, el toque llega a «Pausar».
    await tester.tap(find.text('Pausar'));
    await tester.pump();
    expect(find.text('3'), findsNothing);
    expect(find.text('Reanudar'), findsOneWidget);

    // Y al volver a reanudar, los controles siguen accesibles.
    await tester.tap(find.text('Reanudar'));
    await tester.pump();
    expect(find.text('Pausar'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('salir pide confirmación y guarda el avance', (tester) async {
    final workouts = await _armarPlayer(tester, rutinas: [_rutina()]);
    await tester.pump(const Duration(seconds: 2));

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(find.text('Salir del workout'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pump();
    expect(find.text('Preparación'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.tap(find.text('Salir'));
    await tester.pumpAndSettle();

    expect(find.byType(WorkoutPlayerScreen), findsNothing);
    final guardado = workouts.getProgreso('w');
    expect(guardado, isNotNull);
    expect(guardado!.preparando, isTrue);
    expect(guardado.descansoRestante, 4);
  });

  testWidgets('al reingresar ofrece continuar desde el tiempo guardado', (
    tester,
  ) async {
    final workouts = await _armarPlayer(tester, rutinas: [_rutina()]);
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.tap(find.text('Salir'));
    await tester.pumpAndSettle();
    // Se destruye el Navigator anterior para simular una apertura nueva.
    await tester.pumpWidget(const SizedBox.shrink());

    final workout = Workout(
      id: 'w',
      nombre: 'Piernas',
      rutinaIds: const ['r'],
      descansoSegundos: 6,
    );
    final config = ConfigService();
    await config.ready;
    final rutinas = RutinaService();
    await rutinas.ready;
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: rutinas),
          ChangeNotifierProvider.value(value: workouts),
          ChangeNotifierProvider.value(value: config),
          Provider<TtsService>.value(value: TtsService(config: config)),
        ],
        child: MaterialApp(home: WorkoutPlayerScreen(workout: workout)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Workout sin terminar'), findsOneWidget);
    expect(find.text('Reiniciar el workout'), findsOneWidget);
    expect(find.text('Continuar donde se quedó anteriormente'), findsOneWidget);

    await tester.tap(find.text('Continuar donde se quedó anteriormente'));
    await tester.pump();
    expect(find.text('Preparación'), findsOneWidget);
    expect(find.text('00:04'), findsOneWidget);
  });

  testWidgets('reiniciar descarta el progreso y vuelve al principio', (
    tester,
  ) async {
    final workouts = await _armarPlayer(tester, rutinas: [_rutina()]);
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.tap(find.text('Salir'));
    await tester.pumpAndSettle();
    expect(workouts.getProgreso('w'), isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());

    final workout = Workout(
      id: 'w',
      nombre: 'Piernas',
      rutinaIds: const ['r'],
      descansoSegundos: 6,
    );
    final config = ConfigService();
    await config.ready;
    final rutinas = RutinaService();
    await rutinas.ready;
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: rutinas),
          ChangeNotifierProvider.value(value: workouts),
          ChangeNotifierProvider.value(value: config),
          Provider<TtsService>.value(value: TtsService(config: config)),
        ],
        child: MaterialApp(home: WorkoutPlayerScreen(workout: workout)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Reiniciar el workout'));
    await tester.pump();
    expect(workouts.getProgreso('w'), isNull);
    expect(find.text('Preparación'), findsOneWidget);
    expect(find.text('00:06'), findsOneWidget);
  });

  testWidgets('continuar restaura el conteo de la rutina en curso', (
    tester,
  ) async {
    final workouts = await _armarPlayer(tester, rutinas: [_rutina()]);
    await workouts.guardarProgreso(
      ProgresoWorkout(
        workoutId: 'w',
        rutinaIds: const ['r'],
        indice: 0,
        instruccionIndice: 0,
        repeticionesHechas: 0,
        restante: 12,
        enDescanso: false,
        preparando: false,
      ),
    );
    await tester.pump();
    // El progreso se guardó después de abrir el reproductor: se simula un
    // reingreso con el mismo estado.
    await tester.pumpWidget(const SizedBox.shrink());
    final workout = Workout(
      id: 'w',
      nombre: 'Piernas',
      rutinaIds: const ['r'],
      descansoSegundos: 6,
    );
    final config = ConfigService();
    await config.ready;
    final rutinas = RutinaService();
    await rutinas.ready;
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: rutinas),
          ChangeNotifierProvider.value(value: workouts),
          ChangeNotifierProvider.value(value: config),
          Provider<TtsService>.value(value: TtsService(config: config)),
        ],
        child: MaterialApp(home: WorkoutPlayerScreen(workout: workout)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Continuar donde se quedó anteriormente'));
    await tester.pump();
    expect(find.text('Sentadillas'), findsOneWidget);
    expect(find.text('00:12'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('00:09'), findsOneWidget);
  });
}
