import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/workout.dart';

class WorkoutService with ChangeNotifier {
  static const String _key = 'workout_workouts';
  List<Workout> _workouts = [];

  List<Workout> get workouts => List.unmodifiable(_workouts);

  WorkoutService() {
    loadWorkouts();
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
  Future<void> removeRutinaEverywhere(String rutinaId) async {
    bool changed = false;
    for (var i = 0; i < _workouts.length; i++) {
      if (_workouts[i].rutinaIds.contains(rutinaId)) {
        _workouts[i] = _workouts[i].copyWith(
          rutinaIds: _workouts[i].rutinaIds
              .where((id) => id != rutinaId)
              .toList(),
        );
        changed = true;
      }
    }
    if (changed) {
      await _save();
      notifyListeners();
    }
  }

  // Workouts que contienen una rutina
  List<Workout> workoutsContaining(String rutinaId) =>
      _workouts.where((w) => w.rutinaIds.contains(rutinaId)).toList();
}
