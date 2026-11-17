/// Un paso numerado dentro de una rutina.
/// Cada instrucción tiene tiempo (en segundos) O repeticiones, nunca ambas.
class Instruccion {
  final String texto;
  final int duracionSegundos;
  final int repeticiones;

  const Instruccion({
    required this.texto,
    this.duracionSegundos = 0,
    this.repeticiones = 0,
  });

  bool get porTiempo => duracionSegundos > 0;
  bool get porRepeticiones => repeticiones > 0;

  Map<String, dynamic> toJson() => {
    'texto': texto,
    'duracionSegundos': duracionSegundos,
    'repeticiones': repeticiones,
  };

  factory Instruccion.fromJson(Map<String, dynamic> json) => Instruccion(
    texto: json['texto']?.toString() ?? '',
    duracionSegundos: json['duracionSegundos'] ?? 0,
    repeticiones: json['repeticiones'] ?? 0,
  );
}
