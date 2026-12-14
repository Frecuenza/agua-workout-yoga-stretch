import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/models/rutina.dart';
import 'package:yoga_app/models/workout.dart';
import 'package:yoga_app/screens/rutina_form_screen.dart';
import 'package:yoga_app/screens/workout_form_screen.dart';
import 'package:yoga_app/services/rutina_service.dart';
import 'package:yoga_app/services/workout_service.dart';

import 'test_locale.dart';

Future<WorkoutService> _pump(
  WidgetTester tester, {
  required List<Rutina> rutinas,
  List<Workout> workouts = const [],
  Workout? workout,
}) async {
  await tester.binding.setSurfaceSize(const Size(1000, 4000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({'idioma_app': 'es'});

  final rutinaService = RutinaService();
  await rutinaService.ready;
  for (final rutina in rutinas) {
    await rutinaService.addRutina(rutina);
  }
  final workoutService = WorkoutService();
  await workoutService.ready;
  for (final workout in workouts) {
    await workoutService.addWorkout(workout);
  }

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => testLocaleService()),
        ChangeNotifierProvider.value(value: rutinaService),
        ChangeNotifierProvider.value(value: workoutService),
      ],
      child: MaterialApp(home: WorkoutFormScreen(workout: workout)),
    ),
  );
  await tester.pump();
  return workoutService;
}

Finder _pantalla() => find.ancestor(
  of: find.text('Solo sin asignar'),
  matching: find.byType(Scaffold),
);

Finder _campoBusqueda() => find.byWidgetPredicate(
  (widget) =>
      widget is TextField && widget.decoration?.labelText == 'Buscar rutina',
);

Finder _rutina(String nombre) =>
    find.descendant(of: _pantalla(), matching: find.text(nombre));

