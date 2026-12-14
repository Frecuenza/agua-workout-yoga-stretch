import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_strings.dart';

/// Qué se lee en voz alta durante la preparación y los descansos.
enum ModoLecturaVoz { ninguno, titulo, descripcion, ambos }

extension ModoLecturaVozExtension on ModoLecturaVoz {
  /// Localized label. Falls back to Spanish when [lang] is null.
  String etiqueta([AppLanguage? lang]) => switch (this) {
    ModoLecturaVoz.ninguno => AppStrings.trLang(
      lang ?? AppLanguage.es,
      'voice_mode_none',
    ),
    ModoLecturaVoz.titulo => AppStrings.trLang(
      lang ?? AppLanguage.es,
      'voice_mode_title',
    ),
    ModoLecturaVoz.descripcion => AppStrings.trLang(
      lang ?? AppLanguage.es,
      'voice_mode_description',
    ),
    ModoLecturaVoz.ambos => AppStrings.trLang(
      lang ?? AppLanguage.es,
      'voice_mode_both',
    ),
  };
}

/// Configuración global de la app (descanso y lectura en voz alta).
class ConfigService with ChangeNotifier {
  static const String _keyDescanso = 'descanso_global_segundos';
  static const String _keyIntervalo = 'intervalo_repeticiones_segundos';
  static const String _keyConteo = 'segundos_conteo_aviso';
  static const String _keyLeerInstrucciones = 'leer_instrucciones';
  static const String _keyDecirRepeticiones = 'leer_repeticiones_instrucciones';
  static const String _keyDecirSegundos = 'leer_segundos_instrucciones';
  static const String _keyLecturaVoz = 'lectura_voz';
  static const String _keyLeerDescripcion = 'leer_descripcion_voz';
  static const String _keyVelocidadVoz = 'velocidad_voz';
  static const int valorPorDefecto = 15;
  static const int intervaloPorDefecto = 6;
  static const int conteoPorDefecto = 3;
  static const ModoLecturaVoz modoLecturaVozPorDefecto = ModoLecturaVoz.ambos;
  static const double velocidadVozPorDefecto = 0.7;
  static const double velocidadVozMinima = 0.5;
  static const double velocidadVozMaxima = 1.5;

  int _descansoGlobalSegundos = valorPorDefecto;
  int _intervaloRepeticiones = intervaloPorDefecto;
  int _segundosConteo = conteoPorDefecto;
  bool _leerInstrucciones = true;
  bool _decirRepeticiones = true;
  bool _decirSegundos = false;
  ModoLecturaVoz _modoLecturaVoz = modoLecturaVozPorDefecto;
  double _velocidadVoz = velocidadVozPorDefecto;

  int get descansoGlobalSegundos => _descansoGlobalSegundos;
  int get intervaloRepeticiones => _intervaloRepeticiones;
  int get segundosConteo => _segundosConteo;
  bool get leerInstrucciones => _leerInstrucciones;
  bool get decirRepeticiones => _decirRepeticiones;
  bool get decirSegundos => _decirSegundos;
  ModoLecturaVoz get modoLecturaVoz => _modoLecturaVoz;
  double get velocidadVoz => _velocidadVoz;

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
    _leerInstrucciones = prefs.getBool(_keyLeerInstrucciones) ?? true;
    _decirRepeticiones = prefs.getBool(_keyDecirRepeticiones) ?? true;
    _decirSegundos = prefs.getBool(_keyDecirSegundos) ?? false;
    final velocidadGuardada = prefs.getDouble(_keyVelocidadVoz);
    if (velocidadGuardada != null) {
      _velocidadVoz = _limitarVelocidad(velocidadGuardada);
    }
    final guardado = prefs.getString(_keyLecturaVoz);
    if (guardado != null) {
      _modoLecturaVoz = ModoLecturaVoz.values.firstWhere(
        (modo) => modo.name == guardado,
        orElse: () => modoLecturaVozPorDefecto,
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

  /// Cantidad de repeticiones que se lee al iniciar un paso por repeticiones.
  Future<void> setDecirRepeticiones(bool value) async {
    _decirRepeticiones = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyDecirRepeticiones, value);
  }

  /// Duración en segundos que se lee al iniciar un paso por tiempo.
  Future<void> setDecirSegundos(bool value) async {
    _decirSegundos = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyDecirSegundos, value);
  }

  /// Velocidad de la síntesis de voz. `1.0` es la velocidad normal; el rango
  /// permitido es 0.5–1.5 para no caer en valores inaudibles.
  Future<void> setVelocidadVoz(double value) async {
    _velocidadVoz = _limitarVelocidad(value);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyVelocidadVoz, _velocidadVoz);
  }

  double _limitarVelocidad(double value) {
    if (value < velocidadVozMinima) return velocidadVozMinima;
    if (value > velocidadVozMaxima) return velocidadVozMaxima;
    return value;
  }

  Future<void> setDescansoGlobalSegundos(int value) async {
    final segundos = value < 0 ? 0 : value;
    _descansoGlobalSegundos = segundos;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyDescanso, segundos);
  }
}
