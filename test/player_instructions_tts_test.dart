import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/models/instruccion.dart';
import 'package:yoga_app/models/rutina.dart';
import 'package:yoga_app/models/workout.dart';
import 'package:yoga_app/screens/workout_player_screen.dart';
import 'package:yoga_app/services/beep_service.dart';
import 'package:yoga_app/services/config_service.dart';
import 'package:yoga_app/services/rutina_service.dart';
import 'package:yoga_app/services/tts_service.dart';
import 'package:yoga_app/services/workout_service.dart';

import 'test_locale.dart';

class _TtsSpy extends TtsService {
  final List<String> instrucciones = [];

  _TtsSpy({required ConfigService config}) : super(config: config);

  @override
  Future<void> hablar({
    required String titulo,
    String? descripcion,
    required ModoLecturaVoz modo,
  }) async {}

  @override
  Future<void> hablarInstruccion(String texto) async {
    instrucciones.add(texto);
  }
}

class _BeepSpy extends BeepService {
  @override
  Future<void> aviso() async {}

  @override
  Future<void> repeticion() async {}

  @override
  Future<void> fin() async {}

  @override
  Future<void> dispose() async {}
}

Future<_TtsSpy> _armarInstrucciones(
  WidgetTester tester, {
  required ConfigService config,
  required List<Rutina> rutinas,
}) async {
  final servicioRutinas = RutinaService();
  await servicioRutinas.ready;
  for (final rutina in rutinas) {
    await servicioRutinas.addRutina(rutina);
  }
  final workouts = WorkoutService();
  await workouts.ready;

  final tts = _TtsSpy(config: config);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => testLocaleService()),
        ChangeNotifierProvider.value(value: servicioRutinas),
        ChangeNotifierProvider.value(value: workouts),
        ChangeNotifierProvider.value(value: config),
        Provider<TtsService>.value(value: tts),
      ],
      child: MaterialApp(
        home: WorkoutPlayerScreen(
          workout: Workout(
            id: 'w',
            nombre: 'Rutina',
            rutinaIds: rutinas.map((r) => r.id).toList(),
            descansoSegundos: 0,
          ),
          beeps: _BeepSpy(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return tts;
}

Rutina _rutinaInstrucciones() => Rutina(
  id: 'r',
  nombre: 'Respiración',
  duracion: 15,
  repeticiones: 0,
  instrucciones: const [
    Instruccion(texto: 'Inhala', duracionSegundos: 10),
    Instruccion(texto: 'Salta', repeticiones: 5),
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('la voz lee el texto y las repeticiones, nunca los segundos', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'idioma_app': 'es'});
    final config = ConfigService();
    await config.ready;
    await config.setLeerInstrucciones(true);

    final rutina = Rutina(
      id: 'r',
      nombre: 'Respiración',
      duracion: 15,
      repeticiones: 0,
      instrucciones: const [
        Instruccion(texto: 'Inhala', duracionSegundos: 10),
        Instruccion(texto: 'Salta', repeticiones: 5),
      ],
    );
    final rutinas = RutinaService();
    await rutinas.ready;
    await rutinas.addRutina(rutina);
    final workouts = WorkoutService();
    await workouts.ready;

    final tts = _TtsSpy(config: config);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: rutinas),
          ChangeNotifierProvider.value(value: workouts),
          ChangeNotifierProvider.value(value: config),
          Provider<TtsService>.value(value: tts),
        ],
        child: MaterialApp(
          home: WorkoutPlayerScreen(
            workout: Workout(
              id: 'w',
              nombre: 'Rutina',
              rutinaIds: const ['r'],
              descansoSegundos: 0,
            ),
            beeps: _BeepSpy(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tts.instrucciones, ['Inicio. Inhala']);
    expect(tts.instrucciones.join(' '), isNot(contains('segundos')));

    // El siguiente paso es por repeticiones: sí se lee la cantidad.
    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();

    // El «Inicio» es solo del primer paso de la rutina.
    expect(tts.instrucciones, ['Inicio. Inhala', 'Salta, 5 repeticiones']);
  });

  testWidgets('«Inicio» se dice una vez por rutina, no en cada paso', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final config = ConfigService();
    await config.ready;
    await config.setLeerInstrucciones(true);

    final rutinas = RutinaService();
    await rutinas.ready;
    await rutinas.addRutina(
      Rutina(
        id: 'r1',
        nombre: 'Respiración',
        duracion: 15,
        repeticiones: 0,
        instrucciones: const [
          Instruccion(texto: 'Inhala', duracionSegundos: 10),
          Instruccion(texto: 'Exhala', duracionSegundos: 10),
        ],
      ),
    );
    await rutinas.addRutina(
      Rutina(
        id: 'r2',
        nombre: 'Estiramiento',
        duracion: 15,
        repeticiones: 0,
        instrucciones: const [
          Instruccion(texto: 'Estira', duracionSegundos: 10),
          Instruccion(texto: 'Respira', duracionSegundos: 10),
        ],
      ),
    );
    final workouts = WorkoutService();
    await workouts.ready;

    final tts = _TtsSpy(config: config);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: rutinas),
          ChangeNotifierProvider.value(value: workouts),
          ChangeNotifierProvider.value(value: config),
          Provider<TtsService>.value(value: tts),
        ],
        child: MaterialApp(
          home: WorkoutPlayerScreen(
            workout: Workout(
              id: 'w',
              nombre: 'Rutina',
              rutinaIds: const ['r1', 'r2'],
              descansoSegundos: 0,
            ),
            beeps: _BeepSpy(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tts.instrucciones, ['Inicio. Inhala']);

    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
    expect(tts.instrucciones, ['Inicio. Inhala', 'Exhala']);

    // Pasar a la otra rutina vuelve a anunciar «Inicio».
    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
    expect(tts.instrucciones, ['Inicio. Inhala', 'Exhala', 'Inicio. Estira']);
  });

  testWidgets('se puede elegir decir segundos y no repeticiones', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final config = ConfigService();
    await config.ready;
    await config.setLeerInstrucciones(true);
    await config.setDecirSegundos(true);
    await config.setDecirRepeticiones(false);

    final tts = await _armarInstrucciones(
      tester,
      config: config,
      rutinas: [_rutinaInstrucciones()],
    );

    expect(tts.instrucciones, ['Inicio. Inhala, 10 segundos']);

    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
    expect(tts.instrucciones, ['Inicio. Inhala, 10 segundos', 'Salta']);
  });

  testWidgets('con ambos detalles apagados solo se lee el texto', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final config = ConfigService();
    await config.ready;
    await config.setLeerInstrucciones(true);
    await config.setDecirRepeticiones(false);
    await config.setDecirSegundos(false);

    final tts = await _armarInstrucciones(
      tester,
      config: config,
      rutinas: [_rutinaInstrucciones()],
    );

    expect(tts.instrucciones, ['Inicio. Inhala']);

    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
    expect(tts.instrucciones, ['Inicio. Inhala', 'Salta']);
  });
}
