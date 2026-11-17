import 'package:flutter_test/flutter_test.dart';
import 'package:yoga_app/models/instruccion.dart';
import 'package:yoga_app/models/rutina.dart';

void main() {
  test('las instrucciones se guardan y se recuperan con su tipo', () {
    final rutina = Rutina(
      id: '1',
      nombre: 'Respiración',
      duracion: 40,
      instrucciones: const [
        Instruccion(texto: 'Inhala', duracionSegundos: 10),
        Instruccion(texto: 'Repite', repeticiones: 5),
        Instruccion(texto: 'Exhala', duracionSegundos: 30),
      ],
    );

    final restaurada = Rutina.fromJson(rutina.toJson());

    expect(restaurada.tieneInstrucciones, isTrue);
    expect(restaurada.instrucciones.length, 3);
    expect(restaurada.instrucciones.first.texto, 'Inhala');
    expect(restaurada.instrucciones.first.porTiempo, isTrue);
    expect(restaurada.instrucciones.first.duracionSegundos, 10);
    expect(restaurada.instrucciones[1].porRepeticiones, isTrue);
    expect(restaurada.instrucciones[1].repeticiones, 5);
    expect(restaurada.instrucciones[1].duracionSegundos, 0);
  });

  test('duraciones antiguas en minutos se migran a segundos', () {
    final antigua = Rutina.fromJson({
      'id': '2',
      'nombre': 'Plancha',
      'duracion': 2,
      'esSegundos': false,
      'repeticiones': 0,
      'fechaCreacion': DateTime(2024).toIso8601String(),
    });

    expect(antigua.duracion, 120);
    expect(antigua.tieneInstrucciones, isFalse);
  });

  test('duracionMinutos legacy también se convierte a segundos', () {
    final antigua = Rutina.fromJson({
      'id': '3',
      'nombre': 'Postura',
      'duracionMinutos': 1,
      'fechaCreacion': DateTime(2024).toIso8601String(),
    });

    expect(antigua.duracion, 60);
  });
}
