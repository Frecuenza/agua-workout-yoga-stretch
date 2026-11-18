import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/models/rutina.dart';
import 'package:yoga_app/models/workout.dart';
import 'package:yoga_app/screens/workout_player_screen.dart';
import 'package:yoga_app/services/beep_service.dart';
import 'package:yoga_app/services/config_service.dart';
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
  Future<void> dispose() async {}
}

Future<void> _armarRepeticiones(
  WidgetTester tester, {
  required int intervalo,
  required int conteo,
  required _BeepSpy beeps,
}) async {
  SharedPreferences.setMockInitialValues({});
  final config = ConfigService();
  await config.ready;
  await config.setIntervaloRepeticiones(intervalo);
  await config.setSegundosConteo(conteo);

  final rutinas = RutinaService();
  await rutinas.ready;
  await rutinas.addRutina(
    Rutina(id: 'r', nombre: 'Sentadillas', duracion: 0, repeticiones: 10),
  );
  final workouts = WorkoutService();
  await workouts.ready;

  final workout = Workout(
    id: 'w',
    nombre: 'Piernas',
    rutinaIds: ['r'],
    descansoSegundos: 0,
  );

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: rutinas),
        ChangeNotifierProvider.value(value: workouts),
        ChangeNotifierProvider.value(value: config),
        Provider<TtsService>.value(value: TtsService(config: config)),
      ],
      child: MaterialApp(
        home: WorkoutPlayerScreen(workout: workout, beeps: beeps),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'el aviso suena antes de cada repeticion con intervalo de 5 segundos',
    (tester) async {
      final beeps = _BeepSpy();
      await _armarRepeticiones(tester, intervalo: 5, conteo: 3, beeps: beeps);

      expect(beeps.llamadas, isEmpty);

      // Quedan 3 segundos para la primera repeticion: debe avisar.
      await tester.pump(const Duration(seconds: 2));
      expect(beeps.llamadas, contains('aviso'));

      // Un intervalo despues vuelve a avisar y suena la repeticion.
      await tester.pump(const Duration(seconds: 3));
      expect(beeps.llamadas.where((b) => b == 'repeticion').length, 1);
      await tester.pump(const Duration(seconds: 2));
      expect(beeps.llamadas.where((b) => b == 'aviso').length, 2);
    },
  );

  testWidgets('el aviso suena al iniciar si el intervalo es menor al conteo', (
    tester,
  ) async {
    final beeps = _BeepSpy();
    await _armarRepeticiones(tester, intervalo: 3, conteo: 3, beeps: beeps);

    expect(beeps.llamadas, ['aviso']);
  });
}
