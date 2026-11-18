import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/main.dart';
import 'package:yoga_app/services/config_service.dart';
import 'package:yoga_app/services/rutina_service.dart';
import 'package:yoga_app/services/theme_service.dart';
import 'package:yoga_app/services/workout_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('la app arranca en la pestaña Workouts', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => RutinaService()),
          ChangeNotifierProvider(create: (_) => WorkoutService()),
          ChangeNotifierProvider(create: (_) => ThemeService()),
          ChangeNotifierProvider(create: (_) => ConfigService()),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No hay workouts. ¡Crea uno!'), findsOneWidget);
    expect(find.text('Workouts'), findsNWidgets(2));
  });

  testWidgets('Config. muestra la velocidad de la voz', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => RutinaService()),
          ChangeNotifierProvider(create: (_) => WorkoutService()),
          ChangeNotifierProvider(create: (_) => ThemeService()),
          ChangeNotifierProvider(create: (_) => ConfigService()),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();

    expect(find.text('Modo noche'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Velocidad de la voz'), 100);
    expect(find.text('Velocidad de la voz'), findsOneWidget);
    expect(
      find.text('0.9× (preparación, descansos e instrucciones)'),
      findsOneWidget,
    );
  });

  testWidgets('el importador ofrece borrar las rutinas existentes', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => RutinaService()),
          ChangeNotifierProvider(create: (_) => WorkoutService()),
          ChangeNotifierProvider(create: (_) => ThemeService()),
          ChangeNotifierProvider(create: (_) => ConfigService()),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    for (var i = 0; i < 12; i++) {
      if (find.text('Importar rutinas (CSV)').evaluate().isNotEmpty) break;
      await tester.drag(find.byType(ListView).last, const Offset(0, -300));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Importar rutinas (CSV)'));
    await tester.pumpAndSettle();

    for (var i = 0; i < 12; i++) {
      if (find.text('Borrar rutinas existentes').evaluate().isNotEmpty) break;
      await tester.drag(find.byType(ListView).last, const Offset(0, -300));
      await tester.pumpAndSettle();
    }
    expect(find.text('Borrar rutinas existentes'), findsOneWidget);
  });
}
