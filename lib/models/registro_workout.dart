/// Un workout completado, guardado para las estadísticas.
class RegistroWorkout {
  final String workoutId;
  final String nombre;
  final DateTime fecha;
  final int duracionSegundos;
  final int rutinas;

  const RegistroWorkout({
    required this.workoutId,
    required this.nombre,
    required this.fecha,
    required this.duracionSegundos,
    required this.rutinas,
  });

  Map<String, dynamic> toJson() => {
    'workoutId': workoutId,
    'nombre': nombre,
    'fecha': fecha.toIso8601String(),
    'duracionSegundos': duracionSegundos,
    'rutinas': rutinas,
  };

  factory RegistroWorkout.fromJson(
    Map<String, dynamic> json,
  ) => RegistroWorkout(
    workoutId: json['workoutId']?.toString() ?? '',
    nombre: json['nombre']?.toString() ?? 'Workout',
    fecha: DateTime.tryParse(json['fecha']?.toString() ?? '') ?? DateTime.now(),
    duracionSegundos: json['duracionSegundos'] ?? 0,
    rutinas: json['rutinas'] ?? 0,
  );
}
