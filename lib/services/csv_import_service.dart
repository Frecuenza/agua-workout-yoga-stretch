import '../models/rutina.dart';
import '../utils/nombres.dart';
import 'rutina_service.dart';
import 'workout_service.dart';

class CsvImportResult {
  int creadas = 0;
  int actualizadas = 0;
  int omitidas = 0;
  int vinculaciones = 0;
  int workoutsCreados = 0;
  final List<String> errores = [];

  bool get hayErrores => errores.isNotEmpty;
}

class _Fila {
  final int numero;
  final String nombre;
  final int duracion;
  final int repeticiones;
  final String? fotoPath;
  final String? description;
  final List<String> workouts;

  _Fila({
    required this.numero,
    required this.nombre,
    required this.duracion,
    required this.repeticiones,
    required this.fotoPath,
    required this.description,
    required this.workouts,
  });
}

class CsvImportService {
  final RutinaService _rutinas;
  final WorkoutService _workouts;

  CsvImportService(this._rutinas, this._workouts);

  static const String formato =
      'nombre,duracion,unidad,repeticiones,foto,descripcion,workout';

  static const Map<String, String> _alias = {
    'nombre': 'nombre',
    'rutina': 'nombre',
    'name': 'nombre',
    'duracion': 'duracion',
    'duration': 'duracion',
    'unidad': 'unidad',
    'unit': 'unidad',
    'repeticiones': 'repeticiones',
    'reps': 'repeticiones',
    'foto': 'foto',
    'imagen': 'foto',
    'url': 'foto',
    'fotopath': 'foto',
    'descripcion': 'descripcion',
    'description': 'descripcion',
    'workout': 'workout',
    'workouts': 'workout',
    'workoutnombre': 'workout',
  };

  static const Map<String, int> _posiciones = {
    'nombre': 0,
    'duracion': 1,
    'unidad': 2,
    'repeticiones': 3,
    'foto': 4,
    'descripcion': 5,
    'workout': 6,
  };

  /// Parser CSV simple con soporte de comillas dobles y saltos de línea dentro
  /// de un campo (útil para descripciones Markdown).
  List<List<String>> parsearFilas(String contenido) {
    final filas = <List<String>>[];
    final fila = <String>[];
    final campo = StringBuffer();
    var enComillas = false;
    var i = 0;
    final texto = contenido.startsWith('\uFEFF')
        ? contenido.substring(1)
        : contenido;

    while (i < texto.length) {
      final c = texto[i];
      if (enComillas) {
        if (c == '"') {
          if (i + 1 < texto.length && texto[i + 1] == '"') {
            campo.write('"');
            i += 2;
            continue;
          }
          enComillas = false;
          i++;
          continue;
        }
        campo.write(c);
        i++;
        continue;
      }
      if (c == '"' && campo.isEmpty) {
        enComillas = true;
        i++;
        continue;
      }
      if (c == ',') {
        fila.add(campo.toString());
        campo.clear();
        i++;
        continue;
      }
      if (c == '\n' || c == '\r') {
        if (c == '\r' && i + 1 < texto.length && texto[i + 1] == '\n') i++;
        fila.add(campo.toString());
        campo.clear();
        filas.add(List<String>.from(fila));
        fila.clear();
        i++;
        continue;
      }
      campo.write(c);
      i++;
    }
    if (campo.isNotEmpty || fila.isNotEmpty) {
      fila.add(campo.toString());
      filas.add(fila);
    }
    return filas;
  }

