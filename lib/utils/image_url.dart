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
/// En Web se reenvían por `wsrv.nl` los hosts que no se sabe que envíen CORS,
/// porque el navegador bloquea la imagen si falta esa cabecera.
/// En Android también se usa el proxy: algunos hosts (por ejemplo Wikimedia)
/// responden `429` a la IP del dispositivo, pero sí sirven la imagen a través
/// de `wsrv.nl`. Así las mismas URLs funcionan en Web y en el teléfono.
String imageUrl(String url) {
  if (url.trim().isEmpty) return url;

  final uri = Uri.tryParse(url.trim());
  if (uri == null ||
      (uri.scheme != 'http' && uri.scheme != 'https') ||
      uri.host.isEmpty) {
    return url;
  }

  if (_hostsConCors.contains(uri.host.toLowerCase())) return url;

  return 'https://wsrv.nl/?url=${Uri.encodeQueryComponent(uri.toString())}';
}
