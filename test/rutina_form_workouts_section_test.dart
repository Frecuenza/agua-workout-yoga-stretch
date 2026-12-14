import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/models/rutina.dart';
import 'package:yoga_app/screens/rutina_form_screen.dart';
import 'package:yoga_app/services/rutina_service.dart';
import 'package:yoga_app/services/workout_service.dart';

import 'test_locale.dart';

Future<void> _pumpForm(WidgetTester tester, {Rutina? rutina}) async {
  // El formulario usa ListView (children perezosos): agrandar el viewport
  // permite verificar también los widgets que quedan por debajo del pliegue.
  await tester.binding.setSurfaceSize(const Size(1000, 4000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({'idioma_app': 'es'});
  final workouts = WorkoutService();
  await workouts.ready;
  final rutinas = RutinaService();
  await rutinas.ready;

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => testLocaleService()),
        ChangeNotifierProvider.value(value: workouts),
        ChangeNotifierProvider.value(value: rutinas),
      ],
      child: MaterialApp(home: RutinaFormScreen(rutina: rutina)),
    ),
  );
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('al crear una rutina se muestra la sección Workouts', (
    tester,
  ) async {
    await _pumpForm(tester);
    expect(find.text('Nueva Rutina'), findsOneWidget);
    expect(find.textContaining('Workouts ('), findsOneWidget);
  });

  testWidgets('al editar una rutina se oculta la sección Workouts', (
    tester,
  ) async {
    await _pumpForm(
      tester,
      rutina: Rutina(
        id: 'r',
        nombre: 'Sentadillas',
        duracion: 30,
        repeticiones: 0,
      ),
    );
    expect(find.text('Editar Rutina'), findsOneWidget);
    expect(find.textContaining('Workouts ('), findsNothing);
    expect(find.text('Guardar Rutina'), findsOneWidget);
  });
}
