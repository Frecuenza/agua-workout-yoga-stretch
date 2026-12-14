import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/models/registro_workout.dart';
import 'package:yoga_app/screens/stats_screen.dart';
import 'package:yoga_app/services/estadisticas_service.dart';

import 'test_locale.dart';

RegistroWorkout _registro({
  required String nombre,
  required DateTime fecha,
  int segundos = 1200,
  int rutinas = 3,
}) => RegistroWorkout(
  workoutId: nombre,
  nombre: nombre,
  fecha: fecha,
  duracionSegundos: segundos,
  rutinas: rutinas,
);

void main() {
  test('calcula totales, racha y constancia semanal', () async {
    SharedPreferences.setMockInitialValues({'idioma_app': 'es'});
    final stats = EstadisticasService();
    await stats.ready;
    final hoy = DateTime.now();
    final dia = (int dias) => DateTime(hoy.year, hoy.month, hoy.day - dias, 10);

    await stats.registrar(_registro(nombre: 'Hoy', fecha: dia(0)));
    await stats.registrar(
      _registro(nombre: 'Ayer', fecha: dia(1), segundos: 600, rutinas: 2),
    );
    await stats.registrar(_registro(nombre: 'Anteayer', fecha: dia(2)));

    expect(stats.totalWorkouts, 3);
    expect(stats.totalMinutos, 50);
    expect(stats.totalRutinas, 8);
    expect(stats.rachaActual, 3);
    expect(stats.mejorRacha, 3);
    expect(stats.estaSemana, 3);
    expect(stats.conteoUltimos7Dias().fold<int>(0, (a, b) => a + b), 3);
  });

  test('sin registros la racha es cero', () async {
    SharedPreferences.setMockInitialValues({});
    final stats = EstadisticasService();
    await stats.ready;

    expect(stats.totalWorkouts, 0);
    expect(stats.rachaActual, 0);
    expect(stats.conteoUltimos7Dias(), hasLength(7));
  });

  testWidgets('muestra las métricas y los workouts realizados', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final stats = EstadisticasService();
    await stats.ready;
    await stats.registrar(_registro(nombre: 'Piernas', fecha: DateTime.now()));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => testLocaleService()),
          ChangeNotifierProvider.value(value: stats),
        ],
        child: const MaterialApp(home: StatsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Stats'), findsOneWidget);
    expect(find.text('Workouts'), findsOneWidget);
    expect(find.text('Minutos'), findsOneWidget);
    expect(find.text('Racha (días)'), findsOneWidget);
    expect(find.text('Piernas'), findsOneWidget);
    expect(find.text('Constancia'), findsOneWidget);
  });

  testWidgets('muestra estado vacío', (tester) async {
    SharedPreferences.setMockInitialValues({'idioma_app': 'es'});
    final stats = EstadisticasService();
    await stats.ready;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => testLocaleService()),
          ChangeNotifierProvider.value(value: stats),
        ],
        child: const MaterialApp(home: StatsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Todavía no hay estadísticas'), findsOneWidget);
    expect(find.text('Constancia'), findsNothing);
  });
}
