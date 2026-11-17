import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/rutina.dart';

class RutinaService with ChangeNotifier {
  static const String _key = 'workout_rutinas';
  List<Rutina> _rutinas = [];

  List<Rutina> get rutinas => List.unmodifiable(_rutinas);

  RutinaService() {
    loadRutinas();
  }

  Future<void> loadRutinas() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_key);
    if (data != null) {
      final list = (jsonDecode(data) as List).cast<Map<String, dynamic>>();
      _rutinas = list.map(Rutina.fromJson).toList();
      notifyListeners();
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final data = jsonEncode(_rutinas.map((r) => r.toJson()).toList());
    await prefs.setString(_key, data);
  }

  Future<void> addRutina(Rutina rutina) async {
    _rutinas.add(rutina);
    await _save();
    notifyListeners();
  }

  Future<void> updateRutina(Rutina rutina) async {
    final idx = _rutinas.indexWhere((r) => r.id == rutina.id);
    if (idx >= 0) {
      _rutinas[idx] = rutina;
      await _save();
      notifyListeners();
    }
  }

  Future<void> deleteRutina(String id) async {
    _rutinas.removeWhere((r) => r.id == id);
    await _save();
    notifyListeners();
  }

  Rutina? getRutina(String id) {
    try {
      return _rutinas.firstWhere((r) => r.id == id);
    } catch (_) {
      return null;
    }
  }
}