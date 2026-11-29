import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/models/rutina.dart';
import 'package:yoga_app/models/workout.dart';
import 'package:yoga_app/screens/workout_player_screen.dart';
import 'package:yoga_app/services/beep_service.dart';
import 'package:yoga_app/services/config_service.dart';
import 'package:yoga_app/services/estadisticas_service.dart';
import 'package:yoga_app/services/rutina_service.dart';
import 'package:yoga_app/services/tts_service.dart';
import 'package:yoga_app/services/workout_service.dart';

class _BeepSpy extends BeepService {
  final List<String> llamadas = [];

  @override
  Future<void> aviso() async => llamadas.add('aviso');

  @override
  Future<void> repeticion() async => llamadas.add('repeticion');

  @override
  Future<void> fin() async => llamadas.add('fin');

  @override
  Future<void> workoutCompletado() async => llamadas.add('cuenco');

  @override
  Future<void> dispose() async {}
}

Future<void> _armarPlayer(
  WidgetTester tester, {
  required Rutina rutina,
  required _BeepSpy beeps,
  int intervalo = 3,
  int conteo = 3,
}) async {
  SharedPreferences.setMockInitialValues({});
  final config = ConfigService();
  await config.ready;
  await config.setIntervaloRepeticiones(intervalo);
  await config.setSegundosConteo(conteo);

  final rutinas = RutinaService();
  await rutinas.ready;
  await rutinas.addRutina(rutina);
  final workouts = WorkoutService();
  await workouts.ready;
  final stats = EstadisticasService();
  await stats.ready;

  final workout = Workout(
    id: 'w',
    nombre: 'Entrenamiento',
    rutinaIds: ['r'],
    descansoSegundos: 0,
  );

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: rutinas),
        ChangeNotifierProvider.value(value: workouts),
        ChangeNotifierProvider.value(value: config),
        ChangeNotifierProvider.value(value: stats),
        Provider<TtsService>.value(value: TtsService(config: config)),
      ],
      child: MaterialApp(
        home: WorkoutPlayerScreen(workout: workout, beeps: beeps),
      ),
    ),
  );
  await tester.pump();
}

Rutina _repeticiones() =>
    Rutina(id: 'r', nombre: 'Sentadillas', duracion: 0, repeticiones: 10);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('cada repeticion suena al llegar el conteo a 0, sin aviso', (
    tester,
  ) async {
    final beeps = _BeepSpy();
    await _armarPlayer(
      tester,
      rutina: _repeticiones(),
      beeps: beeps,
      intervalo: 5,
      conteo: 3,
    );

    // No suena al comenzar: suena recién cuando el conteo termina en 0.
    expect(beeps.llamadas, isEmpty);

    await tester.pump(const Duration(seconds: 2));
    expect(beeps.llamadas, isEmpty);

    // t=5: primera repetición (la primera también suena).
    await tester.pump(const Duration(seconds: 3));
    expect(beeps.llamadas, ['repeticion']);

    // t=10: segunda repetición, con el mismo intervalo de 5 segundos.
    await tester.pump(const Duration(seconds: 5));
    expect(beeps.llamadas, ['repeticion', 'repeticion']);
    expect(beeps.llamadas, isNot(contains('aviso')));
  });

  testWidgets('con intervalo de 3 suena la primera repeticion al llegar a 0', (
    tester,
  ) async {
    final beeps = _BeepSpy();
    await _armarPlayer(
      tester,
      rutina: _repeticiones(),
      beeps: beeps,
      intervalo: 3,
      conteo: 3,
    );

    expect(beeps.llamadas, isEmpty);
    await tester.pump(const Duration(seconds: 3));
    expect(beeps.llamadas, ['repeticion']);
    expect(beeps.llamadas, isNot(contains('aviso')));
  });

  testWidgets('la ultima repeticion usa el pitido final sin solaparlo', (
    tester,
  ) async {
    final beeps = _BeepSpy();
    await _armarPlayer(
      tester,
      rutina: Rutina(id: 'r', nombre: 'Salto', duracion: 0, repeticiones: 2),
      beeps: beeps,
      intervalo: 3,
    );

    expect(beeps.llamadas, isEmpty);
    await tester.pump(const Duration(seconds: 3));
    expect(beeps.llamadas, ['repeticion']);
    await tester.pump(const Duration(seconds: 3));
    expect(beeps.llamadas, ['repeticion', 'fin']);
  });

  testWidgets(
    'el aviso se repite en 3, 2 y 1, con el tono de repeticiones en 1',
    (tester) async {
      final beeps = _BeepSpy();
      await _armarPlayer(
        tester,
        rutina: Rutina(
          id: 'r',
          nombre: 'Plancha',
          duracion: 10,
          repeticiones: 0,
        ),
        beeps: beeps,
        conteo: 3,
      );

      await tester.pump(const Duration(seconds: 7));
      expect(beeps.llamadas, ['aviso']);

      await tester.pump(const Duration(seconds: 1));
      expect(beeps.llamadas, ['aviso', 'aviso']);

      await tester.pump(const Duration(seconds: 1));
      expect(beeps.llamadas, ['aviso', 'aviso', 'repeticion']);

      await tester.pump(const Duration(seconds: 1));
      expect(beeps.llamadas, ['aviso', 'aviso', 'repeticion', 'fin']);

      // El cuenco suena al terminar el workout, no al terminar la rutina.
      await tester.pump(const Duration(milliseconds: 700));
      expect(beeps.llamadas, ['aviso', 'aviso', 'repeticion', 'fin', 'cuenco']);
    },
  );
}
