import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'l10n/app_strings.dart';
import 'l10n/locale_service.dart';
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
  final appConfig = AppConfigService();
  final rutinas = RutinaService();
  final workouts = WorkoutService();
  final estadisticas = EstadisticasService();
  final todos = TodoService();
  final media = MediaControlsService();
  final imageCache = ImageCacheService();
  final localeService = LocaleService();

  // Cargar configuración y datos en paralelo para reducir el tiempo hasta el
  // primer frame, pero esperando la carga local antes de mostrar la UI para
  // evitar que una lectura lenta pise datos recién creados/importados.
  await Future.wait<void>([
    config.ready,
    appConfig.ready,
    rutinas.ready,
    workouts.ready,
    estadisticas.ready,
    todos.ready,
    localeService.ready,
  ]);

  final tts = TtsService(config: config, localeService: localeService);
  // La inicialización de TTS puede tardar en algunos dispositivos; se hace en
  // segundo plano para no bloquear el arranque.
  unawaited(tts.initialize());

  void precargarImagenes() {
    unawaited(
      imageCache.precargar(rutinas.rutinas.map((r) => r.fotoPath ?? '')),
    );
  }

  rutinas.addListener(precargarImagenes);
  // Diferir la precarga para no competir con el render inicial.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    precargarImagenes();
  });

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
        ChangeNotifierProvider.value(value: localeService),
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
    final locale = context.watch<LocaleService>().locale;
    return MaterialApp(
      title: 'Workout Yoga Stretch',
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: AppStrings.supportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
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
