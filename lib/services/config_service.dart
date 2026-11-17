import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Configuración global de la app (por ahora, el descanso entre rutinas).
class ConfigService with ChangeNotifier {
  static const String _keyDescanso = 'descanso_global_segundos';
  static const int valorPorDefecto = 30;

  int _descansoGlobalSegundos = valorPorDefecto;

  int get descansoGlobalSegundos => _descansoGlobalSegundos;

  /// Se expone para poder cargar la preferencia antes de iniciar la app.
  late final Future<void> ready;

  ConfigService() {
    ready = _cargar();
  }

  Future<void> _cargar() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(_keyDescanso)) return;
    _descansoGlobalSegundos = prefs.getInt(_keyDescanso) ?? valorPorDefecto;
    notifyListeners();
  }

  Future<void> setDescansoGlobalSegundos(int value) async {
    final segundos = value < 0 ? 0 : value;
    _descansoGlobalSegundos = segundos;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyDescanso, segundos);
  }
}
