import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeService with ChangeNotifier {
  static const String _key = 'modo_noche';
  bool _modoNoche = false;

  bool get modoNoche => _modoNoche;

  ThemeService() {
    _cargar();
  }

  Future<void> _cargar() async {
    final prefs = await SharedPreferences.getInstance();
    _modoNoche = prefs.getBool(_key) ?? false;
    notifyListeners();
  }

  Future<void> setModoNoche(bool value) async {
    _modoNoche = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, value);
  }
}
