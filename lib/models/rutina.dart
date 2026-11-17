import 'instruccion.dart';

// Modelo de rutina de ejercicio
class Rutina {
  final String id;
  final String nombre;

  /// Duración total en segundos (suma de las instrucciones, cuando las hay).
  final int duracion;
  final int repeticiones;
  final String? fotoPath; // ruta local o URL
  final String? description;
  final DateTime fechaCreacion;
  final List<Instruccion> instrucciones;

  Rutina({
    required this.id,
    required this.nombre,
    required this.duracion,
    this.repeticiones = 0,
    this.fotoPath,
    this.description,
    DateTime? fechaCreacion,
    this.instrucciones = const [],
  }) : fechaCreacion = fechaCreacion ?? DateTime.now();

  bool get tieneInstrucciones => instrucciones.isNotEmpty;

  Map<String, dynamic> toJson() => {
    'id': id,
    'nombre': nombre,
    'duracion': duracion,
    'repeticiones': repeticiones,
    'fotoPath': fotoPath,
    'description': description,
    'fechaCreacion': fechaCreacion.toIso8601String(),
    'instrucciones': instrucciones.map((i) => i.toJson()).toList(),
  };

  factory Rutina.fromJson(Map<String, dynamic> json) {
    final tieneCampoMinutos = json['duracionMinutos'] != null;
    final guardada = json['duracion'] ?? json['duracionMinutos'] ?? 0;
    // Migración: antes se podía guardar en minutos; ahora todo es segundos.
    final enMinutos = json['esSegundos'] == false || tieneCampoMinutos;
    final instrucciones =
        (json['instrucciones'] as List?)
            ?.map((i) => Instruccion.fromJson(Map<String, dynamic>.from(i)))
            .toList() ??
        const <Instruccion>[];

    return Rutina(
      id: json['id'],
      nombre: json['nombre'],
      duracion: enMinutos ? guardada * 60 : guardada,
      repeticiones: json['repeticiones'] ?? 0,
      fotoPath: json['fotoPath'],
      description: json['description'],
      fechaCreacion: DateTime.parse(json['fechaCreacion']),
      instrucciones: instrucciones,
    );
  }
}
