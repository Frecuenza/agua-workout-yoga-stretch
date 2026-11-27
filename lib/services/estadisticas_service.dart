import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/registro_workout.dart';

/// Historial local de workouts completados y métricas mínimas de constancia.
class EstadisticasService with ChangeNotifier {
  static const String _key = 'workout_estadisticas';

  List<RegistroWorkout> _registros = [];

  List<RegistroWorkout> get registros => List.unmodifiable(_registros);

  late final Future<void> ready;

  EstadisticasService() {
    ready = _cargar();
  }

  Future<void> _cargar() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_key);
    if (data != null) {
      try {
        final lista = (jsonDecode(data) as List).cast<Map<String, dynamic>>();
        _registros = lista.map(RegistroWorkout.fromJson).toList()
          ..sort((a, b) => b.fecha.compareTo(a.fecha));
      } catch (_) {
        // Un historial corrupto no debe impedir abrir la app.
      }
    }
    notifyListeners();
  }

  Future<void> _guardar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(_registros.map((r) => r.toJson()).toList()),
    );
  }

  Future<void> registrar(RegistroWorkout registro) async {
    _registros.insert(0, registro);
    await _guardar();
    notifyListeners();
  }

  Future<void> limpiar() async {
    _registros.clear();
    await _guardar();
    notifyListeners();
  }

  int get totalWorkouts => _registros.length;

  int get totalMinutos =>
      _registros.fold<int>(0, (total, r) => total + r.duracionSegundos) ~/ 60;

  int get totalRutinas =>
      _registros.fold<int>(0, (total, r) => total + r.rutinas);

  /// Días consecutivos con al menos un workout, contando hasta hoy (o hasta
  /// ayer si hoy todavía no se entrenó).
  int get rachaActual {
    if (_registros.isEmpty) return 0;
    final dias = _registros.map((r) => _dia(r.fecha)).toSet();
    var cursor = _dia(DateTime.now());
    if (!dias.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    var racha = 0;
    while (dias.contains(cursor)) {
      racha++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return racha;
  }

  int get mejorRacha {
    final dias = _registros.map((r) => _dia(r.fecha)).toSet().toList()..sort();
    var mejor = 0;
    var actual = 0;
    DateTime? anterior;
    for (final dia in dias) {
      final horas = anterior == null ? 0 : dia.difference(anterior).inHours;
      actual = (horas >= 20 && horas <= 28) ? actual + 1 : 1;
      if (actual > mejor) mejor = actual;
      anterior = dia;
    }
    return mejor;
  }

  /// Workouts en los últimos 7 días, incluyendo hoy.
  int get estaSemana {
    final desde = _dia(DateTime.now()).subtract(const Duration(days: 6));
    return _registros.where((r) => !_dia(r.fecha).isBefore(desde)).length;
  }

  /// Conteo diario de los últimos 7 días, del más viejo al más reciente.
  List<int> conteoUltimos7Dias() {
    final hoy = _dia(DateTime.now());
    final dias = List.generate(7, (i) => hoy.subtract(Duration(days: 6 - i)));
    return dias
        .map((dia) => _registros.where((r) => _dia(r.fecha) == dia).length)
        .toList();
  }

  DateTime _dia(DateTime fecha) => DateTime(fecha.year, fecha.month, fecha.day);
}
