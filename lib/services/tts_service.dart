import 'dart:async';
import 'dart:ui';

import 'package:flutter_tts/flutter_tts.dart';

import '../l10n/locale_service.dart';
import 'config_service.dart';

/// Lectura en voz alta usando el motor del sistema (normalmente Google TTS)
/// y el idioma seleccionado en la app (o el del sistema como fallback).
class TtsService {
  final FlutterTts _tts = FlutterTts();
  final ConfigService? _config;
  final LocaleService? _localeService;
  bool _inicializado = false;
  double _velocidadAplicada = 1.0;
  String? _idiomaAplicado;

  TtsService({ConfigService? config, LocaleService? localeService})
    : _config = config,
      _localeService = localeService {
    _config?.addListener(_onConfigCambio);
    _localeService?.addListener(_onLocaleCambio);
  }

  double get _velocidadVoz => _config?.velocidadVoz ?? 1.0;

  /// Si el usuario cambia la velocidad en Config., la aplica en caliente sin
  /// reiniciar la app ni esperar al próximo workout.
  void _onConfigCambio() {
    final nueva = _velocidadVoz;
    if (!_inicializado || nueva == _velocidadAplicada) return;
    _velocidadAplicada = nueva;
    _tts.setSpeechRate(nueva).catchError((dynamic _) {});
  }

  /// Si el usuario cambia el idioma de la app, la voz cambia en caliente.
  void _onLocaleCambio() {
    if (!_inicializado) return;
    _aplicarIdioma().catchError((dynamic _) {});
  }

  Future<void> initialize() async {
    if (_inicializado) return;
    try {
      _velocidadAplicada = _velocidadVoz;
      await _tts.setSpeechRate(_velocidadAplicada);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      await _aplicarIdioma();
      _inicializado = true;
    } catch (_) {
      // Si el motor no está disponible, la app sigue funcionando sin voz.
    }
  }

  /// Usa el idioma efectivo de la app. Si no hay LocaleService (tests viejos),
  /// cae al locale del dispositivo.
  Future<void> _aplicarIdioma() async {
    final locale = _localeService?.locale ?? PlatformDispatcher.instance.locale;
    final base = locale.languageCode.toLowerCase();
    if (base.isEmpty) return;
    final pais = locale.countryCode?.toLowerCase() ?? '';
    // Prefer the explicit TTS locale from LocaleService when available.
    final preferido = _localeService?.ttsLocale;
    var elegido = preferido ?? (pais.isNotEmpty ? '$base-$pais' : base);

    try {
      final dynamic respuesta = await _tts.getLanguages;
      final idiomas =
          (respuesta as List?)
              ?.map((e) => e.toString().replaceAll('_', '-').toLowerCase())
              .where((l) => l.isNotEmpty)
              .toList() ??
          <String>[];

      String? match(String candidate) {
        final c = candidate.toLowerCase();
        if (idiomas.contains(c)) return c;
        final variantes = idiomas.where((l) => l.startsWith('$base-')).toList();
        if (pais.isNotEmpty && idiomas.contains('$base-$pais')) {
          return '$base-$pais';
        }
        if (variantes.isNotEmpty) return variantes.first;
        if (idiomas.contains(base)) return base;
        return null;
      }

      elegido =
          match(preferido ?? '') ??
          match('$base-$pais') ??
          match(base) ??
          elegido;
    } catch (_) {
      // Si no se pueden consultar los idiomas, se usa el preferido/base.
    }

    if (_idiomaAplicado == elegido) return;
    try {
      await _tts.setLanguage(elegido);
      _idiomaAplicado = elegido;
    } catch (_) {}
  }

  Future<void> hablar({
    required String titulo,
    String? descripcion,
    required ModoLecturaVoz modo,
  }) async {
    await initialize();
    await detener();
    if (modo == ModoLecturaVoz.ninguno) return;
    try {
      // En Web las voces pueden cargarse recién tras la interacción del usuario,
      // por eso se vuelve a aplicar el idioma justo antes de hablar.
      await _aplicarIdioma();
      if (modo == ModoLecturaVoz.titulo || modo == ModoLecturaVoz.ambos) {
        await _tts.speak(titulo);
      }
      if (modo == ModoLecturaVoz.descripcion || modo == ModoLecturaVoz.ambos) {
        final texto = descripcion == null
            ? null
            : _limpiarMarkdown(descripcion);
        if (texto != null && texto.isNotEmpty) {
          await _tts.speak(texto);
        }
      }
    } catch (_) {
      // Nunca interrumpir el workout por un error del motor de voz.
    }
  }

  /// Lee el paso actual durante el ejercicio (solo el texto si es por tiempo,
  /// texto y repeticiones si es por repeticiones) y termina recién cuando la
  /// voz finalizó, para que el reproductor pueda
  /// esperar antes de arrancar el conteo. Es independiente de [hablar],
  /// usada en preparación y descansos.
  Future<void> hablarInstruccion(String texto) async {
    final mensaje = texto.trim();
    if (mensaje.isEmpty) return;
    await initialize();
    try {
      await detener();
      // En Web las voces pueden cargarse tarde: se reaplica el idioma.
      await _aplicarIdioma();
      await _tts.awaitSpeakCompletion(true);
      final habla = _tts.speak(mensaje).then((_) {}).catchError((dynamic _) {});

      // Si el motor no avisa (o la voz se cancela), no bloquear el ejercicio.
      final palabras = mensaje.split(RegExp(r'\s+')).length;
      final limite = Completer<void>();
      final timer = Timer(Duration(seconds: 5 + palabras * 2), () {
        if (!limite.isCompleted) limite.complete();
      });
      try {
        await Future.any<void>([habla, limite.future]);
      } finally {
        timer.cancel();
      }
    } catch (_) {
      // Nunca interrumpir el workout por un error del motor de voz.
    }
  }

  Future<void> detener() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  /// Quita marcadores Markdown para que no se lean en voz alta.
  String _limpiarMarkdown(String texto) {
    return texto
        .replaceAllMapped(
          RegExp(r'\[([^\]]+)\]\([^)]+\)'),
          (m) => m.group(1) ?? '',
        )
        .replaceAll(RegExp(r'`{1,3}'), '')
        .replaceAll(RegExp(r'(\*\*|__|~~|\*|_)'), '')
        .replaceAllMapped(RegExp(r'^\s*#{1,6}\s*', multiLine: true), (_) => '')
        .replaceAllMapped(RegExp(r'^\s*[-+>]\s+', multiLine: true), (_) => '')
        .replaceAllMapped(RegExp(r'^\s*\d+\.\s+', multiLine: true), (_) => '')
        .trim();
  }
}
