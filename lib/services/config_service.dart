import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Configuración global de la app (descanso y lectura en voz alta).
class ConfigService with ChangeNotifier {
  static const String _keyDescanso = 'descanso_global_segundos';
  static const String _keyLeerDescripcion = 'leer_descripcion_voz';
  static const int valorPorDefecto = 30;

  int _descansoGlobalSegundos = valorPorDefecto;
  bool _leerDescripcion = false;

  int get descansoGlobalSegundos => _descansoGlobalSegundos;
  bool get leerDescripcion => _leerDescripcion;

  /// Se expone para poder cargar la preferencia antes de iniciar la app.
  late final Future<void> ready;

  ConfigService() {
    ready = _cargar();
  }

  Future<void> _cargar() async {
    final prefs = await SharedPreferences.getInstance();
    _descansoGlobalSegundos = prefs.getInt(_keyDescanso) ?? valorPorDefecto;
    _leerDescripcion = prefs.getBool(_keyLeerDescripcion) ?? false;
    notifyListeners();
  }

  Future<void> setLeerDescripcion(bool value) async {
    _leerDescripcion = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLeerDescripcion, value);
  }

  Future<void> setDescansoGlobalSegundos(int value) async {
    final segundos = value < 0 ? 0 : value;
    _descansoGlobalSegundos = segundos;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyDescanso, segundos);
  }
}
