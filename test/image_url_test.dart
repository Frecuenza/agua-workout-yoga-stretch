import 'package:flutter_test/flutter_test.dart';
import 'package:yoga_app/utils/image_url.dart';

void main() {
  test('las URLs externas se reenvían por el proxy', () {
    final url = imageUrl('https://upload.wikimedia.org/foo.jpg');
    expect(url, startsWith('https://wsrv.nl/?url='));
    expect(url, contains('upload.wikimedia.org'));
  });

  test('los hosts con CORS y las rutas locales no se tocan', () {
    expect(
      imageUrl('https://images.unsplash.com/photo.jpg'),
      'https://images.unsplash.com/photo.jpg',
    );
    expect(imageUrl('/tmp/foto.png'), '/tmp/foto.png');
    expect(imageUrl(''), '');
  });

  test('se puede configurar un proxy propio', () {
    final original = imageProxyBaseUrl;
    imageProxyBaseUrl = 'https://images.midominio.com/?url=';
    try {
      expect(
        imageUrlProxy('https://ejemplo.com/a.png'),
        startsWith('https://images.midominio.com/?url='),
      );
      expect(necesitaProxy('https://images.unsplash.com/a.png'), isFalse);
      expect(necesitaProxy('/tmp/a.png'), isFalse);
    } finally {
      imageProxyBaseUrl = original;
    }
  });
}
