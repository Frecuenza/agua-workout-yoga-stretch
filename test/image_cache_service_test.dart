import 'package:flutter_test/flutter_test.dart';
import 'package:yoga_app/services/image_cache_service.dart';

void main() {
  test('precarga URLs únicas y no vacías', () async {
    final descargadas = <String>[];
    final service = ImageCacheService(
      descargar: (url) async {
        descargadas.add(url);
      },
    );

    await service.precargar([
      'https://images.unsplash.com/a.jpg',
      'https://images.unsplash.com/a.jpg',
      '',
      '   ',
    ]);

    expect(descargadas, ['https://images.unsplash.com/a.jpg']);
  });

  test('si falla el directo prueba el proxy y no repite intentos', () async {
    final descargadas = <String>[];
    final service = ImageCacheService(
      descargar: (url) async {
        descargadas.add(url);
        if (url == 'https://ejemplo.com/a.png') {
          throw Exception('sin conexión');
        }
      },
    );

    await service.precargar(['https://ejemplo.com/a.png']);
    await service.precargar(['https://ejemplo.com/a.png']);

    expect(descargadas, [
      'https://ejemplo.com/a.png',
      'https://wsrv.nl/?url=https%3A%2F%2Fejemplo.com%2Fa.png',
    ]);
  });
}
