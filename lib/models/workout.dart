// Modelo de workout (agrupación de rutinas)
class Workout {
  final String id;
  final String nombre;
  final String? descripcion;
  final List<String> rutinaIds;
  final DateTime fechaCreacion;

  /// Descanso entre rutinas, en segundos. `null` = usar el global de la app.
  final int? descansoSegundos;

  static const Object _sinCambio = Object();

  Workout({
    required this.id,
    required this.nombre,
    this.descripcion,
    List<String>? rutinaIds,
    DateTime? fechaCreacion,
    this.descansoSegundos,
  })  : rutinaIds = rutinaIds ?? <String>[],
        fechaCreacion = fechaCreacion ?? DateTime.now();

  Workout copyWith({
    String? id,
    String? nombre,
    String? descripcion,
    List<String>? rutinaIds,
    DateTime? fechaCreacion,
    Object? descansoSegundos = _sinCambio,
  }) {
    return Workout(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      rutinaIds: rutinaIds ?? this.rutinaIds,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      descansoSegundos: identical(descansoSegundos, _sinCambio)
          ? this.descansoSegundos
          : descansoSegundos as int?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'descripcion': descripcion,
        'rutinaIds': rutinaIds,
        'fechaCreacion': fechaCreacion.toIso8601String(),
        'descansoSegundos': descansoSegundos,
      };

  factory Workout.fromJson(Map<String, dynamic> json) => Workout(
        id: json['id'],
        nombre: json['nombre'],
        descripcion: json['descripcion'],
        rutinaIds: (json['rutinaIds'] as List?)?.cast<String>().toList() ?? [],
        fechaCreacion: DateTime.parse(json['fechaCreacion']),
        descansoSegundos: json['descansoSegundos'] as int?,
      );
}
