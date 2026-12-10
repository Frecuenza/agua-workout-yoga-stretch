import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Órdenes que llegan desde los controles de la pantalla bloqueada.
enum MediaCommand { play, pause, next, previous }

/// Puente con el servicio de primer plano de Android que muestra la
/// notificación y la MediaSession (controles en la pantalla bloqueada).
class MediaControlsService {
  static const MethodChannel _channel = MethodChannel(
    'com.frecuenza.workout/media_controls',
  );

  final StreamController<MediaCommand> _controller =
      StreamController<MediaCommand>.broadcast();

  Stream<MediaCommand> get commands => _controller.stream;

  MediaControlsService() {
    if (!kIsWeb) {
      _channel.setMethodCallHandler(_manejarLlamadaNativa);
    }
  }

  Future<dynamic> _manejarLlamadaNativa(MethodCall llamada) async {
    switch (llamada.method) {
      case 'onPlay':
        _controller.add(MediaCommand.play);
        break;
      case 'onPause':
        _controller.add(MediaCommand.pause);
        break;
      case 'onSkipToNext':
        _controller.add(MediaCommand.next);
        break;
      case 'onSkipToPrevious':
        _controller.add(MediaCommand.previous);
        break;
    }
    return null;
  }

  Future<bool> solicitarPermiso() async {
    if (kIsWeb) return true;
    try {
      return await _channel.invokeMethod<bool>('requestPermission') ?? false;
    } on MissingPluginException {
      return true;
    }
  }

  Future<void> iniciar({
    required String titulo,
    required String subtitulo,
    required bool reproduciendo,
  }) async {
    if (kIsWeb) return;
    final permitido = await solicitarPermiso();
    if (!permitido) return;
    await _invocar('start', titulo, subtitulo, reproduciendo);
  }

  Future<void> actualizar({
    required String titulo,
    required String subtitulo,
    required bool reproduciendo,
  }) => _invocar('update', titulo, subtitulo, reproduciendo);

  Future<void> detener() async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod<void>('stop');
    } on MissingPluginException {
      // Sin servicio nativo (Web/tests).
    }
  }

  Future<void> _invocar(
    String metodo,
    String titulo,
    String subtitulo,
    bool reproduciendo,
  ) async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod<void>(metodo, {
        'title': titulo,
        'subtitle': subtitulo,
        'playing': reproduciendo,
      });
    } on MissingPluginException {
      // Sin servicio nativo (Web/tests).
    }
  }

  void dispose() {
    _controller.close();
  }
}

/// Variante sin efecto para tests o plataformas sin servicio nativo.
class NoOpMediaControlsService extends MediaControlsService {
  NoOpMediaControlsService() : super();

  @override
  Stream<MediaCommand> get commands => const Stream.empty();

  @override
  Future<bool> solicitarPermiso() async => true;

  @override
  Future<void> iniciar({
    required String titulo,
    required String subtitulo,
    required bool reproduciendo,
  }) async {}

  @override
  Future<void> actualizar({
    required String titulo,
    required String subtitulo,
    required bool reproduciendo,
  }) async {}

  @override
  Future<void> detener() async {}

  @override
  void dispose() {}
}
