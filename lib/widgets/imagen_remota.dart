import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../utils/image_url.dart';

/// Imagen remota con dos intentos: primero la URL original (en nativo) o el
/// proxy (en Web, donde el CORS suele bloquear el acceso directo) y, si falla,
/// el otro. Si ambos fallan se muestra [fallback].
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
    return Image.network(
      destino,
      width: width,
      height: height,
      fit: fit,
      loadingBuilder: loadingBuilder,
      errorBuilder: alFallar,
    );
  }

  @override
  Widget build(BuildContext context) {
    final texto = url.trim();
    if (!necesitaProxy(texto)) {
      return _cargar(texto, _ultimoError);
    }

    final proxy = imageUrlProxy(texto);
    final principal = kIsWeb ? proxy : texto;
    final alternativo = kIsWeb ? texto : proxy;
    return _cargar(
      principal,
      (_, __, ___) => _cargar(alternativo, _ultimoError),
    );
  }
}
