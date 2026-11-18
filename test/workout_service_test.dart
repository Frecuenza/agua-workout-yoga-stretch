import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/models/workout.dart';
import 'package:yoga_app/services/workout_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('reorderWorkouts cambia el orden y persiste', () async {
    SharedPreferences.setMockInitialValues({});
    final service = WorkoutService();
    await service.addWorkout(Workout(id: 'w1', nombre: 'Uno'));
    await service.addWorkout(Workout(id: 'w2', nombre: 'Dos'));
    await service.addWorkout(Workout(id: 'w3', nombre: 'Tres'));

    await service.reorderWorkouts(['w3', 'w1', 'w2']);

    expect(service.workouts.map((w) => w.id), ['w3', 'w1', 'w2']);
    final recargado = WorkoutService();
    await recargado.loadWorkouts();
    expect(recargado.workouts.map((w) => w.id), ['w3', 'w1', 'w2']);
  });

  test('reorderWorkouts ignora ids inexistentes', () async {
    SharedPreferences.setMockInitialValues({});
    final service = WorkoutService();
    await service.addWorkout(Workout(id: 'w1', nombre: 'Uno'));
    await service.addWorkout(Workout(id: 'w2', nombre: 'Dos'));

    await service.reorderWorkouts(['w2', 'no-existe', 'w1']);

    expect(service.workouts.map((w) => w.id), ['w2', 'w1']);
  });
}
