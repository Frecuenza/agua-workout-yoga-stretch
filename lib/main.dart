import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/rutina_service.dart';
import 'services/workout_service.dart';
import 'services/theme_service.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => RutinaService()),
        ChangeNotifierProvider(create: (_) => WorkoutService()),
        ChangeNotifierProvider(create: (_) => ThemeService()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final modoNoche = context.watch<ThemeService>().modoNoche;
    return MaterialApp(
      title: 'Workout App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6B8E5A)),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6B8E5A),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: modoNoche ? ThemeMode.dark : ThemeMode.light,
      home: const HomeScreen(),
    );
  }
}
