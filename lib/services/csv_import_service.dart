import '../models/instruccion.dart';
import '../models/rutina.dart';
import '../utils/nombres.dart';
import 'rutina_service.dart';
import 'workout_service.dart';

class CsvImportResult {
  int creadas = 0;
  int actualizadas = 0;
  int omitidas = 0;
  int rutinasEliminadas = 0;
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
  final List<Instruccion> instrucciones;

  _Fila({
    required this.numero,
    required this.nombre,
    required this.duracion,
    required this.repeticiones,
    required this.fotoPath,
    required this.description,
    required this.workouts,
    required this.instrucciones,
  });
}

typedef CsvText = String Function(String key, {Map<String, String> params});

class CsvImportService {
  final RutinaService _rutinas;
  final WorkoutService _workouts;
  final CsvText _t;

  CsvImportService(this._rutinas, this._workouts, {CsvText? text})
    : _t = text ?? _defaultText;

  static String _defaultText(
    String key, {
    Map<String, String> params = const {},
  }) {
    var out = switch (key) {
      'csv_empty_file' => 'El archivo está vacío.',
      'csv_row_missing_name' => 'Fila {row}: falta el nombre.',
      'csv_step_empty' => 'Fila {row}, paso {step}: está vacío.',
      'csv_step_format' =>
        'Fila {row}, paso {step}: usar texto:tipo:cantidad (seg o rep).',
      'csv_step_missing_text' => 'Fila {row}, paso {step}: falta el texto.',
      'csv_step_invalid_amount' =>
        'Fila {row}, paso {step}: cantidad inválida.',
      'csv_step_type' => 'Fila {row}, paso {step}: el tipo debe ser seg o rep.',
      'csv_row_need_duration_or_reps' =>
        'Fila {row}: ingresá duración o repeticiones.',
      'csv_row_named_need_duration_or_reps' =>
        'Fila {row} ({name}): ingresá duración o repeticiones.',
      _ => key,
    };
    for (final e in params.entries) {
      out = out.replaceAll('{${e.key}}', e.value);
    }
    return out;
  }

  static const String formato =
      'nombre,duracion (seg),repeticiones,foto,descripcion,workout,instrucciones';

  static const Map<String, String> _alias = {
    'nombre': 'nombre',
    'rutina': 'nombre',
    'name': 'nombre',
    'duracion': 'duracion',
    'duracion(seg)': 'duracion',
    'duracionseg': 'duracion',
    'duration': 'duracion',
    'duration(seg)': 'duracion',
    'duration(sec)': 'duracion',
    'duration(seconds)': 'duracion',
    'seconds': 'duracion',
    'repeticiones': 'repeticiones',
    'reps': 'repeticiones',
    'foto': 'foto',
    'imagen': 'foto',
    'url': 'foto',
    'fotopath': 'foto',
    'photo': 'foto',
    'image': 'foto',
    'picture': 'foto',
    'descripcion': 'descripcion',
    'description': 'descripcion',
    'instrucciones': 'instrucciones',
    'instruccion': 'instrucciones',
    'instructions': 'instrucciones',
    'pasos': 'instrucciones',
    'steps': 'instrucciones',
    'workout': 'workout',
    'workouts': 'workout',
    'workoutnombre': 'workout',
  };

