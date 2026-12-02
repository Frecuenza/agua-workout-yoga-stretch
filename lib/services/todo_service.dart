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

  int cantidadDeWorkout(String workoutId) =>
      _items.where((i) => i.workoutId == workoutId).length;

  /// Nombres de listas únicas, en orden de primera aparición.
  List<String> listas() {
    final vistas = <String>{};
    final resultado = <String>[];
    for (final item in _items) {
      if (vistas.add(item.lista)) resultado.add(item.lista);
    }
    return resultado;
  }

  Future<void> reorderListas(List<String> orderedNombres) async {
    final porLista = <String, List<TodoItem>>{};
    for (final item in _items) {
      porLista.putIfAbsent(item.lista, () => []).add(item);
    }
    final reordenados = <TodoItem>[];
    for (final nombre in orderedNombres) {
      final grupo = porLista.remove(nombre);
      if (grupo != null) reordenados.addAll(grupo);
    }
    for (final grupo in porLista.values) {
      reordenados.addAll(grupo);
    }
    _items = reordenados;
    await _guardar();
    notifyListeners();
  }

  List<TodoItem> deLista(String lista) =>
      _items.where((i) => i.lista == lista).toList();

  Future<void> agregar(TodoItem item) async {
    // Evitar duplicar el mismo workout en la misma lista.
    final yaExiste = _items.any(
      (i) => i.workoutId == item.workoutId && i.lista == item.lista,
    );
    if (yaExiste) return;
    _items.add(item);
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
