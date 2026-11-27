import '../models/rutina.dart';
import '../models/workout.dart';

/// Segundos que tarda un workout con el modo automático del reproductor.
///
/// Incluye la preparación inicial y los descansos entre rutinas (el reproductor
/// usa un descanso por rutina: antes de la primera y entre cada par). No incluye
/// pausas manuales ni el tiempo extra de esperar a que termine la voz.
int segundosTotalesWorkout(
  Workout workout, {
  required Iterable<Rutina> rutinas,
  required int descansoSegundos,
  required int intervaloRepeticiones,
}) {
  final porId = {for (final r in rutinas) r.id: r};
  final activas = workout.rutinaIds
      .map((id) => porId[id])
      .whereType<Rutina>()
      .toList();
  if (activas.isEmpty) return 0;

  final ejecucion = activas.fold<int>(
    0,
    (total, r) => total + _segundosRutina(r, intervaloRepeticiones),
  );
  final descansos =
      activas.length * (descansoSegundos < 0 ? 0 : descansoSegundos);
  return ejecucion + descansos;
}

int _segundosRutina(Rutina rutina, int intervaloRepeticiones) {
  final intervalo = intervaloRepeticiones < 1 ? 1 : intervaloRepeticiones;
  if (rutina.tieneInstrucciones) {
    return rutina.instrucciones.fold<int>(
      0,
      (total, i) => total + i.duracionSegundos + i.repeticiones * intervalo,
    );
  }
  // El reproductor prioriza la duración si una rutina heredada tiene ambos.
  if (rutina.duracion > 0) return rutina.duracion;
  return rutina.repeticiones * intervalo;
}

/// Formato compacto para el listado: `90` → `1 min 30 s`, `3600` → `1 h`.
String formatearDuracionTotal(int segundos) {
  if (segundos <= 0) return '0 s';
  final horas = segundos ~/ 3600;
  final minutos = (segundos % 3600) ~/ 60;
  final restantes = segundos % 60;
  if (horas > 0) {
    if (minutos == 0) return '$horas h';
    return '$horas h $minutos min';
  }
  if (minutos > 0) {
    if (restantes == 0) return '$minutos min';
    return '$minutos min $restantes s';
  }
  return '$restantes s';
}