  static const Map<String, int> _posiciones = {
    'nombre': 0,
    'duracion': 1,
    'repeticiones': 2,
    'foto': 3,
    'descripcion': 4,
    'workout': 5,
    'instrucciones': 6,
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

  /// Parsea la celda `instrucciones`: `texto:seg:10|texto:rep:5`.
  /// También acepta `::` como separador por compatibilidad.
  /// Devuelve null si hay algún error.
  List<Instruccion>? _parsearInstrucciones(
    String texto,
    int numero,
    List<String> errores,
  ) {
    final resultado = <Instruccion>[];
    final pasos = texto.split('|');
    const segundos = {'seg', 's', 'segundo', 'segundos', 'second', 'seconds'};
    const repeticiones = {
      'rep',
      'r',
      'repeticion',
      'repeticiones',
      'reps',
      'repetition',
      'repetitions',
    };

    for (var i = 0; i < pasos.length; i++) {
      final paso = pasos[i].trim();
      if (paso.isEmpty) {
        errores.add(
          _t('csv_step_empty', params: {'row': '$numero', 'step': '${i + 1}'}),
        );
        return null;
      }
      // Se buscan los dos últimos separadores (':' o '::') para que el texto
      // pueda contener dos puntos sin ambigüedad.
      final separadores = <List<int>>[];
      for (var j = 0; j < paso.length; j++) {
        if (paso[j] != ':') continue;
        if (j + 1 < paso.length && paso[j + 1] == ':') {
          separadores.add([j, j + 2]);
          j++;
        } else {
          separadores.add([j, j + 1]);
        }
      }
      if (separadores.length < 2) {
        errores.add(
          _t('csv_step_format', params: {'row': '$numero', 'step': '${i + 1}'}),
        );
        return null;
      }
      final tipoSeparador = separadores[separadores.length - 2];
      final cantidadSeparador = separadores.last;
      final textoPaso = paso.substring(0, tipoSeparador[0]).trim();
      final tipo = normalizarClave(
        paso.substring(tipoSeparador[1], cantidadSeparador[0]),
      );
      final cantidadTexto = paso.substring(cantidadSeparador[1]).trim();
      if (textoPaso.isEmpty) {
        errores.add(
          _t(
            'csv_step_missing_text',
            params: {'row': '$numero', 'step': '${i + 1}'},
          ),
        );
        return null;
      }
      final cantidad = int.tryParse(cantidadTexto) ?? 0;
      if (cantidad <= 0) {
        errores.add(
          _t(
            'csv_step_invalid_amount',
            params: {'row': '$numero', 'step': '${i + 1}'},
          ),
        );
        return null;
      }
      final esSegundo = segundos.contains(tipo);
      final esRepeticion = repeticiones.contains(tipo);
      if (!esSegundo && !esRepeticion) {
        errores.add(
          _t('csv_step_type', params: {'row': '$numero', 'step': '${i + 1}'}),
        );
        return null;
      }
      resultado.add(
        Instruccion(
          texto: textoPaso,
          duracionSegundos: esSegundo ? cantidad : 0,
          repeticiones: esRepeticion ? cantidad : 0,
        ),
      );
    }
    return resultado.isEmpty ? null : resultado;
  }

  List<_Fila> _leerFilas(String contenido, List<String> errores) {
    final filas = parsearFilas(contenido);
    if (filas.isEmpty) {
      errores.add(_t('csv_empty_file'));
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
        errores.add(_t('csv_row_missing_name', params: {'row': '$numero'}));
        continue;
      }
      final textoInstrucciones = celda(fila, 'instrucciones');
      List<Instruccion>? instrucciones;
      if (textoInstrucciones.isNotEmpty) {
        instrucciones = _parsearInstrucciones(
          textoInstrucciones,
          numero,
          errores,
        );
        if (instrucciones == null) continue;
      }

      late final int duracionSegundos;
      late final int repeticiones;
      if (instrucciones != null && instrucciones.isNotEmpty) {
        // Con instrucciones se omiten duración/repeticiones de la rutina y
        // se guarda la suma de los pasos, igual que en el formulario.
        duracionSegundos = instrucciones.fold(
          0,
          (total, i) => total + i.duracionSegundos,
        );
        repeticiones = instrucciones.fold(
          0,
          (total, i) => total + i.repeticiones,
        );
      } else {
        final duracion = int.tryParse(celda(fila, 'duracion')) ?? 0;
        final reps = int.tryParse(celda(fila, 'repeticiones')) ?? 0;
        if (duracion <= 0 && reps <= 0) {
          errores.add(
            _t(
              'csv_row_named_need_duration_or_reps',
              params: {'row': '$numero', 'name': nombre},
            ),
          );
          continue;
        }
        // La duración siempre se expresa en segundos.
        duracionSegundos = duracion;
        // Una rutina usa duración O repeticiones, nunca ambas.
        repeticiones = duracionSegundos > 0 ? 0 : reps;
      }
      final foto = celda(fila, 'foto');
      final descripcion = celda(fila, 'descripcion');
      final nombresWorkout = celda(fila, 'workout')
          .split(RegExp(r'[|;]'))
          .map((w) => w.trim())
          .where((w) => w.isNotEmpty)
          .toList();

      resultado.add(
        _Fila(
          numero: numero,
          nombre: nombre,
          duracion: duracionSegundos,
          repeticiones: repeticiones,
          fotoPath: foto.isEmpty ? null : foto,
          description: descripcion.isEmpty ? null : descripcion,
          workouts: nombresWorkout,
          instrucciones: instrucciones ?? const <Instruccion>[],
        ),
      );
    }
    return resultado;
  }

  Future<CsvImportResult> importar(
    String contenido, {
    required bool actualizarExistentes,
    bool borrarExistentes = false,
  }) async {
    // En Android la carga inicial usa un canal nativo y puede terminar después
    // del export: esperarla evita que sobrescriba lo recién importado.
    await _rutinas.ready;
    await _workouts.ready;

    final resultado = CsvImportResult();
    final filas = _leerFilas(contenido, resultado.errores);
    if (filas.isEmpty) return resultado;

    if (borrarExistentes) {
      final ids = _rutinas.rutinas.map((r) => r.id).toList();
      await _workouts.removeRutinasEverywhere(ids);
      await _rutinas.deleteRutinas(ids);
      resultado.rutinasEliminadas = ids.length;
    }

    final porNombre = {
      for (final r in _rutinas.rutinas) normalizarNombre(r.nombre): r,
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
      instrucciones: f.instrucciones,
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
      (total, entry) =>
          total +
          entry.value
              .where(
                (id) =>
                    !(idsExistentes[normalizarNombre(entry.key)] ?? <String>{})
                        .contains(id),
              )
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
