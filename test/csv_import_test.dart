import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/models/rutina.dart';
import 'package:yoga_app/models/workout.dart';
import 'package:yoga_app/services/csv_import_service.dart';
import 'package:yoga_app/services/rutina_service.dart';
import 'package:yoga_app/services/workout_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const csv =
      'nombre,duracion (seg),repeticiones,foto,descripcion,workout\n'
      'Postura del gato,30,0,https://ejemplo.com/gato.png,"Estira la columna, suave",Yoga matutino\n'
      'Sentadillas,0,20,,3 series,Rutina de piernas|Yoga matutino\n';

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

  test('acepta encabezados en inglés', () async {
    SharedPreferences.setMockInitialValues({});
    final rutinas = RutinaService();
    final workouts = WorkoutService();
    final service = CsvImportService(rutinas, workouts);

    const csvEn =
        'name,duration (sec),reps,photo,description,workout,instructions\n'
        'Cat-Cow,30,0,https://ejemplo.com/gato.png,"Gentle flow",Morning Yoga,"Arch:seconds:10|Round:reps:5"\n';

    final result = await service.importar(csvEn, actualizarExistentes: false);

    expect(result.creadas, 1);
    expect(result.hayErrores, isFalse);
    final rutina = rutinas.rutinas.single;
    expect(rutina.nombre, 'Cat-Cow');
    expect(rutina.fotoPath, 'https://ejemplo.com/gato.png');
    expect(rutina.description, 'Gentle flow');
    expect(rutina.duracion, 10);
    expect(rutina.repeticiones, 5);
    expect(rutina.instrucciones, hasLength(2));
    expect(workouts.workouts.single.nombre, 'Morning Yoga');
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
      'Saludo al sol,5,0,,,Rutina inicial\n',
      actualizarExistentes: false,
    );
    expect(result.creadas, 1);
    expect(rutinas.rutinas.single.duracion, 5);
    expect(workouts.workouts.single.nombre, 'Rutina inicial');
  });

  test('si hay duracion y repeticiones se conserva solo la duracion', () async {
    SharedPreferences.setMockInitialValues({});
    final rutinas = RutinaService();
    final service = CsvImportService(rutinas, WorkoutService());

    final result = await service.importar(
      'nombre,duracion (seg),repeticiones,foto,descripcion,workout\n'
      'Mixta,30,20,,,Test\n',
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
      'nombre,duracion (seg),repeticiones,foto,descripcion,workout\n'
      'Inválida,0,0,,,Test\n',
      actualizarExistentes: false,
    );
    expect(result.creadas, 0);
    expect(result.errores, hasLength(1));
    expect(result.errores.first, contains('duración o repeticiones'));
  });

  test(
    'importa instrucciones segundas y repeticiones desde una sola celda',
    () async {
      SharedPreferences.setMockInitialValues({});
      final rutinas = RutinaService();
      final service = CsvImportService(rutinas, WorkoutService());

      final result = await service.importar(
        'nombre,duracion (seg),repeticiones,foto,descripcion,workout,instrucciones\n'
        'Respiración,999,999,,"Inhala y exhala",Yoga matutino,'
        '"Inhala:seg:10|Exhala:seg:20|Repite:rep:5"\n',
        actualizarExistentes: false,
      );

      expect(result.hayErrores, isFalse);
      expect(result.creadas, 1);
      final r = rutinas.rutinas.single;
      // Con instrucciones se ignoran duración/repeticiones de la fila.
      expect(r.duracion, 30);
      expect(r.repeticiones, 5);
      expect(r.instrucciones, hasLength(3));
      expect(r.instrucciones[0].texto, 'Inhala');
      expect(r.instrucciones[0].duracionSegundos, 10);
      expect(r.instrucciones[0].repeticiones, 0);
      expect(r.instrucciones[1].texto, 'Exhala');
      expect(r.instrucciones[1].duracionSegundos, 20);
      expect(r.instrucciones[2].texto, 'Repite');
      expect(r.instrucciones[2].duracionSegundos, 0);
      expect(r.instrucciones[2].repeticiones, 5);
    },
  );

  test('acepta alias de tipo y texto con : en las instrucciones', () async {
    SharedPreferences.setMockInitialValues({});
    final rutinas = RutinaService();
    final service = CsvImportService(rutinas, WorkoutService());

    final result = await service.importar(
      'nombre,pasos\n'
      '"Respiración","Nota: importante:segundos:2|Vuelta:reps:3"\n',
      actualizarExistentes: false,
    );

    expect(result.hayErrores, isFalse);
    expect(result.creadas, 1);
    final pasos = rutinas.rutinas.single.instrucciones;
    expect(pasos[0].texto, 'Nota: importante');
    expect(pasos[0].duracionSegundos, 2);
    expect(pasos[1].repeticiones, 3);
  });

  test(
    'pasos inválidos se reportan con fila y paso y se ignora la fila',
    () async {
      SharedPreferences.setMockInitialValues({});
      final service = CsvImportService(RutinaService(), WorkoutService());

      final result = await service.importar(
        'nombre,duracion (seg),repeticiones,foto,descripcion,workout,instrucciones\n'
        'Mala,0,0,,,,Inhala:min:10\n'
        'Mala 2,0,0,,,,Inhala:seg:0\n'
        'Mala 3,0,0,,,,"Inhala:seg:10||Exhala:seg:10"\n',
        actualizarExistentes: false,
      );

      expect(result.creadas, 0);
      expect(result.errores, hasLength(3));
      expect(result.errores[0], contains('Fila 2, paso 1'));
      expect(result.errores[0], contains('seg o rep'));
      expect(result.errores[1], contains('Fila 3, paso 1'));
      expect(result.errores[1], contains('cantidad inválida'));
      expect(result.errores[2], contains('Fila 4, paso 2'));
    },
  );

  test('sin encabezado lee instrucciones en la séptima columna', () async {
    SharedPreferences.setMockInitialValues({});
    final rutinas = RutinaService();
    final service = CsvImportService(rutinas, WorkoutService());

    final result = await service.importar(
      'Saludo,0,0,,,,"Inhala:s:3|Exhala:r:2"\n',
      actualizarExistentes: false,
    );

    expect(result.hayErrores, isFalse);
    expect(rutinas.rutinas.single.instrucciones, hasLength(2));
    expect(rutinas.rutinas.single.instrucciones.first.duracionSegundos, 3);
    expect(rutinas.rutinas.single.instrucciones.last.repeticiones, 2);
  });

  test('acepta :: como separador legacy', () async {
    SharedPreferences.setMockInitialValues({});
    final rutinas = RutinaService();
    final service = CsvImportService(rutinas, WorkoutService());

    final result = await service.importar(
      'nombre,instrucciones\n'
      'Legacy,"Inhala::seg::4|Repite::rep::2"\n',
      actualizarExistentes: false,
    );

    expect(result.hayErrores, isFalse);
    final pasos = rutinas.rutinas.single.instrucciones;
    expect(pasos[0].texto, 'Inhala');
    expect(pasos[0].duracionSegundos, 4);
    expect(pasos[1].repeticiones, 2);
  });

  test(
    'columna unidad de CSVs antiguos se ignora (siempre segundos)',
    () async {
      SharedPreferences.setMockInitialValues({});
      final rutinas = RutinaService();
      final service = CsvImportService(rutinas, WorkoutService());

      final result = await service.importar(
        'nombre,duracion,unidad,repeticiones,foto,descripcion,workout\n'
        'Postura,5,min,0,,,Test\n',
        actualizarExistentes: false,
      );

      expect(result.hayErrores, isFalse);
      expect(rutinas.rutinas.single.duracion, 5);
    },
  );

  test('el CSV de ejemplo importa 5 rutinas con instrucciones', () async {
    SharedPreferences.setMockInitialValues({});
    final rutinas = RutinaService();
    final workouts = WorkoutService();
    final service = CsvImportService(rutinas, workouts);
    final contenido = File('examples/rutinas_yoga_basicas.csv')
        .readAsStringSync();

    final result = await service.importar(
      contenido,
      actualizarExistentes: false,
    );

    expect(result.hayErrores, isFalse);
    expect(result.creadas, 5);
    expect(rutinas.rutinas.every((r) => r.tieneInstrucciones), isTrue);
    expect(
      rutinas.rutinas.every((r) => r.fotoPath?.startsWith('https://') ?? false),
      isTrue,
    );
    expect(
      workouts.workouts.map((w) => w.nombre),
      containsAll(['Yoga básico', 'Rutina matutina']),
    );
  });

  test(
    'borrarExistentes limpia rutinas y vinculos antes de importar',
    () async {
      SharedPreferences.setMockInitialValues({});
      final rutinas = RutinaService();
      await rutinas.ready;
      final workouts = WorkoutService();
      await workouts.ready;
      await rutinas.addRutina(Rutina(id: 'old', nombre: 'Vieja', duracion: 10));
      await workouts.addWorkout(
        Workout(id: 'w', nombre: 'Yoga matutino', rutinaIds: ['old']),
      );

      final service = CsvImportService(rutinas, workouts);
      final result = await service.importar(
        'nombre,duracion (seg),repeticiones,foto,descripcion,workout\n'
        'Nueva,20,0,,,Yoga matutino\n',
        actualizarExistentes: false,
        borrarExistentes: true,
      );

      expect(result.hayErrores, isFalse);
      expect(result.rutinasEliminadas, 1);
      expect(rutinas.rutinas.map((r) => r.nombre), ['Nueva']);
      final workout = workouts.workouts.single;
      expect(workout.nombre, 'Yoga matutino');
      expect(workout.rutinaIds, [rutinas.rutinas.single.id]);
    },
  );

  test('borrarExistentes no borra nada si el CSV no es valido', () async {
    SharedPreferences.setMockInitialValues({});
    final rutinas = RutinaService();
    await rutinas.ready;
    await rutinas.addRutina(Rutina(id: 'old', nombre: 'Vieja', duracion: 10));
    final service = CsvImportService(rutinas, WorkoutService());

    final result = await service.importar(
      'nombre,sin_duracion\nVieja,0\n',
      actualizarExistentes: false,
      borrarExistentes: true,
    );

    expect(result.rutinasEliminadas, 0);
    expect(rutinas.rutinas.map((r) => r.nombre), ['Vieja']);
  });

  test('importar espera la carga inicial pendiente (caso Android)', () async {
    SharedPreferences.setMockInitialValues({});
    final precargadas = RutinaService();
    await precargadas.ready;
    await precargadas.addRutina(
      Rutina(id: 'old', nombre: 'Vieja', duracion: 10),
    );

    // Servicios nuevos con la carga todavía en curso: así se importa apenas
    // se abre la app en Android, donde shared_preferences es más lento.
    final rutinas = RutinaService();
    final workouts = WorkoutService();
    final service = CsvImportService(rutinas, workouts);

    final result = await service.importar(csv, actualizarExistentes: false);

    expect(result.hayErrores, isFalse);
    expect(
      rutinas.rutinas.map((r) => r.nombre),
      containsAll(['Vieja', 'Postura del gato', 'Sentadillas']),
    );
    for (final w in workouts.workouts) {
      for (final id in w.rutinaIds) {
        expect(
          rutinas.getRutina(id),
          isNotNull,
          reason: '${w.nombre} apunta a una rutina inexistente',
        );
      }
    }
  });
}
