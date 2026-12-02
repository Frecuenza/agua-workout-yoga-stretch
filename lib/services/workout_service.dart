import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/progreso_workout.dart';
import '../models/workout.dart';
import '../utils/nombres.dart';

class WorkoutService with ChangeNotifier {
  static const String _key = 'workout_workouts';
  static const String _keyProgresos = 'workout_progresos';
  List<Workout> _workouts = [];
  final Map<String, ProgresoWorkout> _progresos = {};

  List<Workout> get workouts => List.unmodifiable(_workouts);

  /// Carga inicial. Debe esperarse antes de cualquier escritura para que una
  /// lectura lenta (típica en Android) no pise datos recién importados.
  late final Future<void> ready;

  WorkoutService() {
    ready = _cargar();
  }

  Future<void> _cargar() async {
    await loadWorkouts();
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_keyProgresos);
    if (data == null) return;
    try {
      final decodificado = jsonDecode(data) as Map<String, dynamic>;
      for (final entry in decodificado.entries) {
        _progresos[entry.key] = ProgresoWorkout.fromJson(
          (entry.value as Map).cast<String, dynamic>(),
        );
      }
    } catch (_) {
      // Un progreso corrupto no debe impedir abrir la app.
    }
  }

  Future<void> loadWorkouts() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_key);
    if (data != null) {
      final list = (jsonDecode(data) as List).cast<Map<String, dynamic>>();
      _workouts = list.map(Workout.fromJson).toList();
      notifyListeners();
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final data = jsonEncode(_workouts.map((w) => w.toJson()).toList());
    await prefs.setString(_key, data);
  }

  Future<void> addWorkout(Workout workout) async {
    _workouts.add(workout);
    await _save();
    notifyListeners();
  }

  Future<void> updateWorkout(Workout workout) async {
    final idx = _workouts.indexWhere((w) => w.id == workout.id);
    if (idx >= 0) {
      _workouts[idx] = workout;
      await _save();
      notifyListeners();
    }
  }

  Future<void> deleteWorkout(String id) async {
    _workouts.removeWhere((w) => w.id == id);
    _progresos.remove(id);
    await _save();
    await _guardarProgresos();
    await _eliminarTodosDeWorkout(id);
    notifyListeners();
  }

  Future<void> _eliminarTodosDeWorkout(String workoutId) async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('workout_todos');
    if (data == null) return;
    try {
      final list = (jsonDecode(data) as List).cast<Map<String, dynamic>>();
      final filtrados = list
          .where((item) => item['workoutId'] != workoutId)
          .toList();
      if (filtrados.length == list.length) return;
      await prefs.setString('workout_todos', jsonEncode(filtrados));
    } catch (_) {}
  }

  /// Progreso sin terminar de un workout, o null si no hay uno válido.
  ProgresoWorkout? getProgreso(String workoutId) => _progresos[workoutId];

  Future<void> guardarProgreso(ProgresoWorkout progreso) async {
    _progresos[progreso.workoutId] = progreso;
    await _guardarProgresos();
  }

  Future<void> limpiarProgreso(String workoutId) async {
    if (_progresos.remove(workoutId) == null) return;
    await _guardarProgresos();
  }

  Future<void> _guardarProgresos() async {
    final prefs = await SharedPreferences.getInstance();
    final data = jsonEncode(
      _progresos.map((id, progreso) => MapEntry(id, progreso.toJson())),
    );
    await prefs.setString(_keyProgresos, data);
  }

  // Reordena los workouts según el orden de IDs dado (arrastrar y soltar).
  // Los workouts no incluidos en orderedIds conservan su posición.
  Future<void> reorderWorkouts(List<String> orderedIds) async {
    final porId = {for (final w in _workouts) w.id: w};
    final reordenados = <Workout>[];
    for (final id in orderedIds) {
      final w = porId[id];
      if (w != null) reordenados.add(w);
    }
    int i = 0;
    _workouts = _workouts
        .map((w) => orderedIds.contains(w.id) ? reordenados[i++] : w)
        .toList();
    await _save();
    notifyListeners();
  }

  Workout? getWorkout(String id) {
    try {
      return _workouts.firstWhere((w) => w.id == id);
    } catch (_) {
      return null;
    }
  }

  // Guarda el descanso de un workout (null = volver al global)
  Future<void> setDescanso(String workoutId, int? segundos) async {
    final idx = _workouts.indexWhere((w) => w.id == workoutId);
    if (idx < 0) return;
    _workouts[idx] = _workouts[idx].copyWith(descansoSegundos: segundos);
    await _save();
    notifyListeners();
  }

  // Agrega una rutina a un workout (si aún no está)
  Future<void> addRutina(String workoutId, String rutinaId) async {
    final idx = _workouts.indexWhere((w) => w.id == workoutId);
    if (idx < 0 || _workouts[idx].rutinaIds.contains(rutinaId)) return;
    _workouts[idx] = _workouts[idx].copyWith(
      rutinaIds: [..._workouts[idx].rutinaIds, rutinaId],
    );
    await _save();
    notifyListeners();
  }

  // Agrega varias rutinas a un workout de una sola vez
  Future<void> addRutinas(String workoutId, List<String> rutinaIds) async {
    final idx = _workouts.indexWhere((w) => w.id == workoutId);
    if (idx < 0 || rutinaIds.isEmpty) return;
    final nuevas = rutinaIds
        .where((id) => !_workouts[idx].rutinaIds.contains(id))
        .toList();
    if (nuevas.isEmpty) return;
    _workouts[idx] = _workouts[idx].copyWith(
      rutinaIds: [..._workouts[idx].rutinaIds, ...nuevas],
    );
    await _save();
    notifyListeners();
  }

  // Quita una rutina de un workout
  Future<void> removeRutina(String workoutId, String rutinaId) async {
    final idx = _workouts.indexWhere((w) => w.id == workoutId);
    if (idx < 0 || !_workouts[idx].rutinaIds.contains(rutinaId)) return;
    _workouts[idx] = _workouts[idx].copyWith(
      rutinaIds: _workouts[idx].rutinaIds
          .where((id) => id != rutinaId)
          .toList(),
    );
    await _save();
    notifyListeners();
  }

  // Alterna la pertenencia de una rutina en un workout
  Future<void> toggleRutina(String workoutId, String rutinaId) async {
    final idx = _workouts.indexWhere((w) => w.id == workoutId);
    if (idx < 0) return;
    if (_workouts[idx].rutinaIds.contains(rutinaId)) {
      await removeRutina(workoutId, rutinaId);
    } else {
      await addRutina(workoutId, rutinaId);
    }
  }

  // Elimina una rutina de todos los workouts (al borrar la rutina)
  Future<void> removeRutinaEverywhere(String rutinaId) =>
      removeRutinasEverywhere([rutinaId]);

  /// Elimina varias rutinas de todos los workouts (borrado múltiple de rutinas).
  Future<void> removeRutinasEverywhere(List<String> rutinaIds) async {
    if (rutinaIds.isEmpty) return;
    final conjunto = rutinaIds.toSet();
    bool changed = false;
    for (var i = 0; i < _workouts.length; i++) {
      final restantes = _workouts[i].rutinaIds
          .where((id) => !conjunto.contains(id))
          .toList();
      if (restantes.length != _workouts[i].rutinaIds.length) {
        _workouts[i] = _workouts[i].copyWith(rutinaIds: restantes);
        changed = true;
      }
    }
    if (changed) {
      await _save();
      notifyListeners();
    }
  }

  // Vincula rutinas a workouts por nombre (para importación CSV).
  // Si el workout no existe, se crea. Devuelve cuántos workouts se crearon.
  Future<int> vincularDesdeImportacion(
    Map<String, List<String>> vinculaciones,
  ) async {
    int creados = 0;
    final stamp = DateTime.now().microsecondsSinceEpoch;
    for (final entry in vinculaciones.entries) {
      final nombre = entry.key.trim();
      if (nombre.isEmpty || entry.value.isEmpty) continue;
      final clave = normalizarNombre(nombre);
      final idx = _workouts.indexWhere(
        (w) => normalizarNombre(w.nombre) == clave,
      );
      if (idx >= 0) {
        final ids = _workouts[idx].rutinaIds.toSet()..addAll(entry.value);
        _workouts[idx] = _workouts[idx].copyWith(rutinaIds: ids.toList());
      } else {
        _workouts.add(
          Workout(
            id: 'w${stamp + creados}',
            nombre: nombre,
            rutinaIds: entry.value,
          ),
        );
        creados++;
      }
    }
    await _save();
    notifyListeners();
    return creados;
  }

  // Workouts que contienen una rutina
  List<Workout> workoutsContaining(String rutinaId) =>
      _workouts.where((w) => w.rutinaIds.contains(rutinaId)).toList();
}
