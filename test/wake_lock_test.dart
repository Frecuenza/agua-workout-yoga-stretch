import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/models/rutina.dart';
import 'package:yoga_app/models/workout.dart';
import 'package:yoga_app/screens/workout_player_screen.dart';
import 'package:yoga_app/services/config_service.dart';
import 'package:yoga_app/services/rutina_service.dart';
import 'package:yoga_app/services/tts_service.dart';
import 'package:yoga_app/services/wake_lock_service.dart';
import 'package:yoga_app/services/workout_service.dart';

class _WakeLockFalso implements WakeLockService {
  int adquisiciones = 0;
  int liberaciones = 0;

  @override
  Future<void> adquirir() async {
    adquisiciones++;
  }

  @override
  Future<void> liberar() async {
    liberaciones++;
  }
}

Future<void> _armarPlayer(
  WidgetTester tester, {
  required _WakeLockFalso wakeLock,
}) async {
  SharedPreferences.setMockInitialValues({});
  final config = ConfigService();
  await config.ready;

  final rutinas = RutinaService();
  await rutinas.ready;
  await rutinas.addRutina(
    Rutina(id: 'r', nombre: 'Sentadillas', duracion: 30, repeticiones: 0),
  );
  final workouts = WorkoutService();
  await workouts.ready;

  final workout = Workout(
    id: 'w',
    nombre: 'Piernas',
    rutinaIds: const ['r'],
    descansoSegundos: 6,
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
        home: WorkoutPlayerScreen(workout: workout, wakeLock: wakeLock),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('el workout adquiere el wake lock al iniciar', (tester) async {
    final wakeLock = _WakeLockFalso();
    await _armarPlayer(tester, wakeLock: wakeLock);

    expect(wakeLock.adquisiciones, 1);
    expect(wakeLock.liberaciones, 0);
  });

  testWidgets('pausar libera el wake lock y reanudar lo adquiere', (
    tester,
  ) async {
    final wakeLock = _WakeLockFalso();
    await _armarPlayer(tester, wakeLock: wakeLock);

    await tester.tap(find.text('Pausar'));
    await tester.pump();
    expect(wakeLock.liberaciones, 1);

    await tester.tap(find.text('Reanudar'));
    await tester.pump();
    expect(wakeLock.adquisiciones, 2);
  });

  testWidgets('salir del workout libera el wake lock', (tester) async {
    final wakeLock = _WakeLockFalso();
    await _armarPlayer(tester, wakeLock: wakeLock);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.tap(find.text('Salir'));
    await tester.pumpAndSettle();

    expect(find.byType(WorkoutPlayerScreen), findsNothing);
    expect(wakeLock.liberaciones, greaterThanOrEqualTo(1));
  });
}
