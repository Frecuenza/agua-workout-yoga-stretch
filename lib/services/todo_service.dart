import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/todo_item.dart';

class TodoService with ChangeNotifier {
  static const String _key = 'workout_todos';
  List<TodoItem> _items = [];

  List<TodoItem> get items => List.unmodifiable(_items);

  late final Future<void> ready;

  TodoService() {
    ready = _cargar();
  }

  Future<void> _cargar() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_key);
    if (data != null) {
      try {
        final list = (jsonDecode(data) as List).cast<Map<String, dynamic>>();
        _items = list.map(TodoItem.fromJson).toList();
      } catch (_) {
        // Un dato corrupto no debe impedir abrir la app.
      }
    }
    notifyListeners();
  }

  Future<void> _guardar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(_items.map((i) => i.toJson()).toList()),
    );
  }

  List<TodoItem> deWorkout(String workoutId) =>
      _items.where((i) => i.workoutId == workoutId).toList();

  int pendientesDeWorkout(String workoutId) =>
      _items.where((i) => i.workoutId == workoutId && !i.hecho).length;

  Future<void> agregar(TodoItem item) async {
    _items.add(item);
    await _guardar();
    notifyListeners();
  }

  Future<void> toggleHecho(String id) async {
    final idx = _items.indexWhere((i) => i.id == id);
    if (idx < 0) return;
    _items[idx] = _items[idx].copyWith(hecho: !_items[idx].hecho);
    await _guardar();
    notifyListeners();
  }

  Future<void> eliminar(String id) async {
    _items.removeWhere((i) => i.id == id);
    await _guardar();
    notifyListeners();
  }

  Future<void> eliminarDeWorkout(String workoutId) async {
    final antes = _items.length;
    _items.removeWhere((i) => i.workoutId == workoutId);
    if (_items.length == antes) return;
    await _guardar();
    notifyListeners();
  }
}
