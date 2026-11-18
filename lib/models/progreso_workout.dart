/// Progreso de un workout guardado al salir, para poder continuar después.
///
/// No se guarda en [Workout] porque es estado de reproducción, no una
/// configuración del workout (y así no se mezcla con la importación CSV).
class ProgresoWorkout {
  final String workoutId;

  /// Rutinas del workout en el momento de guardar. Si cambiaron, el progreso
  /// se descarta para no restaurar índices que ya no existen.
  final List<String> rutinaIds;
  final int indice;
  final int instruccionIndice;
  final int repeticionesHechas;

  /// Conteo actual del paso (o null si se estaba esperando a la voz).
  final int? restante;
  final bool enDescanso;
  final bool preparando;
  final int? descansoRestante;
  final bool pausado;
  final bool auto;
  final DateTime guardadoEn;

  ProgresoWorkout({
    required this.workoutId,
    required this.rutinaIds,
    required this.indice,
    required this.instruccionIndice,
    required this.repeticionesHechas,
    this.restante,
    required this.enDescanso,
    required this.preparando,
    this.descansoRestante,
    this.pausado = false,
    this.auto = true,
    DateTime? guardadoEn,
  }) : guardadoEn = guardadoEn ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'workoutId': workoutId,
    'rutinaIds': rutinaIds,
    'indice': indice,
    'instruccionIndice': instruccionIndice,
    'repeticionesHechas': repeticionesHechas,
    'restante': restante,
    'enDescanso': enDescanso,
    'preparando': preparando,
    'descansoRestante': descansoRestante,
    'pausado': pausado,
    'auto': auto,
    'guardadoEn': guardadoEn.toIso8601String(),
  };

  factory ProgresoWorkout.fromJson(Map<String, dynamic> json) {
    return ProgresoWorkout(
      workoutId: json['workoutId'] as String,
      rutinaIds: (json['rutinaIds'] as List?)?.cast<String>().toList() ?? [],
      indice: json['indice'] as int? ?? 0,
      instruccionIndice: json['instruccionIndice'] as int? ?? 0,
      repeticionesHechas: json['repeticionesHechas'] as int? ?? 0,
      restante: json['restante'] as int?,
      enDescanso: json['enDescanso'] as bool? ?? false,
      preparando: json['preparando'] as bool? ?? false,
      descansoRestante: json['descansoRestante'] as int?,
      pausado: json['pausado'] as bool? ?? false,
      auto: json['auto'] as bool? ?? true,
      guardadoEn: DateTime.tryParse(json['guardadoEn'] as String? ?? ''),
    );
  }
}
