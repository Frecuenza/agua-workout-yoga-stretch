/// Un workout asignado a una lista con nombre (p. ej. "Lunes", "Fuerza").
class TodoItem {
  final String id;
  final String workoutId;
  final String lista;
  final DateTime fechaCreacion;

  TodoItem({
    required this.id,
    required this.workoutId,
    required this.lista,
    DateTime? fechaCreacion,
  }) : fechaCreacion = fechaCreacion ?? DateTime.now();

  TodoItem copyWith({
    String? id,
    String? workoutId,
    String? lista,
    DateTime? fechaCreacion,
  }) {
    return TodoItem(
      id: id ?? this.id,
      workoutId: workoutId ?? this.workoutId,
      lista: lista ?? this.lista,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'workoutId': workoutId,
    'lista': lista,
    'fechaCreacion': fechaCreacion.toIso8601String(),
  };

  factory TodoItem.fromJson(Map<String, dynamic> json) => TodoItem(
    id: json['id'] as String,
    workoutId: json['workoutId'] as String,
    // Compatibilidad con la versión anterior que usaba "texto"/"hecho".
    lista: (json['lista'] ?? json['texto'] ?? '') as String,
    fechaCreacion: DateTime.parse(json['fechaCreacion'] as String),
  );
}
