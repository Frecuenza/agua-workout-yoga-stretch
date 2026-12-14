import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/services/config_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('los ajustes de repeticiones y conteo persisten', () async {
    SharedPreferences.setMockInitialValues({});
    final config = ConfigService();
    await config.ready;

    expect(config.intervaloRepeticiones, 6);
    expect(config.segundosConteo, 3);

    await config.setIntervaloRepeticiones(5);
    await config.setSegundosConteo(7);

    final recargado = ConfigService();
    await recargado.ready;
    expect(recargado.intervaloRepeticiones, 5);
    expect(recargado.segundosConteo, 7);
  });

  test('la lectura de instrucciones se puede desactivar y persiste', () async {
    SharedPreferences.setMockInitialValues({});
    final config = ConfigService();
    await config.ready;

    expect(config.leerInstrucciones, isTrue);
    await config.setLeerInstrucciones(false);

    final recargado = ConfigService();
    await recargado.ready;
    expect(recargado.leerInstrucciones, isFalse);
  });

  test('las opciones de detalle de las instrucciones persisten', () async {
    SharedPreferences.setMockInitialValues({});
    final config = ConfigService();
    await config.ready;

    // Por defecto se mantiene el comportamiento anterior: repeticiones sí,
    // segundos no.
    expect(config.decirRepeticiones, isTrue);
    expect(config.decirSegundos, isFalse);

    await config.setDecirRepeticiones(false);
    await config.setDecirSegundos(true);

    final recargado = ConfigService();
    await recargado.ready;
    expect(recargado.decirRepeticiones, isFalse);
    expect(recargado.decirSegundos, isTrue);
  });

  test('por defecto se leen el título y la descripción', () async {
    SharedPreferences.setMockInitialValues({});
    final config = ConfigService();
    await config.ready;

    expect(config.modoLecturaVoz, ModoLecturaVoz.ambos);

    await config.setModoLecturaVoz(ModoLecturaVoz.titulo);
    final recargado = ConfigService();
    await recargado.ready;
    expect(recargado.modoLecturaVoz, ModoLecturaVoz.titulo);
  });

  test('la velocidad de la voz persiste y se limita al rango', () async {
    SharedPreferences.setMockInitialValues({});
    final config = ConfigService();
    await config.ready;

    expect(config.velocidadVoz, 0.7);
    await config.setVelocidadVoz(1.2);

    final recargado = ConfigService();
    await recargado.ready;
    expect(recargado.velocidadVoz, 1.2);

    await config.setVelocidadVoz(0.1);
    expect(config.velocidadVoz, 0.5);
    await config.setVelocidadVoz(4);
    expect(config.velocidadVoz, 1.5);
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
