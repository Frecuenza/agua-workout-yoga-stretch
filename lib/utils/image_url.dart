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

/// Base del proxy de imágenes. Debe aceptar el parámetro `url` con la URL
/// destino codificada. Para usar un proxy propio, cambiar este valor (por
/// ejemplo, `https://images.midominio.com/?url=`).
String imageProxyBaseUrl = 'https://wsrv.nl/?url=';

/// Indica si la imagen debe pasar por el proxy: URLs http(s) de hosts que no
/// se sabe que envíen CORS. Las rutas locales/no http no se reenvían.
bool necesitaProxy(String url) {
  final texto = url.trim();
  final uri = Uri.tryParse(texto);
  if (uri == null ||
      (uri.scheme != 'http' && uri.scheme != 'https') ||
      uri.host.isEmpty) {
    return false;
  }
  return !_hostsConCors.contains(uri.host.toLowerCase());
}

/// Devuelve la URL para cargar la imagen a través del proxy configurado.
/// Si no hace falta proxy, devuelve la URL original sin cambios.
String imageUrlProxy(String url) {
  final texto = url.trim();
  if (!necesitaProxy(texto)) return texto;
  return '$imageProxyBaseUrl${Uri.encodeQueryComponent(texto)}';
}

/// URLs a probar, en orden, para una imagen. En nativo se intenta primero la
/// original y luego el proxy; en Web al revés, por CORS. Se usa tanto para
/// mostrar la imagen como para descargarla de fondo a caché.
List<String> candidatosImagen(String url, {bool? esWeb}) {
  final texto = url.trim();
  if (texto.isEmpty) return const <String>[];
  if (!necesitaProxy(texto)) return <String>[texto];
  final proxy = imageUrlProxy(texto);
  final web = esWeb ?? kIsWeb;
  return web ? <String>[proxy, texto] : <String>[texto, proxy];
}

/// Compatibilidad con el código existente.
String imageUrl(String url) => imageUrlProxy(url);
