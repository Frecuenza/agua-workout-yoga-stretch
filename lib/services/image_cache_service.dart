import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../utils/image_url.dart';

/// Caché en disco compartida por el widget de imágenes y por la descarga de
/// fondo. No es almacenamiento permanente: el sistema puede limpiarla y el
/// usuario no gestiona archivos ni cambia el CSV.
final CacheManager imagenCacheManager = CacheManager(
  Config(
    'yoga_imagenes',
    stalePeriod: const Duration(days: 30),
    maxNrOfCacheObjects: 1000,
  ),
);

/// Descarga de fondo las imágenes de las rutinas para que puedan verse sin
/// conexión. Mantiene el mismo flujo de URLs (directo → proxy o proxy →
/// directo en Web) usado al mostrarlas.
class ImageCacheService {
  ImageCacheService({Future<void> Function(String url)? descargar})
    : _descargar = descargar ?? _descargarConCache;

  final Future<void> Function(String url) _descargar;
  final Set<String> _enProceso = <String>{};
  final Set<String> _listas = <String>{};

  static Future<void> _descargarConCache(String url) async {
    await imagenCacheManager.getSingleFile(url);
  }

  /// Descarga (si hace falta) las imágenes únicas de [urls]. Los errores se
  /// ignoran: una imagen que no está disponible no debe interrumpir la app.
  Future<void> precargar(Iterable<String> urls) async {
    final unicas = <String>{};
    for (final url in urls) {
      final texto = url.trim();
      if (texto.isNotEmpty) unicas.add(texto);
    }
    // Descarga en paralelo con límite bajo para no saturar red/CPU en arranque.
    const lote = 3;
    final lista = unicas.toList();
    for (var i = 0; i < lista.length; i += lote) {
      final fin = (i + lote < lista.length) ? i + lote : lista.length;
      await Future.wait(lista.sublist(i, fin).map(_precargarUna));
    }
  }

  Future<void> _precargarUna(String url) async {
    if (_listas.contains(url) || !_enProceso.add(url)) return;
    try {
      for (final candidato in candidatosImagen(url)) {
        try {
          await _descargar(candidato);
          _listas.add(url);
          return;
        } catch (_) {
          // Se prueba el otro destino (proxy/directo).
        }
      }
    } finally {
      _enProceso.remove(url);
    }
  }
}
