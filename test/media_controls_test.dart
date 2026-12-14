import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/models/instruccion.dart';
import 'package:yoga_app/models/rutina.dart';
import 'package:yoga_app/services/estadisticas_service.dart';
import 'package:yoga_app/models/workout.dart';
import 'package:yoga_app/screens/workout_player_screen.dart';
import 'package:yoga_app/services/config_service.dart';
import 'package:yoga_app/services/media_controls_service.dart';
import 'package:yoga_app/services/rutina_service.dart';
import 'package:yoga_app/services/tts_service.dart';
import 'package:yoga_app/services/workout_service.dart';

import 'test_locale.dart';

class _MediaFalso extends MediaControlsService {
  final StreamController<MediaCommand> _controller =
      StreamController<MediaCommand>.broadcast();

  int inicios = 0;
  int actualizaciones = 0;
  int detenciones = 0;

  @override
  Stream<MediaCommand> get commands => _controller.stream;

  void emitir(MediaCommand comando) => _controller.add(comando);

  @override
  Future<void> iniciar({
    required String titulo,
    required String subtitulo,
    required bool reproduciendo,
  }) async {
    inicios++;
  }

  @override
  Future<void> actualizar({
    required String titulo,
    required String subtitulo,
    required bool reproduciendo,
  }) async {
    actualizaciones++;
  }

  @override
  Future<void> detener() async {
    detenciones++;
  }
}

