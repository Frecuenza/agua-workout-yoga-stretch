import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/models/rutina.dart';
import 'package:yoga_app/models/workout.dart';
import 'package:yoga_app/screens/workout_form_screen.dart';
import 'package:yoga_app/services/rutina_service.dart';
import 'package:yoga_app/services/workout_service.dart';

Future<void> _pump(
  WidgetTester tester, {
  required List<Rutina> rutinas,
  List<Workout> workouts = const [],
}) async {
  await tester.binding.setSurfaceSize(const Size(1000, 4000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({});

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
        ChangeNotifierProvider.value(value: rutinaService),
        ChangeNotifierProvider.value(value: workoutService),
      ],
      child: const MaterialApp(home: WorkoutFormScreen()),
    ),
  );
  await tester.pump();
}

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

  testWidgets('el diálogo muestra por defecto solo rutinas sin asignar', (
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

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Rutina libre'), findsOneWidget);
    expect(find.text('Rutina ocupada'), findsNothing);
  });

  testWidgets('buscar, filtrar y seleccionar agrega la rutina al workout', (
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

    await tester.tap(find.text('En otros workouts'));
    await tester.pumpAndSettle();

    final campoBusqueda = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(campoBusqueda, 'ocupada');
    await tester.pumpAndSettle();
    expect(find.text('Rutina ocupada'), findsOneWidget);
    expect(find.text('Rutina libre'), findsNothing);

    await tester.enterText(campoBusqueda, '');
    await tester.pumpAndSettle();
    expect(find.text('Rutina ocupada'), findsOneWidget);
    expect(find.text('Rutina libre'), findsNothing);

    await tester.tap(find.widgetWithText(CheckboxListTile, 'Rutina ocupada'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agregar (1)'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Rutina ocupada'), findsOneWidget);
  });

  testWidgets('el diálogo pagina de a 10 rutinas', (tester) async {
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
    expect(find.text('Rutina 11'), findsOneWidget);
    expect(find.text('Rutina 01'), findsNothing);

    await tester.tap(find.text('Cargar más (2 restantes)'));
    await tester.pumpAndSettle();
    expect(find.text('Cargar más (2 restantes)'), findsNothing);
    final lista = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Rutina 01'),
      120,
      scrollable: lista,
    );
    expect(find.text('Rutina 01'), findsOneWidget);
  });
}
