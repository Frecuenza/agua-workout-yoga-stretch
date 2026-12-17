import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/models/instruccion.dart';
import 'package:yoga_app/models/rutina.dart';
import 'package:yoga_app/models/workout.dart';
import 'package:yoga_app/services/csv_export_service.dart';
import 'package:yoga_app/services/csv_import_service.dart';
import 'package:yoga_app/services/rutina_service.dart';
import 'package:yoga_app/services/workout_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final rutinas = <Rutina>[
    Rutina(
      id: 'r1',
      nombre: 'Postura del gato',
      duracion: 30,
      fotoPath: 'https://ejemplo.com/gato.png',
      description: 'Estira la columna, suave',
    ),
    Rutina(
      id: 'r2',
      nombre: 'Respiración',
      duracion: 30,
      repeticiones: 5,
      instrucciones: const [
        Instruccion(texto: 'Inhala', duracionSegundos: 10),
        Instruccion(texto: 'Exhala', duracionSegundos: 20),
        Instruccion(texto: 'Repite', repeticiones: 5),
      ],
    ),
  ];
  final workouts = <Workout>[
    Workout(id: 'w1', nombre: 'Yoga matutino', rutinaIds: const ['r1', 'r2']),
    Workout(id: 'w2', nombre: 'Descanso', rutinaIds: const ['r2']),
  ];

  test('usa el mismo encabezado que el importador', () {
    final csv = CsvExportService.exportar(rutinas: rutinas, workouts: workouts);

    expect(
      csv.split('\r\n').first,
      CsvImportService.formato,
    );
  });

  test('exporta workouts, instrucciones y celdas con comas entre comillas', () {
    final csv = CsvExportService.exportar(rutinas: rutinas, workouts: workouts);

    expect(csv, contains('"Estira la columna, suave"'));
    expect(csv, contains('Postura del gato,30,,https://ejemplo.com/gato.png'));
    expect(csv, contains('Yoga matutino,'));
    expect(csv, contains('Yoga matutino|Descanso'));
    expect(csv, contains('Inhala:seg:10|Exhala:seg:20|Repite:rep:5'));
    // Con instrucciones se dejan duración y repeticiones vacías.
    expect(csv, contains('Respiración,,,'));
  });

  test('una exportación se puede volver a importar sin pérdida', () async {
    SharedPreferences.setMockInitialValues({});
    final csv = CsvExportService.exportar(rutinas: rutinas, workouts: workouts);

    final rutinasDestino = RutinaService();
    final workoutsDestino = WorkoutService();
    final resultado = await CsvImportService(
      rutinasDestino,
      workoutsDestino,
    ).importar(csv, actualizarExistentes: false);

    expect(resultado.hayErrores, isFalse);
    expect(resultado.creadas, 2);
    expect(resultado.workoutsCreados, 2);
    expect(resultado.vinculaciones, 3);
    expect(
      rutinasDestino.rutinas.map((r) => r.nombre).toSet(),
      {'Postura del gato', 'Respiración'},
    );
    final respiracion = rutinasDestino.rutinas.firstWhere(
      (r) => r.nombre == 'Respiración',
    );
    expect(respiracion.duracion, 30);
    expect(respiracion.repeticiones, 5);
    expect(respiracion.instrucciones.length, 3);
    expect(respiracion.instrucciones.first.texto, 'Inhala');
    expect(
      workoutsDestino.workouts
          .firstWhere((w) => w.nombre == 'Yoga matutino')
          .rutinaIds
          .length,
      2,
    );
  });

  test('sin rutinas devuelve solo la cabecera', () {
    final csv = CsvExportService.exportar(rutinas: const [], workouts: const []);

    expect(csv, '${CsvImportService.formato}\r\n');
  });
}