Future<void> _armarPlayer(
  WidgetTester tester,
  _MediaFalso media, {
  List<Rutina>? listaRutinas,
  int descansoSegundos = 6,
  EstadisticasService? estadisticas,
}) async {
  SharedPreferences.setMockInitialValues({'idioma_app': 'es'});
  final config = ConfigService();
  await config.ready;

  final rutinasDelWorkout =
      listaRutinas ??
      [Rutina(id: 'r', nombre: 'Sentadillas', duracion: 30, repeticiones: 0)];
  final rutinas = RutinaService();
  await rutinas.ready;
  for (final rutina in rutinasDelWorkout) {
    await rutinas.addRutina(rutina);
  }
  final workouts = WorkoutService();
  await workouts.ready;
  final stats = estadisticas ?? EstadisticasService();
  await stats.ready;

  final workout = Workout(
    id: 'w',
    nombre: 'Piernas',
    rutinaIds: rutinasDelWorkout.map((r) => r.id).toList(),
    descansoSegundos: descansoSegundos,
  );

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => testLocaleService()),
        ChangeNotifierProvider.value(value: rutinas),
        ChangeNotifierProvider.value(value: workouts),
        ChangeNotifierProvider.value(value: stats),
        ChangeNotifierProvider.value(value: config),
        Provider<TtsService>.value(value: TtsService(config: config)),
      ],
      child: MaterialApp(
        home: WorkoutPlayerScreen(workout: workout, mediaControls: media),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('el reproductor inicia los controles externos', (tester) async {
    final media = _MediaFalso();
    await _armarPlayer(tester, media);

    expect(media.inicios, 1);
  });

  testWidgets('pausa y reanuda desde la pantalla bloqueada', (tester) async {
    final media = _MediaFalso();
    await _armarPlayer(tester, media);

    expect(find.text('Pausar'), findsOneWidget);
    media.emitir(MediaCommand.pause);
    await tester.pump();
    await tester.pump();
    expect(find.text('Reanudar'), findsOneWidget);

    media.emitir(MediaCommand.play);
    await tester.pump();
    await tester.pump();
    expect(find.text('Pausar'), findsOneWidget);
    expect(media.actualizaciones, greaterThanOrEqualTo(2));
  });

  testWidgets('siguiente desde la pantalla bloqueada salta el descanso', (
    tester,
  ) async {
    final media = _MediaFalso();
    await _armarPlayer(
      tester,
      media,
      listaRutinas: [
        Rutina(id: 'r1', nombre: 'Sentadillas', duracion: 30, repeticiones: 0),
        Rutina(id: 'r2', nombre: 'Flexiones', duracion: 30, repeticiones: 0),
      ],
      descansoSegundos: 10,
    );

    // Empieza con la preparación, que también es un descanso.
    expect(find.text('Empezar'), findsOneWidget);
    media.emitir(MediaCommand.next);
    await tester.pump();
    await tester.pump();
    expect(find.text('Empezar'), findsNothing);
    expect(find.text('Sentadillas'), findsOneWidget);

    // Pasar de la primera rutina abre el descanso entre rutinas.
    media.emitir(MediaCommand.next);
    await tester.pump();
    await tester.pump();
    expect(find.text('Saltar descanso'), findsOneWidget);

    // Otro "siguiente" debe salir del descanso, no reiniciarlo.
    media.emitir(MediaCommand.next);
    await tester.pump();
    await tester.pump();
    expect(find.text('Saltar descanso'), findsNothing);
    expect(find.text('Flexiones'), findsOneWidget);
  });

  testWidgets('anterior desde la primera instrucción vuelve a la preparación', (
    tester,
  ) async {
    final media = _MediaFalso();
    await _armarPlayer(
      tester,
      media,
      listaRutinas: [
        Rutina(
          id: 'r1',
          nombre: 'Sentadillas',
          duracion: 0,
          instrucciones: const [
            Instruccion(texto: 'Inhala', duracionSegundos: 10),
            Instruccion(texto: 'Exhala', duracionSegundos: 10),
          ],
        ),
      ],
      descansoSegundos: 10,
    );

    expect(find.text('Empezar'), findsOneWidget);
    media.emitir(MediaCommand.next);
    await tester.pump();
    await tester.pump();
    expect(find.text('Inhala'), findsOneWidget);

    media.emitir(MediaCommand.previous);
    await tester.pump();
    await tester.pump();
    expect(find.text('Empezar'), findsOneWidget);

    // No hay nada antes de la preparación: se queda ahí.
    media.emitir(MediaCommand.previous);
    await tester.pump();
    await tester.pump();
    expect(find.text('Empezar'), findsOneWidget);
  });

  testWidgets('anterior desde la segunda rutina vuelve al descanso', (
    tester,
  ) async {
    final media = _MediaFalso();
    await _armarPlayer(
      tester,
      media,
      listaRutinas: [
        Rutina(id: 'r1', nombre: 'Sentadillas', duracion: 30, repeticiones: 0),
        Rutina(id: 'r2', nombre: 'Flexiones', duracion: 30, repeticiones: 0),
      ],
      descansoSegundos: 10,
    );

    media.emitir(MediaCommand.next); // preparación → primera rutina
    await tester.pump();
    await tester.pump();
    media.emitir(MediaCommand.next); // primera rutina → descanso
    await tester.pump();
    await tester.pump();
    media.emitir(MediaCommand.next); // descanso → segunda rutina
    await tester.pump();
    await tester.pump();
    expect(find.text('Flexiones'), findsOneWidget);

    media.emitir(MediaCommand.previous);
    await tester.pump();
    await tester.pump();
    expect(find.text('Saltar descanso'), findsOneWidget);
  });

  testWidgets('completar un workout guarda una sola estadística', (
    tester,
  ) async {
    final media = _MediaFalso();
    final stats = EstadisticasService();
    await stats.ready;
    await _armarPlayer(tester, media, descansoSegundos: 0, estadisticas: stats);

    media.emitir(MediaCommand.next);
    await tester.pump();
    await tester.pump();

    expect(find.text('¡Workout completado!'), findsOneWidget);
    expect(stats.registros, hasLength(1));
    expect(stats.registros.first.nombre, 'Piernas');
    expect(stats.registros.first.duracionSegundos, 30);

    media.emitir(MediaCommand.next);
    await tester.pump();
    await tester.pump();
    expect(stats.registros, hasLength(1));
  });

  testWidgets('salir detiene los controles externos', (tester) async {
    final media = _MediaFalso();
    await _armarPlayer(tester, media);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.tap(find.text('Salir'));
    await tester.pumpAndSettle();

    expect(find.byType(WorkoutPlayerScreen), findsNothing);
    expect(media.detenciones, greaterThanOrEqualTo(1));
  });
}
