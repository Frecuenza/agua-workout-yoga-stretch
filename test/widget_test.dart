import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/main.dart';
import 'package:yoga_app/services/config_service.dart';
import 'package:yoga_app/services/rutina_service.dart';
import 'package:yoga_app/services/theme_service.dart';
import 'package:yoga_app/services/todo_service.dart';
import 'package:yoga_app/services/workout_service.dart';

import 'test_locale.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('la app arranca en la pestaña Plan', (tester) async {
    SharedPreferences.setMockInitialValues({'idioma_app': 'es'});
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => RutinaService()),
          ChangeNotifierProvider(create: (_) => WorkoutService()),
          ChangeNotifierProvider(create: (_) => ThemeService()),
          ChangeNotifierProvider(create: (_) => ConfigService()),
          ChangeNotifierProvider(create: (_) => TodoService()),
          ChangeNotifierProvider(create: (_) => testLocaleService()),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sin planes'), findsOneWidget);
    expect(find.text('Plan'), findsNWidgets(2));
  });

  testWidgets('Config. muestra la velocidad de la voz', (tester) async {
    SharedPreferences.setMockInitialValues({'idioma_app': 'es'});
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => RutinaService()),
          ChangeNotifierProvider(create: (_) => WorkoutService()),
          ChangeNotifierProvider(create: (_) => ThemeService()),
          ChangeNotifierProvider(create: (_) => ConfigService()),
          ChangeNotifierProvider(create: (_) => TodoService()),
          ChangeNotifierProvider(create: (_) => testLocaleService()),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();

    expect(find.text('Modo noche'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Velocidad de la voz'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Velocidad de la voz'), findsOneWidget);
    expect(find.text('0.7× (1.0 es normal)'), findsOneWidget);
  });

  testWidgets('Config. permite elegir qué se dice en las instrucciones', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 2000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({'idioma_app': 'es'});
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => RutinaService()),
          ChangeNotifierProvider(create: (_) => WorkoutService()),
          ChangeNotifierProvider(create: (_) => ThemeService()),
          ChangeNotifierProvider(create: (_) => ConfigService()),
          ChangeNotifierProvider(create: (_) => TodoService()),
          ChangeNotifierProvider(create: (_) => testLocaleService()),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Detalle de las instrucciones'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Decir segundos'), findsOneWidget);
    await tester.tap(find.text('Listo'));
    await tester.pumpAndSettle();
  });

  testWidgets('el importador ofrece borrar las rutinas existentes', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 2000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({'idioma_app': 'es'});
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => RutinaService()),
          ChangeNotifierProvider(create: (_) => WorkoutService()),
          ChangeNotifierProvider(create: (_) => ThemeService()),
          ChangeNotifierProvider(create: (_) => ConfigService()),
          ChangeNotifierProvider(create: (_) => TodoService()),
          ChangeNotifierProvider(create: (_) => testLocaleService()),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Importar rutinas (CSV)'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Importar rutinas (CSV)'), warnIfMissed: false);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Borrar rutinas existentes'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Borrar rutinas existentes'), findsOneWidget);
  });

  testWidgets('el importador ofrece exportar las rutinas a CSV', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 2000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({'idioma_app': 'es'});
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => RutinaService()),
          ChangeNotifierProvider(create: (_) => WorkoutService()),
          ChangeNotifierProvider(create: (_) => ThemeService()),
          ChangeNotifierProvider(create: (_) => ConfigService()),
          ChangeNotifierProvider(create: (_) => TodoService()),
          ChangeNotifierProvider(create: (_) => testLocaleService()),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Importar rutinas (CSV)'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Importar rutinas (CSV)'), warnIfMissed: false);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Exportar CSV'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Exportar rutinas (CSV)'), findsOneWidget);
    expect(find.text('Exportar CSV'), findsOneWidget);
  });
}
