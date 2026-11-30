class TodoItem {
  final String id;
  final String workoutId;
  final String texto;
  final bool hecho;
  final DateTime fechaCreacion;

  TodoItem({
    required this.id,
    required this.workoutId,
    required this.texto,
    this.hecho = false,
    DateTime? fechaCreacion,
  }) : fechaCreacion = fechaCreacion ?? DateTime.now();

  TodoItem copyWith({
    String? id,
    String? workoutId,
    String? texto,
    bool? hecho,
    DateTime? fechaCreacion,
  }) {
    return TodoItem(
      id: id ?? this.id,
      workoutId: workoutId ?? this.workoutId,
      texto: texto ?? this.texto,
      hecho: hecho ?? this.hecho,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'workoutId': workoutId,
    'texto': texto,
    'hecho': hecho,
    'fechaCreacion': fechaCreacion.toIso8601String(),
  };

  factory TodoItem.fromJson(Map<String, dynamic> json) => TodoItem(
    id: json['id'] as String,
    workoutId: json['workoutId'] as String,
    texto: json['texto'] as String? ?? '',
    hecho: json['hecho'] as bool? ?? false,
    fechaCreacion: DateTime.parse(json['fechaCreacion'] as String),
  );
}
