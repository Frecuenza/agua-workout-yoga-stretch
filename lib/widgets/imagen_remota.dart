import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../services/image_cache_service.dart';
import '../utils/image_url.dart';

/// Imagen remota con dos intentos: primero la URL original (en nativo) o el
/// proxy (en Web, donde el CORS suele bloquear el acceso directo) y, si falla,
/// el otro. Si ambos fallan se muestra [fallback].
///
/// Las imágenes se guardan en la caché de la app: al verse una vez quedan
/// disponibles sin conexión, sin cambiar URLs ni almacenar archivos propios.
class ImagenRemota extends StatelessWidget {
  const ImagenRemota({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.loadingBuilder,
    this.fallback = const Icon(Icons.broken_image),
    this.errorBuilder,
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget Function(BuildContext, Widget, ImageChunkEvent?)? loadingBuilder;
  final Widget fallback;
  final Widget Function(BuildContext, Object, StackTrace?)? errorBuilder;

  Widget _ultimoError(BuildContext context, Object error, StackTrace? stack) {
    return errorBuilder?.call(context, error, stack) ?? fallback;
  }

  Widget _cargar(
    String destino,
    Widget Function(BuildContext, Object, StackTrace?) alFallar,
  ) {
    return CachedNetworkImage(
      imageUrl: destino,
      cacheManager: imagenCacheManager,
      width: width,
      height: height,
      fit: fit,
      progressIndicatorBuilder: loadingBuilder == null
          ? null
          : (context, destino, progress) {
              return loadingBuilder!(
                context,
                const SizedBox.shrink(),
                ImageChunkEvent(
                  cumulativeBytesLoaded: progress.downloaded,
                  expectedTotalBytes: progress.totalSize,
                ),
              );
            },
      errorWidget: (context, destino, error) => alFallar(context, error, null),
    );
  }

  @override
  Widget build(BuildContext context) {
    final candidatos = candidatosImagen(url);
    if (candidatos.isEmpty) return fallback;

    Widget cargar(int indice) {
      return _cargar(candidatos[indice], (context, error, stack) {
        if (indice + 1 < candidatos.length) return cargar(indice + 1);
        return _ultimoError(context, error, stack);
      });
    }

    return cargar(0);
  }
}
