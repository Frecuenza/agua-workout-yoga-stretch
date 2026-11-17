import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/services/csv_import_service.dart';
import 'package:yoga_app/services/rutina_service.dart';
import 'package:yoga_app/services/workout_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const csv =
      'nombre,duracion,unidad,repeticiones,foto,descripcion,workout\n'
      'Postura del gato,30,seg,0,https://ejemplo.com/gato.png,"Estira la columna, suave",Yoga matutino\n'
      'Sentadillas,0,,20,,3 series,Rutina de piernas|Yoga matutino\n';

  test('importa rutinas y crea/vincula workouts por nombre', () async {
    SharedPreferences.setMockInitialValues({});
    final rutinas = RutinaService();
    final workouts = WorkoutService();
    final service = CsvImportService(rutinas, workouts);

    final result = await service.importar(csv, actualizarExistentes: false);

    expect(result.creadas, 2);
    expect(result.omitidas, 0);
    expect(result.workoutsCreados, 2);
    expect(result.vinculaciones, 3);
    expect(result.hayErrores, isFalse);
    expect(rutinas.rutinas.length, 2);
    expect(workouts.workouts.length, 2);
    expect(rutinas.rutinas.first.description, contains('columna, suave'));
    expect(
      workouts.workouts
          .firstWhere((w) => w.nombre == 'Yoga matutino')
          .rutinaIds
          .length,
      2,
    );
  });

  test('omite o actualiza rutinas existentes por nombre', () async {
    SharedPreferences.setMockInitialValues({});
    final rutinas = RutinaService();
    final workouts = WorkoutService();
    final service = CsvImportService(rutinas, workouts);

    await service.importar(csv, actualizarExistentes: false);
    final omitido = await service.importar(csv, actualizarExistentes: false);
    expect(omitido.creadas, 0);
    expect(omitido.omitidas, 2);
    expect(omitido.vinculaciones, 0);
    expect(rutinas.rutinas.length, 2);

    final actualizado = await service.importar(csv, actualizarExistentes: true);
    expect(actualizado.creadas, 0);
    expect(actualizado.actualizadas, 2);
    expect(rutinas.rutinas.length, 2);
  });

  test('sin encabezado usa el orden por posicion', () async {
    SharedPreferences.setMockInitialValues({});
    final rutinas = RutinaService();
    final workouts = WorkoutService();
    final service = CsvImportService(rutinas, workouts);

    final result = await service.importar(
      'Saludo al sol,5,min,0,,,Rutina inicial\n',
      actualizarExistentes: false,
    );
    expect(result.creadas, 1);
    expect(rutinas.rutinas.single.duracion, 300);
    expect(workouts.workouts.single.nombre, 'Rutina inicial');
  });

  test('si hay duracion y repeticiones se conserva solo la duracion', () async {
    SharedPreferences.setMockInitialValues({});
    final rutinas = RutinaService();
    final service = CsvImportService(rutinas, WorkoutService());

    final result = await service.importar(
      'nombre,duracion,unidad,repeticiones,foto,descripcion,workout\n'
      'Mixta,30,seg,20,,,Test\n',
      actualizarExistentes: false,
    );

    expect(result.creadas, 1);
    expect(rutinas.rutinas.single.duracion, 30);
    expect(rutinas.rutinas.single.repeticiones, 0);
  });

  test('filas sin duracion ni repeticiones se reportan como error', () async {
    SharedPreferences.setMockInitialValues({});
    final service = CsvImportService(RutinaService(), WorkoutService());

    final result = await service.importar(
      'nombre,duracion,unidad,repeticiones,foto,descripcion,workout\n'
      'Inválida,0,,0,,,Test\n',
      actualizarExistentes: false,
    );
    expect(result.creadas, 0);
    expect(result.errores, hasLength(1));
    expect(result.errores.first, contains('duración o repeticiones'));
  });
}