  List<_Fila> _leerFilas(String contenido, List<String> errores) {
    final filas = parsearFilas(contenido);
    if (filas.isEmpty) {
      errores.add('El archivo está vacío.');
      return <_Fila>[];
    }

    final columnas = <String, int>{};
    for (var i = 0; i < filas.first.length; i++) {
      final campo = _alias[normalizarClave(filas.first[i])];
      if (campo != null) columnas[campo] = i;
    }
    final tieneEncabezado = columnas.containsKey('nombre');
    final mapa = tieneEncabezado ? columnas : _posiciones;
    final datos = tieneEncabezado ? filas.skip(1) : filas;

    String celda(List<String> fila, String campo) {
      final idx = mapa[campo];
      if (idx == null || idx >= fila.length) return '';
      return fila[idx].trim();
    }

    final resultado = <_Fila>[];
    for (var i = 0; i < datos.length; i++) {
      final fila = datos.elementAt(i);
      if (fila.every((c) => c.trim().isEmpty)) continue;
      final numero = i + (tieneEncabezado ? 2 : 1);
      final nombre = celda(fila, 'nombre');
      if (nombre.isEmpty) {
        errores.add('Fila $numero: falta el nombre.');
        continue;
      }
      final duracion = int.tryParse(celda(fila, 'duracion')) ?? 0;
      final repeticiones = int.tryParse(celda(fila, 'repeticiones')) ?? 0;
      if (duracion <= 0 && repeticiones <= 0) {
        errores.add(
          'Fila $numero ($nombre): ingresá duración o repeticiones.',
        );
        continue;
      }
      final unidad = normalizarClave(celda(fila, 'unidad'));
      // Por compatibilidad se acepta la columna "unidad": si dice min,
      // se convierte a segundos porque la app solo trabaja con segundos.
      final enMinutos = unidad == 'min' ||
          unidad == 'minutos' ||
          unidad == 'm' ||
          unidad == 'mins' ||
          unidad == 'minute' ||
          unidad == 'minutes';
      final duracionSegundos = enMinutos ? duracion * 60 : duracion;
      final foto = celda(fila, 'foto');
      final descripcion = celda(fila, 'descripcion');
      final nombresWorkout = celda(fila, 'workout')
          .split(RegExp(r'[|;]'))
          .map((w) => w.trim())
          .where((w) => w.isNotEmpty)
          .toList();

      resultado.add(_Fila(
        numero: numero,
        nombre: nombre,
        duracion: duracionSegundos,
        // Una rutina usa duración O repeticiones, nunca ambas.
        repeticiones: duracionSegundos > 0 ? 0 : repeticiones,
        fotoPath: foto.isEmpty ? null : foto,
        description: descripcion.isEmpty ? null : descripcion,
        workouts: nombresWorkout,
      ));
    }
    return resultado;
  }

  Future<CsvImportResult> importar(
    String contenido, {
    required bool actualizarExistentes,
  }) async {
    final resultado = CsvImportResult();
    final filas = _leerFilas(contenido, resultado.errores);
    if (filas.isEmpty) return resultado;

    final porNombre = {
      for (final r in _rutinas.rutinas) normalizarNombre(r.nombre): r
    };
    final nuevas = <Rutina>[];
    final actualizadas = <Rutina>[];
    final vinculaciones = <String, Set<String>>{};
    final nombresWorkout = <String, String>{};
    final stamp = DateTime.now().microsecondsSinceEpoch;
    var contador = 0;

    Rutina construir(String id, _Fila f, Rutina? existente) => Rutina(
          id: id,
          nombre: f.nombre,
          duracion: f.duracion,
          repeticiones: f.repeticiones,
          fotoPath: f.fotoPath,
          description: f.description,
          fechaCreacion: existente?.fechaCreacion,
        );

    for (final fila in filas) {
      final clave = normalizarNombre(fila.nombre);
      final existente = porNombre[clave];
      late final String rutinaId;

      if (existente == null) {
        final r = construir('i${stamp + contador++}', fila, null);
        nuevas.add(r);
        porNombre[clave] = r;
        rutinaId = r.id;
        resultado.creadas++;
      } else {
        rutinaId = existente.id;
        if (actualizarExistentes) {
          actualizadas.add(construir(existente.id, fila, existente));
          resultado.actualizadas++;
        } else {
          resultado.omitidas++;
        }
      }

      for (final nombreWorkout in fila.workouts) {
        final claveW = normalizarNombre(nombreWorkout);
        final display = nombresWorkout.putIfAbsent(claveW, () => nombreWorkout);
        vinculaciones.putIfAbsent(display, () => <String>{}).add(rutinaId);
      }
    }

    final idsExistentes = {
      for (final w in _workouts.workouts)
        normalizarNombre(w.nombre): w.rutinaIds.toSet(),
    };
    resultado.vinculaciones = vinculaciones.entries.fold<int>(
      0,
      (total, entry) => total +
          entry.value
              .where((id) => !(idsExistentes[normalizarNombre(entry.key)] ??
                      <String>{})
                  .contains(id))
              .length,
    );

    await _rutinas.addRutinas(nuevas);
    await _rutinas.updateRutinas(actualizadas);
    resultado.workoutsCreados = await _workouts.vincularDesdeImportacion(
      vinculaciones.map((k, v) => MapEntry(k, v.toList())),
    );
    return resultado;
  }
}
