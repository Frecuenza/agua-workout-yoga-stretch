import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/rutina.dart';

class RutinaService with ChangeNotifier {
  static const String _key = 'workout_rutinas';
  List<Rutina> _rutinas = [];

  List<Rutina> get rutinas => List.unmodifiable(_rutinas);

  /// Carga inicial. Debe esperarse antes de cualquier escritura para que una
  /// lectura lenta (típica en Android) no pise datos recién importados.
  late final Future<void> ready;

  RutinaService() {
    ready = loadRutinas();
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
    _rutinas.insert(0, rutina);
    await _save();
    notifyListeners();
  }

  // Agrega varias rutinas de una sola vez (para importación CSV).
  Future<void> addRutinas(List<Rutina> nuevas) async {
    if (nuevas.isEmpty) return;
    _rutinas.insertAll(0, nuevas);
    await _save();
    notifyListeners();
  }

  // Actualiza varias rutinas existentes de una sola vez (para importación CSV).
  Future<void> updateRutinas(List<Rutina> actualizadas) async {
    if (actualizadas.isEmpty) return;
    final porId = {for (final r in actualizadas) r.id: r};
    for (var i = 0; i < _rutinas.length; i++) {
      final r = porId[_rutinas[i].id];
      if (r != null) _rutinas[i] = r;
    }
    await _save();
    notifyListeners();
  }

  // Reordena las rutinas según el orden de IDs dado (arrastrar y soltar).
  // Las rutinas no incluidas en orderedIds conservan su posición.
  Future<void> reorderRutinas(List<String> orderedIds) async {
    final porId = {for (final r in _rutinas) r.id: r};
    final reordenadas = <Rutina>[];
    for (final id in orderedIds) {
      final r = porId[id];
      if (r != null) reordenadas.add(r);
    }
    int i = 0;
    _rutinas = _rutinas
        .map((r) => orderedIds.contains(r.id) ? reordenadas[i++] : r)
        .toList();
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

  /// Elimina varias rutinas de una sola vez (borrado múltiple).
  Future<void> deleteRutinas(List<String> ids) async {
    if (ids.isEmpty) return;
    final conjunto = ids.toSet();
    _rutinas.removeWhere((r) => conjunto.contains(r.id));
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
