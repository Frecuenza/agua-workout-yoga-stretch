import 'package:flutter/foundation.dart';

/// Hosts que ya envían `Access-Control-Allow-Origin` y no necesitan proxy.
const Set<String> _hostsConCors = {
  'unsplash.com',
  'images.unsplash.com',
  'plus.unsplash.com',
  'source.unsplash.com',
  'picsum.photos',
  'fastly.picsum.photos',
  'via.placeholder.com',
  'placehold.co',
  'placeimg.com',
  'localhost',
  '127.0.0.1',
};

/// Devuelve una URL apta para `Image.network`.
///
/// En Android se devuelve la URL original sin cambios (no hay CORS en nativo).
/// En Web, las URLs http(s) de hosts que no se sabe que envíen CORS se
/// reenvían por `wsrv.nl`, que agrega `access-control-allow-origin: *`.
/// Así se pueden pegar URLs como las de Storyblok sin que falte la imagen.
String imageUrl(String url) {
  if (url.trim().isEmpty || !kIsWeb) return url;

  final uri = Uri.tryParse(url.trim());
  if (uri == null ||
      (uri.scheme != 'http' && uri.scheme != 'https') ||
      uri.host.isEmpty) {
    return url;
  }

  if (_hostsConCors.contains(uri.host.toLowerCase())) return url;

  return 'https://wsrv.nl/?url=${Uri.encodeQueryComponent(uri.toString())}';
}
