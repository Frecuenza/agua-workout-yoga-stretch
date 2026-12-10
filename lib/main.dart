import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'services/app_config_service.dart';
import 'services/config_service.dart';
import 'services/estadisticas_service.dart';
import 'services/image_cache_service.dart';
import 'services/media_controls_service.dart';
import 'services/rutina_service.dart';
import 'services/theme_service.dart';
import 'services/todo_service.dart';
import 'services/tts_service.dart';
import 'services/wake_lock_service.dart';
import 'services/workout_service.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = ConfigService();
  await config.ready;
  final appConfig = AppConfigService();
  await appConfig.ready;
  final tts = TtsService(config: config);
  await tts.initialize();
  final media = MediaControlsService();

  // Esperar la carga local antes de mostrar la UI evita que una lectura lenta
  // de shared_preferences pise datos creados/importados justo al arrancar.
  final rutinas = RutinaService();
  await rutinas.ready;
  final workouts = WorkoutService();
  await workouts.ready;
  final estadisticas = EstadisticasService();
  await estadisticas.ready;
  final todos = TodoService();
  await todos.ready;

  // Descarga de fondo las fotos ya conocidas y las que se agreguen después
  // (por ejemplo al importar CSV), para poder verlas también sin conexión.
  final imageCache = ImageCacheService();
  void precargarImagenes() {
    unawaited(
      imageCache.precargar(rutinas.rutinas.map((r) => r.fotoPath ?? '')),
    );
  }

  precargarImagenes();
  rutinas.addListener(precargarImagenes);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: rutinas),
        ChangeNotifierProvider.value(value: workouts),
        ChangeNotifierProvider.value(value: estadisticas),
        ChangeNotifierProvider.value(value: todos),
        ChangeNotifierProvider(create: (_) => ThemeService()),
        ChangeNotifierProvider.value(value: config),
        ChangeNotifierProvider.value(value: appConfig),
        Provider<TtsService>.value(value: tts),
        Provider<WakeLockService>.value(value: MethodChannelWakeLockService()),
        Provider<MediaControlsService>.value(value: media),
        Provider<ImageCacheService>.value(value: imageCache),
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
      title: 'Frecuenza Workout',
      debugShowCheckedModeBanner: false,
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
