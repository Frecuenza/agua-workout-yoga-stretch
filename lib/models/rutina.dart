// Modelo de rutina de ejercicio
class Rutina {
  final String id;
  final String nombre;
  final int duracion;
  final bool esSegundos;
  final int repeticiones;
  final String? fotoPath; // ruta local o URL
  final String? description;
  final DateTime fechaCreacion;

  Rutina({
    required this.id,
    required this.nombre,
    required this.duracion,
    this.esSegundos = false,
    this.repeticiones = 0,
    this.fotoPath,
    this.description,
    DateTime? fechaCreacion,
  }) : fechaCreacion = fechaCreacion ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'duracion': duracion,
        'esSegundos': esSegundos,
        'repeticiones': repeticiones,
        'fotoPath': fotoPath,
        'description': description,
        'fechaCreacion': fechaCreacion.toIso8601String(),
      };

  factory Rutina.fromJson(Map<String, dynamic> json) => Rutina(
        id: json['id'],
        nombre: json['nombre'],
        duracion: json['duracion'] ?? json['duracionMinutos'] ?? 0,
        esSegundos: json['esSegundos'] ?? false,
        repeticiones: json['repeticiones'] ?? 0,
        fotoPath: json['fotoPath'],
        description: json['description'],
        fechaCreacion: DateTime.parse(json['fechaCreacion']),
      );
}