import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/models/rutina.dart';
import 'package:yoga_app/screens/rutina_list_screen.dart';
import 'package:yoga_app/services/rutina_service.dart';
import 'package:yoga_app/services/workout_service.dart';

import 'test_locale.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('la selección múltiple solo ofrece eliminar rutinas', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'idioma_app': 'es'});
    final rutinaService = RutinaService();
    await rutinaService.ready;
    await rutinaService.addRutina(
      Rutina(id: 'r1', nombre: 'Rutina A', duracion: 10),
    );
    final workoutService = WorkoutService();
    await workoutService.ready;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => testLocaleService()),
          ChangeNotifierProvider.value(value: rutinaService),
          ChangeNotifierProvider.value(value: workoutService),
        ],
        child: const MaterialApp(home: RutinaListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Agregar a workouts'), findsNothing);

    await tester.tap(find.byTooltip('Seleccionar rutinas'));
    await tester.pumpAndSettle();

    expect(find.text('Eliminar rutinas'), findsOneWidget);
    expect(find.text('Agregar a workouts'), findsNothing);

    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar rutinas'));
    await tester.pumpAndSettle();

    expect(find.text('Eliminar 1 rutina'), findsOneWidget);
    await tester.tap(find.text('Eliminar').last);
    await tester.pumpAndSettle();

    expect(rutinaService.rutinas, isEmpty);
    expect(find.text('Eliminar rutinas'), findsNothing);
  });
}
