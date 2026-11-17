import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Qué se lee en voz alta durante la preparación y los descansos.
enum ModoLecturaVoz { ninguno, titulo, descripcion, ambos }

extension ModoLecturaVozExtension on ModoLecturaVoz {
  String get etiqueta => switch (this) {
    ModoLecturaVoz.ninguno => 'Ninguno',
    ModoLecturaVoz.titulo => 'Solo título',
    ModoLecturaVoz.descripcion => 'Solo descripción',
    ModoLecturaVoz.ambos => 'Título y descripción',
  };
}

/// Configuración global de la app (descanso y lectura en voz alta).
class ConfigService with ChangeNotifier {
  static const String _keyDescanso = 'descanso_global_segundos';
  static const String _keyIntervalo = 'intervalo_repeticiones_segundos';
  static const String _keyConteo = 'segundos_conteo_aviso';
  static const String _keyLeerInstrucciones = 'leer_instrucciones';
  static const String _keyLecturaVoz = 'lectura_voz';
  static const String _keyLeerDescripcion = 'leer_descripcion_voz';
  static const int valorPorDefecto = 30;
  static const int intervaloPorDefecto = 3;
  static const int conteoPorDefecto = 3;

  int _descansoGlobalSegundos = valorPorDefecto;
  int _intervaloRepeticiones = intervaloPorDefecto;
  int _segundosConteo = conteoPorDefecto;
  bool _leerInstrucciones = false;
  ModoLecturaVoz _modoLecturaVoz = ModoLecturaVoz.titulo;

  int get descansoGlobalSegundos => _descansoGlobalSegundos;
  int get intervaloRepeticiones => _intervaloRepeticiones;
  int get segundosConteo => _segundosConteo;
  bool get leerInstrucciones => _leerInstrucciones;
  ModoLecturaVoz get modoLecturaVoz => _modoLecturaVoz;

  /// Se expone para poder cargar la preferencia antes de iniciar la app.
  late final Future<void> ready;

  ConfigService() {
    ready = _cargar();
  }

  Future<void> _cargar() async {
    final prefs = await SharedPreferences.getInstance();
    _descansoGlobalSegundos = prefs.getInt(_keyDescanso) ?? valorPorDefecto;
    _intervaloRepeticiones = prefs.getInt(_keyIntervalo) ?? intervaloPorDefecto;
    _segundosConteo = prefs.getInt(_keyConteo) ?? conteoPorDefecto;
    _leerInstrucciones = prefs.getBool(_keyLeerInstrucciones) ?? false;
    final guardado = prefs.getString(_keyLecturaVoz);
    if (guardado != null) {
      _modoLecturaVoz = ModoLecturaVoz.values.firstWhere(
        (modo) => modo.name == guardado,
        orElse: () => ModoLecturaVoz.titulo,
      );
    } else if (prefs.containsKey(_keyLeerDescripcion)) {
      // Migración de la preferencia anterior: antes el título siempre se leía.
      _modoLecturaVoz = prefs.getBool(_keyLeerDescripcion) == true
          ? ModoLecturaVoz.ambos
          : ModoLecturaVoz.titulo;
    }
    notifyListeners();
  }

  Future<void> setModoLecturaVoz(ModoLecturaVoz value) async {
    _modoLecturaVoz = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLecturaVoz, value.name);
  }

  Future<void> setIntervaloRepeticiones(int value) async {
    final segundos = value < 1 ? 1 : value;
    _intervaloRepeticiones = segundos;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyIntervalo, segundos);
  }

  Future<void> setSegundosConteo(int value) async {
    final segundos = value < 1 ? 1 : value;
    _segundosConteo = segundos;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyConteo, segundos);
  }

  Future<void> setLeerInstrucciones(bool value) async {
    _leerInstrucciones = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLeerInstrucciones, value);
  }

  Future<void> setDescansoGlobalSegundos(int value) async {
    final segundos = value < 0 ? 0 : value;
    _descansoGlobalSegundos = segundos;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyDescanso, segundos);
  }
}