List<Rutina> _rutinasBase() => [
  Rutina(id: 'libre', nombre: 'Rutina libre', duracion: 30, repeticiones: 0),
  Rutina(
    id: 'ocupada',
    nombre: 'Rutina ocupada',
    duracion: 20,
    repeticiones: 0,
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('el formulario ya no lista todas las rutinas', (tester) async {
    await _pump(tester, rutinas: _rutinasBase());
    expect(find.text('Agregar rutinas'), findsOneWidget);
    expect(find.text('Rutina libre'), findsNothing);
    expect(find.text('Rutina ocupada'), findsNothing);
  });

  testWidgets('la pantalla completa muestra por defecto solo rutinas sin '
      'asignar', (tester) async {
    await _pump(
      tester,
      rutinas: _rutinasBase(),
      workouts: [
        Workout(
          id: 'otro',
          nombre: 'Otro workout',
          rutinaIds: const ['ocupada'],
        ),
      ],
    );

    await tester.tap(find.text('Agregar'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(SwitchListTile), findsOneWidget);
    expect(find.text('Solo sin asignar'), findsOneWidget);
    expect(find.text('En otros workouts'), findsNothing);
    expect(_campoBusqueda(), findsOneWidget);
    expect(_rutina('Rutina libre'), findsOneWidget);
    expect(_rutina('Rutina ocupada'), findsNothing);
  });

  testWidgets('al desmarcar el switch se muestran todas salvo las ya '
      'agregadas al workout actual', (tester) async {
    await _pump(
      tester,
      rutinas: _rutinasBase(),
      workouts: [
        Workout(
          id: 'actual',
          nombre: 'Workout actual',
          rutinaIds: const ['libre'],
        ),
        Workout(
          id: 'otro',
          nombre: 'Otro workout',
          rutinaIds: const ['ocupada'],
        ),
      ],
      workout: Workout(
        id: 'actual',
        nombre: 'Workout actual',
        rutinaIds: const ['libre'],
      ),
    );

    await tester.tap(find.text('Agregar'));
    await tester.pumpAndSettle();

    expect(_rutina('Rutina libre'), findsNothing);
    expect(_rutina('Rutina ocupada'), findsNothing);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    expect(_rutina('Rutina libre'), findsNothing);
    expect(_rutina('Rutina ocupada'), findsOneWidget);
  });

  testWidgets('buscar y seleccionar agrega la rutina al workout', (
    tester,
  ) async {
    await _pump(
      tester,
      rutinas: _rutinasBase(),
      workouts: [
        Workout(
          id: 'otro',
          nombre: 'Otro workout',
          rutinaIds: const ['ocupada'],
        ),
      ],
    );

    await tester.tap(find.text('Agregar'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    await tester.enterText(_campoBusqueda(), 'ocupada');
    await tester.pumpAndSettle();
    expect(_rutina('Rutina ocupada'), findsOneWidget);
    expect(_rutina('Rutina libre'), findsNothing);

    await tester.enterText(_campoBusqueda(), '');
    await tester.pumpAndSettle();
    expect(_rutina('Rutina ocupada'), findsOneWidget);
    expect(_rutina('Rutina libre'), findsOneWidget);

    await tester.tap(find.widgetWithText(CheckboxListTile, 'Rutina ocupada'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agregar (1)'));
    await tester.pumpAndSettle();

    expect(find.byType(SwitchListTile), findsNothing);
    expect(find.text('Rutina ocupada'), findsOneWidget);
  });

  testWidgets('la pantalla pagina de a 10 rutinas', (tester) async {
    final rutinas = List<Rutina>.generate(
      12,
      (i) => Rutina(
        id: 'r$i',
        nombre: 'Rutina ${i.toString().padLeft(2, '0')}',
        duracion: 30,
        repeticiones: 0,
      ),
    );
    await _pump(tester, rutinas: rutinas);

    await tester.tap(find.text('Agregar'));
    await tester.pumpAndSettle();

    expect(find.text('Cargar más (2 restantes)'), findsOneWidget);
    expect(_rutina('Rutina 11'), findsOneWidget);
    expect(_rutina('Rutina 01'), findsNothing);

    await tester.tap(find.text('Cargar más (2 restantes)'));
    await tester.pumpAndSettle();
    expect(find.text('Cargar más (2 restantes)'), findsNothing);
    final lista = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      _rutina('Rutina 01'),
      120,
      scrollable: lista,
    );
    expect(_rutina('Rutina 01'), findsOneWidget);
  });

  testWidgets('reordenar guarda el orden sin error de Material', (
    tester,
  ) async {
    final service = await _pump(
      tester,
      rutinas: [
        Rutina(id: 'r1', nombre: 'Rutina 01', duracion: 30, repeticiones: 0),
        Rutina(id: 'r2', nombre: 'Rutina 02', duracion: 20, repeticiones: 0),
      ],
      workouts: [
        Workout(id: 'w', nombre: 'Workout', rutinaIds: const ['r1', 'r2']),
      ],
      workout: Workout(
        id: 'w',
        nombre: 'Workout',
        rutinaIds: const ['r1', 'r2'],
      ),
    );

    final handles = find.byType(ReorderableDragStartListener);
    expect(handles, findsNWidgets(2));
    final gesture = await tester.startGesture(tester.getCenter(handles.at(0)));
    await gesture.moveBy(const Offset(0, 10));
    await tester.pumpAndSettle();
    await gesture.moveBy(const Offset(0, 30));
    await tester.pumpAndSettle();
    await gesture.moveBy(const Offset(0, 60));
    await tester.pumpAndSettle();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Guardar Workout'));
    await tester.pumpAndSettle();
    expect(service.workouts.single.rutinaIds, ['r2', 'r1']);
  });

  testWidgets('tocar una rutina abre su editor', (tester) async {
    await _pump(
      tester,
      rutinas: [
        Rutina(id: 'r1', nombre: 'Rutina 01', duracion: 30, repeticiones: 0),
      ],
      workout: Workout(id: 'w', nombre: 'Workout', rutinaIds: const ['r1']),
    );

    await tester.tap(find.text('Rutina 01'));
    await tester.pumpAndSettle();

    expect(find.byType(RutinaFormScreen), findsOneWidget);
    expect(find.text('Editar Rutina'), findsOneWidget);
  });

  testWidgets('quitar una rutina no abre su editor', (tester) async {
    await _pump(
      tester,
      rutinas: [
        Rutina(id: 'r1', nombre: 'Rutina 01', duracion: 30, repeticiones: 0),
      ],
      workout: Workout(id: 'w', nombre: 'Workout', rutinaIds: const ['r1']),
    );

    await tester.tap(find.byTooltip('Quitar del workout'));
    await tester.pumpAndSettle();

    expect(find.byType(RutinaFormScreen), findsNothing);
    expect(find.text('Rutina 01'), findsNothing);
  });
}
