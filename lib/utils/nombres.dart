/// Normaliza un nombre para comparar rutinas/workouts por nombre.
/// Solo ignora mayúsculas y espacios sobrantes: "Gato" == " gato ".
String normalizarNombre(String nombre) => nombre.trim().toLowerCase();

/// Normaliza encabezados de CSV: sin acentos ni guiones/guiones bajos.
String normalizarClave(String texto) {
  const acentos = {
    'á': 'a',
    'é': 'e',
    'í': 'i',
    'ó': 'o',
    'ú': 'u',
    'ü': 'u',
    'ñ': 'n',
  };
  final buffer = StringBuffer();
  for (final runa in texto.trim().toLowerCase().runes) {
    final c = String.fromCharCode(runa);
    if (c == ' ' || c == '_' || c == '-') continue;
    buffer.write(acentos[c] ?? c);
  }
  return buffer.toString();
}
