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
import 'package:yoga_app/services/workout_service.dart';

Future<void> _armarPlayer(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final config = ConfigService();
  await config.ready;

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
      child: MaterialApp(home: WorkoutPlayerScreen(workout: workout)),
    ),
  );
  await tester.pump();
}

Future<void> _arrastrar(WidgetTester tester, Offset desde, Offset hasta) async {
  final gesture = await tester.startGesture(desde);
  await gesture.moveBy(hasta - desde);
  await tester.pump();
  await gesture.up();
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('arrastrar desde la imagen no oculta el panel', (tester) async {
    await _armarPlayer(tester);

    expect(find.byIcon(Icons.close), findsOneWidget);
    final imagen = tester.getCenter(find.byIcon(Icons.fitness_center));
    await _arrastrar(tester, imagen, imagen + const Offset(0, 120));

    expect(find.byIcon(Icons.close), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_up), findsNothing);
  });

  testWidgets('arrastrar desde la rayita oculta y restaurar desde la imagen', (
    tester,
  ) async {
    await _armarPlayer(tester);

    final rayita = tester.getCenter(find.byKey(panelHandleKey));
    await _arrastrar(tester, rayita, rayita + const Offset(0, 120));

    expect(find.byIcon(Icons.close), findsNothing);
    expect(find.byIcon(Icons.keyboard_arrow_up), findsOneWidget);

    final imagen = tester.getCenter(find.byIcon(Icons.fitness_center));
    await _arrastrar(tester, imagen, imagen - const Offset(0, 120));

    expect(find.byIcon(Icons.close), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_up), findsNothing);
  });
}
