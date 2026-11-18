import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/models/rutina.dart';
import 'package:yoga_app/models/workout.dart';
import 'package:yoga_app/services/rutina_service.dart';
import 'package:yoga_app/services/workout_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('deleteRutinas elimina varias rutinas y persiste', () async {
    SharedPreferences.setMockInitialValues({});
    final service = RutinaService();
    await service.addRutina(Rutina(id: 'r1', nombre: 'A', duracion: 10));
    await service.addRutina(Rutina(id: 'r2', nombre: 'B', duracion: 20));
    await service.addRutina(Rutina(id: 'r3', nombre: 'C', duracion: 30));

    await service.deleteRutinas(['r1', 'r3']);

    expect(service.rutinas.map((r) => r.id), ['r2']);
    final recargado = RutinaService();
    await recargado.loadRutinas();
    expect(recargado.rutinas.map((r) => r.id), ['r2']);
  });

  test(
    'removeRutinasEverywhere quita varias rutinas de todos los workouts',
    () async {
      SharedPreferences.setMockInitialValues({});
      final service = WorkoutService();
      await service.addWorkout(
        Workout(id: 'w1', nombre: 'Uno', rutinaIds: ['r1', 'r2', 'r3']),
      );
      await service.addWorkout(
        Workout(id: 'w2', nombre: 'Dos', rutinaIds: ['r2', 'r4']),
      );

      await service.removeRutinasEverywhere(['r1', 'r2']);

      expect(service.workouts[0].rutinaIds, ['r3']);
      expect(service.workouts[1].rutinaIds, ['r4']);
    },
  );
}
