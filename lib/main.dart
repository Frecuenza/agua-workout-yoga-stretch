import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/rutina_service.dart';
import 'services/workout_service.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => RutinaService()),
        ChangeNotifierProvider(create: (_) => WorkoutService()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Workout App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Color(0xFF6B8E5A)),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
