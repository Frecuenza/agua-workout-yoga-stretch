import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/services/config_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('los ajustes de repeticiones y conteo persisten', () async {
    SharedPreferences.setMockInitialValues({});
    final config = ConfigService();
    await config.ready;

    expect(config.intervaloRepeticiones, 3);
    expect(config.segundosConteo, 3);

    await config.setIntervaloRepeticiones(5);
    await config.setSegundosConteo(7);

    final recargado = ConfigService();
    await recargado.ready;
    expect(recargado.intervaloRepeticiones, 5);
    expect(recargado.segundosConteo, 7);
  });

  test('la lectura de instrucciones se puede activar y persiste', () async {
    SharedPreferences.setMockInitialValues({});
    final config = ConfigService();
    await config.ready;

    expect(config.leerInstrucciones, isFalse);
    await config.setLeerInstrucciones(true);

    final recargado = ConfigService();
    await recargado.ready;
    expect(recargado.leerInstrucciones, isTrue);
  });

  test('los ajustes tienen un mínimo de un segundo', () async {
    SharedPreferences.setMockInitialValues({});
    final config = ConfigService();
    await config.ready;

    await config.setIntervaloRepeticiones(0);
    await config.setSegundosConteo(-2);

    expect(config.intervaloRepeticiones, 1);
    expect(config.segundosConteo, 1);
  });
}
