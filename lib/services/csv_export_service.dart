import '../models/instruccion.dart';
import '../models/rutina.dart';
import '../models/workout.dart';
import 'csv_import_service.dart';

/// Genera un CSV usando exactamente el formato que entiende [CsvImportService],
/// de modo que lo exportado pueda volver a importarse sin cambios.
class CsvExportService {
  const CsvExportService._();

  /// Devuelve el CSV completo (cabecera + una fila por rutina).
  static String exportar({
    required List<Rutina> rutinas,
    required List<Workout> workouts,
  }) {
    final workoutsPorRutina = <String, List<String>>{};
    for (final workout in workouts) {
      for (final id in workout.rutinaIds) {
        workoutsPorRutina.putIfAbsent(id, () => <String>[]).add(workout.nombre);
      }
    }

    final lineas = <String>[CsvImportService.formato];
    for (final rutina in rutinas) {
      // Con instrucciones el importador recalcula duración y repeticiones,
      // igual que en los CSV de ejemplo: se dejan esas celdas vacías.
      final tieneInstrucciones = rutina.instrucciones.isNotEmpty;
      final fila = <String>[
        rutina.nombre,
        tieneInstrucciones ? '' : '${rutina.duracion}',
        !tieneInstrucciones && rutina.repeticiones > 0
            ? '${rutina.repeticiones}'
            : '',
        rutina.fotoPath ?? '',
        rutina.description ?? '',
        (workoutsPorRutina[rutina.id] ?? const <String>[]).join('|'),
        _serializarInstrucciones(rutina.instrucciones),
      ];
      lineas.add(fila.map(_celda).join(','));
    }
    return '${lineas.join('\r\n')}\r\n';
  }

  /// `texto:seg:10|texto:rep:5`, tal como lo interpreta el importador.
  static String _serializarInstrucciones(List<Instruccion> instrucciones) {
    return instrucciones
        .map((i) {
          final porTiempo = i.duracionSegundos > 0;
          final tipo = porTiempo ? 'seg' : 'rep';
          final cantidad = porTiempo ? i.duracionSegundos : i.repeticiones;
          return '${i.texto}:$tipo:$cantidad';
        })
        .join('|');
  }

  /// Escapa una celda según CSV: comillas dobles y comillas cuando hace falta.
  static String _celda(String valor) {
    final necesitaComillas = valor.contains(RegExp(r'[,"\r\n]'));
    final escapado = valor.replaceAll('"', '""');
    return necesitaComillas ? '"$escapado"' : escapado;
  }
}
