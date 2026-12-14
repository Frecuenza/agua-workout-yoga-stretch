import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart';

import '../models/instruccion.dart';
import '../models/progreso_workout.dart';
import '../models/registro_workout.dart';
import '../l10n/app_strings.dart';
import '../l10n/locale_service.dart';
import '../models/rutina.dart';
import '../models/workout.dart';
import '../services/beep_service.dart';
import '../services/estadisticas_service.dart';
import '../services/rutina_service.dart';
import '../services/workout_service.dart';
import '../services/config_service.dart';
import '../services/tts_service.dart';
import '../services/wake_lock_service.dart';
import '../services/media_controls_service.dart';
import '../utils/duracion_workout.dart';
import '../widgets/imagen_remota.dart';

/// Tirador superior del panel del reproductor. Se expone para poder ubicarlo
/// en tests de gestos (y saber desde dónde se permite ocultar el panel).
final GlobalKey panelHandleKey = GlobalKey(
  debugLabel: 'workout_player_panel_handle',
);

class WorkoutPlayerScreen extends StatefulWidget {
  final Workout workout;

  /// Inyectable en tests para verificar los pitidos sin reproducir audio.
  final BeepService? beeps;

  /// Inyectable en tests para verificar el wake lock sin canal nativo.
  final WakeLockService? wakeLock;

  /// Inyectable en tests para verificar los controles de la pantalla bloqueada.
  final MediaControlsService? mediaControls;

  const WorkoutPlayerScreen({
    super.key,
    required this.workout,
    this.beeps,
    this.wakeLock,
    this.mediaControls,
  });

  @override
  State<WorkoutPlayerScreen> createState() => _WorkoutPlayerScreenState();
}

class _WorkoutPlayerScreenState extends State<WorkoutPlayerScreen>
    with WidgetsBindingObserver {
  late final List<Rutina> _rutinas;
  late final WorkoutService _workoutService;
  late final TtsService _tts;
  late final BeepService _beeps;
  late final WakeLockService _wakeLock;
  late final MediaControlsService _media;
  StreamSubscription<MediaCommand>? _mediaSub;
  late final ConfigService _config;
  late final int _intervaloRepeticiones;
  late final int _segundosConteo;
  late final bool _leerInstrucciones;
  late final bool _decirRepeticiones;
  late final bool _decirSegundos;
  int _indice = 0;
  int _instruccionIndice = 0;
  int _repeticionesHechas = 0;
  int _instruccionToken = 0;
  bool _esperandoVoz = false;

  /// «Inicio» se dice una sola vez por rutina con instrucciones (al pasar a la
  /// primera), no en cada paso.
  bool _inicioRutinaDicho = false;
  bool _auto = true;
  bool _terminado = false;

  /// El panel inferior (título, descripción, Auto/Pause…) se oculta deslizando
  /// hacia abajo para dejar solo la imagen. Se restaura deslizando hacia arriba.
  bool _panelOculto = false;

  late final TextEditingController _referenciaController;
  bool _editandoReferencia = false;

  /// Solo se oculta al arrastrar hacia abajo desde la "rayita" superior del
  /// panel; arrastrar desde la imagen no esconde el panel por accidente.
  /// Se mide el recorrido del dedo, no la velocidad final.
  double _arrastre = 0;
  bool _arrastreValido = false;
  static const double _umbralArrastre = 48;

  void _iniciarArrastre(PointerDownEvent event) {
    _arrastre = 0;
    if (_panelOculto) {
      // Ya oculto: cualquier arrastre hacia arriba lo restaura.
      _arrastreValido = true;
      return;
    }
    final box = panelHandleKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) {
      _arrastreValido = false;
      return;
    }
    // Un pequeño margen hace cómodo agarrar la rayita sin ser demasiado sensible.
    final zona = (box.localToGlobal(Offset.zero) & box.size).inflate(12);
    _arrastreValido = zona.contains(event.position);
  }

  void _actualizarArrastre(PointerMoveEvent event) {
    if (!_arrastreValido) return;
    _arrastre += event.delta.dy;
    if (_arrastre >= _umbralArrastre && !_panelOculto) {
      _arrastre = 0;
      setState(() => _panelOculto = true);
    } else if (_arrastre <= -_umbralArrastre && _panelOculto) {
      _arrastre = 0;
      setState(() => _panelOculto = false);
    }
  }

  Timer? _timer;
  int? _restante;

  late int _descansoSegundos;
  bool _enDescanso = false;
  bool _preparando = false;
  int? _descansoRestante;
  Timer? _descansoTimer;
  bool _inicioConfirmado = false;

  /// Pausa explícita de la preparación / los descansos. Congela el conteo sin
  /// perder el tiempo restante (a diferencia del switch Auto/Pause).
  bool _pausado = false;

  /// Los tests y pantallas aisladas pueden no proveer el servicio; en ese caso
  /// se usa un no-op para no depender del canal nativo.
  WakeLockService _wakeLockDelContexto() {
    try {
      return context.read<WakeLockService>();
    } catch (_) {
      return const NoOpWakeLockService();
    }
  }

  MediaControlsService _mediaDelContexto() {
    try {
      return context.read<MediaControlsService>();
    } catch (_) {
      return NoOpMediaControlsService();
    }
  }

  /// Texto secundario de la notificación / MediaSession. Cambia solo al
  /// avanzar de paso, no en cada tick del cronómetro.
  String get _subtituloMedia {
    if (_terminado) return context.tr('finished');
    if (_preparando) return context.tr('preparation');
    if (_enDescanso) return context.tr('rest');
    final r = _rutinaActual;
    if (r == null) return widget.workout.nombre;
    final instruccion = _instruccionActual;
    final paso = instruccion != null
        ? '${_instruccionIndice + 1}. ${instruccion.texto}'
        : r.nombre;
    return '${_indice + 1}/${_rutinas.length} • $paso';
  }

  bool get _reproduciendoMedia => _auto && !_pausado && !_terminado;

  void _iniciarMedia() {
    unawaited(
      _media.iniciar(
        titulo: widget.workout.nombre,
        subtitulo: _subtituloMedia,
        reproduciendo: _reproduciendoMedia,
      ),
    );
  }

  void _actualizarMedia() {
    unawaited(
      _media.actualizar(
        titulo: widget.workout.nombre,
        subtitulo: _subtituloMedia,
        reproduciendo: _reproduciendoMedia,
      ),
    );
  }

  void _detenerMedia() {
    unawaited(_media.detener());
  }

  /// Devuelve `true` cuando la orden cambió realmente el estado del reproductor.
  /// Así el pitido de confirmación solo suena si hubo pausa o reanudación.
  bool _manejarComandoMedia(MediaCommand comando) {
    if (!mounted || !_inicioConfirmado || _terminado) return false;
    switch (comando) {
      case MediaCommand.play:
        if (_pausado) {
          _togglePausa();
          return true;
        }
        if (!_auto) {
          _toggleAuto(true);
          return true;
        }
        return false;
      case MediaCommand.pause:
        if (!_pausado) {
          _togglePausa();
          return true;
        }
        return false;
      case MediaCommand.next:
        if (_pausado) _togglePausa();
        _siguiente();
        return true;
      case MediaCommand.previous:
        if (_pausado) _togglePausa();
        _anterior();
        return true;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tts = context.read<TtsService>();
    _workoutService = context.read<WorkoutService>();
    _referenciaController = TextEditingController(
      text: widget.workout.descripcion ?? '',
    );
    _editandoReferencia = _referenciaController.text.trim().isEmpty;
    _beeps = widget.beeps ?? BeepService();
    _wakeLock = widget.wakeLock ?? _wakeLockDelContexto();
    _media = widget.mediaControls ?? _mediaDelContexto();
    _mediaSub = _media.commands.listen(_manejarComandoMedia);
    final service = context.read<RutinaService>();
    _rutinas = widget.workout.rutinaIds
        .map((id) => service.getRutina(id))
        .whereType<Rutina>()
        .toList();

    final config = context.read<ConfigService>();
    _config = config;
    _descansoSegundos =
        widget.workout.descansoSegundos ?? config.descansoGlobalSegundos;
    _intervaloRepeticiones = config.intervaloRepeticiones;
    _segundosConteo = config.segundosConteo;
    _leerInstrucciones = config.leerInstrucciones;
    _decirRepeticiones = config.decirRepeticiones;
    _decirSegundos = config.decirSegundos;

    final guardado = _workoutService.getProgreso(widget.workout.id);
    if (guardado != null && _progresoEsValido(guardado)) {
      // Hay avance anterior: el usuario elige entre reiniciar y continuar.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _mostrarDialogoReanudar(guardado);
      });
      return;
    }
    if (guardado != null) {
      // Progreso obsoleto (cambiaron las rutinas): se descarta.
      _workoutService.limpiarProgreso(widget.workout.id);
    }
    _comenzarDesdeCero();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _instruccionToken++;
    _timer?.cancel();
    _descansoTimer?.cancel();
    _tts.detener();
    _beeps.dispose();
    _mediaSub?.cancel();
    _referenciaController.dispose();
    _detenerMedia();
    unawaited(_wakeLock.liberar());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _guardarProgreso();
    }
  }

  Rutina? get _rutinaActual =>
      _indice < _rutinas.length ? _rutinas[_indice] : null;

  bool get _usaInstrucciones => _rutinaActual?.tieneInstrucciones ?? false;

  Instruccion? get _instruccionActual {
    final r = _rutinaActual;
    if (r == null ||
        !r.tieneInstrucciones ||
        _instruccionIndice >= r.instrucciones.length) {
      return null;
    }
    return r.instrucciones[_instruccionIndice];
  }

  bool get _puedeAuto =>
      _rutinaActual != null &&
      (_usaInstrucciones ||
          _rutinaActual!.duracion > 0 ||
          _rutinaActual!.repeticiones > 0);

  void _mostrarDialogoDescanso({required bool inicial}) {
    final controller = TextEditingController(text: '$_descansoSegundos');
    showDialog(
      context: context,
      barrierDismissible: !inicial,
      builder: (context) {
        return AlertDialog(
          title: Text(
            inicial
                ? context.tr('rest_between_routines')
                : context.tr('rest_modify_title'),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                inicial
                    ? context.tr('rest_initial_hint')
                    : context.tr('rest_next_hint'),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                autofocus: true,
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  labelText: context.tr('rest_dialog_title'),
                  suffixText: context.tr('seconds_short'),
                  border: const OutlineInputBorder(),
                ),
                onSubmitted: (_) =>
                    _confirmarDescanso(controller.text, inicial: inicial),
              ),
            ],
          ),
          actions: [
            if (!inicial)
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(context.tr('cancel')),
              ),
            FilledButton(
              onPressed: () =>
                  _confirmarDescanso(controller.text, inicial: inicial),
              child: Text(inicial ? context.tr('start') : context.tr('save')),
            ),
          ],
        );
      },
    );
  }

  void _confirmarDescanso(String texto, {required bool inicial}) {
    final valor = int.tryParse(texto.trim()) ?? _descansoSegundos;
    final segundos = valor < 0 ? 0 : valor;
    setState(() {
      _descansoSegundos = segundos;
      if (inicial) _inicioConfirmado = true;
    });
    context.read<WorkoutService>().setDescanso(widget.workout.id, segundos);
    Navigator.pop(context);
    if (inicial) _iniciarPreparacion();
  }

  /// Arranca (o reinicia) el workout desde el primer paso. Si el workout aún
  /// no tiene descanso propio, se pregunta una sola vez antes de empezar.
  void _comenzarDesdeCero() {
    _timer?.cancel();
    _descansoTimer?.cancel();
    _tts.detener();
    setState(() {
      _indice = 0;
      _instruccionIndice = 0;
      _repeticionesHechas = 0;
      _restante = null;
      _enDescanso = false;
      _preparando = false;
      _descansoRestante = null;
      _pausado = false;
      _terminado = false;
      _esperandoVoz = false;
      _inicioRutinaDicho = false;
      _inicioConfirmado = false;
    });
    unawaited(_wakeLock.adquirir());
    _iniciarMedia();
    _workoutService.limpiarProgreso(widget.workout.id);

    if (_rutinas.isEmpty || widget.workout.descansoSegundos != null) {
      setState(() => _inicioConfirmado = true);
      _iniciarPreparacion();
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _mostrarDialogoDescanso(inicial: true);
    });
  }

  /// El progreso guardado solo se reutiliza si sigue correspondiendo a este
  /// workout (mismas rutinas y mismo orden).
  bool _progresoEsValido(ProgresoWorkout p) {
    if (_rutinas.isEmpty ||
        p.rutinaIds.length != widget.workout.rutinaIds.length) {
      return false;
    }
    for (var i = 0; i < _rutinas.length; i++) {
      if (p.rutinaIds[i] != widget.workout.rutinaIds[i]) return false;
    }
    if (p.indice < 0 || p.indice >= _rutinas.length) return false;
    final r = _rutinas[p.indice];
    if (r.tieneInstrucciones) {
      if (p.instruccionIndice < 0 ||
          p.instruccionIndice >= r.instrucciones.length) {
        return false;
      }
    } else if (p.instruccionIndice != 0) {
      return false;
    }
    if (p.repeticionesHechas < 0) return false;
    if (p.enDescanso) {
      if (p.descansoRestante == null ||
          p.descansoRestante! < 0 ||
          p.descansoRestante! > _descansoSegundos) {
        return false;
      }
      if (!p.preparando && p.indice >= _rutinas.length - 1) return false;
    }
    return true;
  }

  void _mostrarDialogoReanudar(ProgresoWorkout progreso) {
    final detalle = progreso.enDescanso
        ? (progreso.preparando ? context.tr('preparation') : context.tr('rest'))
        : '${progreso.indice + 1} de ${_rutinas.length}';
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: Text(context.tr('workout_unfinished')),
          content: Text(
            context.tr(
              'resume_workout_prompt',
              params: {'name': widget.workout.nombre, 'detail': detalle},
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _comenzarDesdeCero();
              },
              child: Text(context.tr('restart_workout')),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                _restaurarProgreso(progreso);
              },
              child: Text(context.tr('continue_where_left_off')),
            ),
          ],
        );
      },
    );
  }

  void _restaurarProgreso(ProgresoWorkout p) {
    _timer?.cancel();
    _descansoTimer?.cancel();
    _tts.detener();
    setState(() {
      _inicioConfirmado = true;
      _indice = p.indice;
      _instruccionIndice = p.instruccionIndice;
      _repeticionesHechas = p.repeticionesHechas;
      _restante = p.restante;
      _enDescanso = p.enDescanso;
      _preparando = p.preparando;
      _descansoRestante = p.descansoRestante;
      _pausado = p.pausado;
      _auto = p.auto;
      _terminado = false;
      _esperandoVoz = false;
      // Si se continúa en el primer paso, se dice «Inicio»; si ya venía a mitad
      // de la rutina, no se repite.
      _inicioRutinaDicho = p.instruccionIndice > 0;
    });
    unawaited(_wakeLock.adquirir());
    _iniciarMedia();
    _reanudarPasoActual();
  }

  /// Sigue el paso guardado con el tiempo/repeticiones que faltaban, sin
  /// releer la instrucción (salvo que se hubiera quedado esperando la voz).
  void _reanudarPasoActual() {
    final r = _rutinaActual;
    if (r == null) {
      _siguiente();
      return;
    }
    if (_enDescanso) {
      if (!_pausado) _iniciarDescansoTimer(avisarAlIniciar: false);
      return;
    }
    if (_pausado) return;

    final restante = _restante;
    final instruccion = _instruccionActual;
    if (instruccion != null) {
      if (restante != null && restante > 0) {
        if (instruccion.porTiempo) {
          _configurarTiempo(
            instruccion.duracionSegundos,
            onFin: _siguienteInstruccion,
            restante: restante,
            avisarAlIniciar: false,
          );
        } else {
          _configurarRepeticiones(
            instruccion.repeticiones,
            onFin: _siguienteInstruccion,
            restante: restante,
            hechas: _repeticionesHechas,
          );
        }
        return;
      }
      _configurarInstruccion(instruccion);
      return;
    }
    if (r.duracion > 0) {
      _configurarTiempo(
        r.duracion,
        onFin: _siguiente,
        restante: restante,
        avisarAlIniciar: false,
      );
    } else if (r.repeticiones > 0) {
      _configurarRepeticiones(
        r.repeticiones,
        onFin: _siguiente,
        restante: restante,
        hechas: _repeticionesHechas,
      );
    }
  }

  /// Solo vale la pena ofrecer "continuar" si el workout ya avanzó desde que
  /// se inició (no si se salió antes de que corra el primer conteo).
  bool get _hayAvance {
    if (!_inicioConfirmado || _terminado) return false;
    if (_indice > 0 || _instruccionIndice > 0 || _repeticionesHechas > 0) {
      return true;
    }
    if (_enDescanso) {
      return !_preparando ||
          (_descansoRestante != null && _descansoRestante! < _descansoSegundos);
    }
    final restante = _restante;
    if (restante == null) return false;
    final instruccion = _instruccionActual;
    if (instruccion != null) {
      return instruccion.porTiempo
          ? restante < instruccion.duracionSegundos
          : restante < _intervaloRepeticiones;
    }
    final r = _rutinaActual;
    if (r == null) return false;
    if (r.duracion > 0) return restante < r.duracion;
    if (r.repeticiones > 0) return restante < _intervaloRepeticiones;
    return false;
  }

  Future<void> _guardarReferencia() async {
    final texto = _referenciaController.text.trim();
    final actual = _workoutService.workouts
        .where((w) => w.id == widget.workout.id)
        .map((w) => w.descripcion?.trim() ?? '')
        .firstOrNull;
    final actualTexto = actual ?? widget.workout.descripcion?.trim() ?? '';
    if (texto == actualTexto) {
      if (_editandoReferencia && mounted) {
        setState(() => _editandoReferencia = false);
      }
      return;
    }
    final base =
        _workoutService.workouts
            .where((w) => w.id == widget.workout.id)
            .firstOrNull ??
        widget.workout;
    await _workoutService.updateWorkout(
      base.copyWith(descripcion: texto.isEmpty ? null : texto),
    );
    if (mounted) setState(() => _editandoReferencia = false);
  }

  Future<void> _guardarProgreso() async {
    if (!mounted || !_hayAvance) return;
    await _workoutService.guardarProgreso(
      ProgresoWorkout(
        workoutId: widget.workout.id,
        rutinaIds: widget.workout.rutinaIds,
        indice: _indice,
        instruccionIndice: _instruccionIndice,
        repeticionesHechas: _repeticionesHechas,
        restante: _restante,
        enDescanso: _enDescanso,
        preparando: _preparando,
        descansoRestante: _descansoRestante,
        pausado: _pausado,
        auto: _auto,
      ),
    );
  }

  Future<void> _confirmarSalida() async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(context.tr('exit_workout_title')),
          content: Text(context.tr('exit_workout_confirm')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.tr('cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.tr('exit')),
            ),
          ],
        );
      },
    );
    if (confirmado != true || !mounted) return;
    _timer?.cancel();
    _descansoTimer?.cancel();
    _tts.detener();
    await _wakeLock.liberar();
    _detenerMedia();
    await _guardarProgreso();
    if (mounted) Navigator.of(context).pop();
  }

  void _togglePausa() {
    setState(() => _pausado = !_pausado);
    if (_pausado) {
      _tts.detener();
      _timer?.cancel();
      _descansoTimer?.cancel();
      _timer = null;
      _descansoTimer = null;
      unawaited(_wakeLock.liberar());
      _actualizarMedia();
      return;
    }
    unawaited(_wakeLock.adquirir());
    _actualizarMedia();
    if (_enDescanso) {
      _iniciarDescansoTimer(avisarAlIniciar: false);
    } else {
      _reanudarPasoActual();
    }
  }

  void _iniciarPreparacion() {
    if (_rutinas.isEmpty || _descansoSegundos <= 0) {
      _configurarTimer();
      return;
    }
    setState(() => _preparando = true);
    _iniciarDescanso();
  }

  void _configurarTimer({bool reiniciar = false}) {
    _timer?.cancel();
    _timer = null;
    if (!_inicioConfirmado || _enDescanso || _pausado) return;
    if (_rutinas.isEmpty || _indice >= _rutinas.length) return;
    if (reiniciar) {
      _instruccionIndice = 0;
      _repeticionesHechas = 0;
    }
    final r = _rutinas[_indice];
    if (r.tieneInstrucciones) {
      if (_instruccionIndice >= r.instrucciones.length) {
        _instruccionIndice = r.instrucciones.length - 1;
      }
      _configurarInstruccion(r.instrucciones[_instruccionIndice]);
      return;
    }
    _restante = null;
    if (!_auto) return;
    if (r.duracion > 0) {
      _configurarTiempo(r.duracion, onFin: _siguiente);
    } else if (r.repeticiones > 0) {
      _configurarRepeticiones(r.repeticiones, onFin: _siguiente);
    }
  }

  /// Sonido sutil de cada segundo del aviso (3, 2 y 1). El tono claro queda
  /// reservado para el 0, que marca el final del paso o del descanso.
  void _avisoConteo(int segundos) {
    if (segundos >= 1) _beeps.aviso();
  }

  /// Cuenta regresiva compartida por instrucciones de tiempo y rutinas con
  /// duración. El aviso y el conteo grande usan [_segundosConteo].
  void _configurarTiempo(
    int segundos, {
    required VoidCallback onFin,
    int? restante,
    bool avisarAlIniciar = true,
  }) {
    _timer?.cancel();
    _timer = null;
    if (!_auto) {
      _restante = null;
      return;
    }
    final inicio = restante == null || restante <= 0
        ? segundos
        : (restante > segundos ? segundos : restante);
    setState(() => _restante = inicio);
    if (avisarAlIniciar && inicio <= _segundosConteo) _avisoConteo(inicio);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _restante == null) return;
      if (_restante! <= 1) {
        _timer?.cancel();
        setState(() => _restante = 0);
        _beeps.fin();
        _timer = Timer(const Duration(milliseconds: 700), () {
          if (mounted) onFin();
        });
      } else {
        final nuevo = _restante! - 1;
        setState(() => _restante = nuevo);
        if (nuevo <= _segundosConteo) _avisoConteo(nuevo);
      }
    });
  }

  /// Avance de repeticiones compartido por instrucciones y rutinas configuradas
  /// por repeticiones. Cada repetición se cuenta y suena cuando el conteo
  /// regresivo **llega a 0**, al final de cada intervalo (incluida la primera).
  /// La última usa el pitido final. El aviso de "segundos de conteo" no aplica
  /// acá para no superponer sonidos.
  void _configurarRepeticiones(
    int total, {
    required VoidCallback onFin,
    int? restante,
    int? hechas,
  }) {
    _timer?.cancel();
    _timer = null;
    if (!_auto) {
      _restante = null;
      return;
    }
    if (hechas != null) _repeticionesHechas = hechas;
    setState(() {
      _restante = restante == null || restante <= 0
          ? _intervaloRepeticiones
          : (restante > _intervaloRepeticiones
                ? _intervaloRepeticiones
                : restante);
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _restante == null || _repeticionesHechas >= total) return;
      if (_restante! <= 1) {
        // El conteo terminó en 0: se suma y suena una repetición.
        final hechas = _repeticionesHechas + 1;
        if (hechas >= total) {
          _timer?.cancel();
          setState(() {
            _repeticionesHechas = hechas;
            _restante = 0;
          });
          _beeps.fin();
          _timer = Timer(const Duration(milliseconds: 700), () {
            if (mounted) onFin();
          });
        } else {
          setState(() {
            _repeticionesHechas = hechas;
            _restante = _intervaloRepeticiones;
          });
          _beeps.repeticion();
        }
      } else {
        setState(() => _restante = _restante! - 1);
      }
    });
  }

  /// Texto leído para el paso actual. La cantidad de segundos o de
  /// repeticiones se agrega solo si el usuario la activó en Config.; por
  /// defecto se lee únicamente el texto del paso.
  String _textoInstruccion(Instruccion instruccion) {
    final texto = instruccion.texto;
    if (instruccion.porTiempo) {
      if (!_decirSegundos) return texto;
      final segundos = instruccion.duracionSegundos;
      return context.tr(
        segundos == 1 ? 'tts_second_singular' : 'tts_seconds',
        params: {'text': texto, 'n': '$segundos'},
      );
    }
    if (!_decirRepeticiones) return texto;
    final repeticiones = instruccion.repeticiones;
    return context.tr(
      repeticiones == 1 ? 'tts_repetition_singular' : 'tts_repetitions',
      params: {'text': texto, 'n': '$repeticiones'},
    );
  }

  /// Prepara un paso. Si la lectura está activa, el conteo no arranca hasta
  /// que la voz terminó (o hasta que el motor de voz dio por finalizado).
  void _configurarInstruccion(Instruccion instruccion) {
    final token = ++_instruccionToken;
    _timer?.cancel();
    _timer = null;
    _repeticionesHechas = 0;

    void iniciarConteo() {
      // Si el usuario avanzó mientras hablaba, este paso ya no es el actual.
      if (!mounted || token != _instruccionToken || _pausado) return;
      setState(() => _esperandoVoz = false);
      if (instruccion.porTiempo) {
        _configurarTiempo(
          instruccion.duracionSegundos,
          onFin: _siguienteInstruccion,
        );
      } else {
        _configurarRepeticiones(
          instruccion.repeticiones,
          onFin: _siguienteInstruccion,
        );
      }
    }

    if (!_leerInstrucciones) {
      iniciarConteo();
      return;
    }
    setState(() {
      _esperandoVoz = true;
      _restante = null;
    });
    // Solo el primer paso de cada rutina anuncia «Inicio». Se marca antes de
    // hablar para que un avance rápido del usuario no lo repita.
    final decirInicio = _instruccionIndice == 0 && !_inicioRutinaDicho;
    if (decirInicio) _inicioRutinaDicho = true;
    final texto = decirInicio
        ? context.tr(
            'tts_start',
            params: {'name': _textoInstruccion(instruccion)},
          )
        : _textoInstruccion(instruccion);
    unawaited(_tts.hablarInstruccion(texto).then((_) => iniciarConteo()));
  }

  void _siguienteInstruccion() {
    _timer?.cancel();
    _timer = null;
    final r = _rutinaActual;
    if (r == null || !r.tieneInstrucciones) {
      _siguiente();
      return;
    }
    if (_instruccionIndice < r.instrucciones.length - 1) {
      setState(() => _instruccionIndice++);
      _actualizarMedia();
      _configurarInstruccion(r.instrucciones[_instruccionIndice]);
    } else {
      _siguiente();
    }
  }

  void _siguiente() {
    if (_terminado || !mounted) return;
    _instruccionToken++;
    _esperandoVoz = false;
    _timer?.cancel();
    _restante = null;
    // Durante la preparación o un descanso, "Siguiente" debe saltar ese
    // descanso y entrar en la rutina, no reiniciar el descanso.
    if (_enDescanso) {
      _avanzar();
      return;
    }
    if (_usaInstrucciones &&
        _instruccionIndice < _rutinaActual!.instrucciones.length - 1) {
      _siguienteInstruccion();
      return;
    }
    if (_indice < _rutinas.length - 1) {
      if (_descansoSegundos > 0) {
        _iniciarDescanso();
      } else {
        _avanzar();
      }
    } else {
      _tts.detener();
      unawaited(_wakeLock.liberar());
      _detenerMedia();
      _workoutService.limpiarProgreso(widget.workout.id);
      unawaited(
        context.read<EstadisticasService>().registrar(
          RegistroWorkout(
            workoutId: widget.workout.id,
            nombre: widget.workout.nombre,
            fecha: DateTime.now(),
            duracionSegundos: segundosTotalesWorkout(
              widget.workout,
              rutinas: _rutinas,
              descansoSegundos: _descansoSegundos,
              intervaloRepeticiones: _intervaloRepeticiones,
            ),
            rutinas: _rutinas.length,
          ),
        ),
      );
      // Un único sonido de cierre para todo el workout, distinto del tono
      // suave que marca el final de cada rutina o repetición.
      _beeps.workoutCompletado();
      setState(() => _terminado = true);
    }
  }

  void _iniciarDescanso() {
    _descansoTimer?.cancel();
    setState(() {
      _enDescanso = true;
      _pausado = false;
      _descansoRestante = _descansoSegundos;
    });
    _actualizarMedia();
    _leerEnVozAlta();
    _iniciarDescansoTimer(avisarAlIniciar: true);
  }

  /// Timer de preparación/descanso. Se separa del inicio para poder reanudarlo
  /// desde el tiempo restante después de una pausa (o al continuar un workout).
  void _iniciarDescansoTimer({required bool avisarAlIniciar}) {
    _descansoTimer?.cancel();
    if (_pausado || _descansoRestante == null) return;
    if (avisarAlIniciar && _descansoRestante! <= _segundosConteo) {
      _avisoConteo(_descansoRestante!);
    }
    _descansoTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _descansoRestante == null) return;
      if (_descansoRestante! <= 1) {
        _descansoTimer?.cancel();
        setState(() => _descansoRestante = 0);
        _beeps.fin();
        _descansoTimer = Timer(const Duration(milliseconds: 700), () {
          if (mounted) _avanzar();
        });
      } else {
        final nuevo = _descansoRestante! - 1;
        setState(() => _descansoRestante = nuevo);
        if (nuevo <= _segundosConteo) _avisoConteo(nuevo);
      }
    });
  }

  void _leerEnVozAlta() {
    if (_rutinas.isEmpty) return;
    final objetivo = _preparando ? _rutinas[0] : _rutinas[_indice + 1];
    final config = context.read<ConfigService>();
    _tts.hablar(
      titulo: objetivo.nombre,
      descripcion: objetivo.description,
      modo: config.modoLecturaVoz,
    );
  }

  void _avanzar() {
    final eraPreparacion = _preparando;
    _tts.detener();
    _descansoTimer?.cancel();
    _descansoTimer = null;
    setState(() {
      _enDescanso = false;
      _preparando = false;
      _pausado = false;
      _descansoRestante = null;
      if (!eraPreparacion) {
        _indice++;
        _instruccionIndice = 0;
        _repeticionesHechas = 0;
        _inicioRutinaDicho = false;
      }
    });
    _actualizarMedia();
    _configurarTimer();
  }

  /// Vuelve al descanso que precedía a la rutina actual. Si es la primera,
  /// vuelve a la preparación. Así "Anterior" también funciona desde el primer
  /// paso de una rutina, en vez de detenerse ahí.
  void _volverAlDescansoAnterior() {
    final eraPrimeraRutina = _indice == 0;
    _timer?.cancel();
    _tts.detener();
    _descansoTimer?.cancel();
    _descansoTimer = null;
    setState(() {
      _instruccionIndice = 0;
      _repeticionesHechas = 0;
      _restante = null;
      _pausado = false;
      _inicioRutinaDicho = false;
      if (!eraPrimeraRutina) {
        _indice--;
        _preparando = false;
      }
    });
    if (eraPrimeraRutina) {
      _iniciarPreparacion();
    } else {
      _iniciarDescanso();
    }
  }

  void _anterior() {
    if (_enDescanso) {
      if (_preparando) return;
      _tts.detener();
      _descansoTimer?.cancel();
      _descansoTimer = null;
      setState(() {
        _enDescanso = false;
        _pausado = false;
        _descansoRestante = null;
        _instruccionIndice = 0;
        _repeticionesHechas = 0;
        _inicioRutinaDicho = false;
      });
      _actualizarMedia();
      _configurarTimer();
      return;
    }
    if (_usaInstrucciones && _instruccionIndice > 0) {
      _timer?.cancel();
      setState(() => _instruccionIndice--);
      _actualizarMedia();
      _configurarInstruccion(_rutinaActual!.instrucciones[_instruccionIndice]);
      return;
    }
    if (_descansoSegundos > 0) {
      _volverAlDescansoAnterior();
      return;
    }
    if (_indice > 0) {
      _indice--;
      _instruccionIndice = 0;
      _repeticionesHechas = 0;
      _inicioRutinaDicho = false;
      _configurarTimer();
      _actualizarMedia();
      setState(() {});
    }
  }

  void _toggleAuto(bool value) {
    _auto = value;
    _configurarTimer();
    _actualizarMedia();
    setState(() {});
  }

  String _formatear(int seg) {
    final m = seg ~/ 60;
    final s = seg % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    // El botón de atrás del sistema también pasa por la confirmación de salida.
    return PopScope(
      canPop: _rutinas.isEmpty || _terminado || !_inicioConfirmado,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          if (_terminado) unawaited(_guardarReferencia());
          return;
        }
        _confirmarSalida();
      },
      child: _construir(),
    );
  }

  Widget _construir() {
    if (_rutinas.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.workout.nombre),
          backgroundColor: const Color(0xFF6B8E5A),
          foregroundColor: Colors.white,
        ),
        body: Center(child: Text(context.tr('this_workout_no_routines'))),
      );
    }

    if (!_inicioConfirmado) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircularProgressIndicator(color: Color(0xFF6B8E5A)),
                const SizedBox(height: 24),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    context.tr('exit'),
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_terminado) {
      final referenciaVacia = _referenciaController.text.trim().isEmpty;
      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const SizedBox(height: 24),
                const Icon(
                  Icons.check_circle,
                  size: 96,
                  color: Color(0xFF6B8E5A),
                ),
                const SizedBox(height: 16),
                Text(
                  context.tr('workout_done'),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  widget.workout.nombre,
                  style: const TextStyle(color: Colors.white70, fontSize: 18),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            context.tr('reference'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          if (_editandoReferencia)
                            IconButton(
                              onPressed: _guardarReferencia,
                              icon: const Icon(Icons.check, size: 20),
                              tooltip: context.tr('save'),
                              color: const Color(0xFF6B8E5A),
                            )
                          else
                            TextButton.icon(
                              onPressed: () =>
                                  setState(() => _editandoReferencia = true),
                              icon: const Icon(
                                Icons.edit,
                                size: 16,
                                color: Colors.white70,
                              ),
                              label: Text(
                                context.tr('edit'),
                                style: const TextStyle(color: Colors.white70),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (_editandoReferencia)
                        TextField(
                          controller: _referenciaController,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: context.tr('next_session_hint'),
                            hintStyle: TextStyle(color: Colors.white38),
                          ),
                          maxLines: null,
                          minLines: 3,
                        )
                      else
                        GestureDetector(
                          onTap: () =>
                              setState(() => _editandoReferencia = true),
                          child: SizedBox(
                            width: double.infinity,
                            child: referenciaVacia
                                ? Text(
                                    context.tr('no_reference_next_hint'),
                                    style: TextStyle(color: Colors.white54),
                                  )
                                : MarkdownBody(
                                    data: _referenciaController.text,
                                    styleSheet: MarkdownStyleSheet(
                                      p: const TextStyle(color: Colors.white),
                                      strong: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      em: const TextStyle(color: Colors.white),
                                      h1: const TextStyle(color: Colors.white),
                                      h2: const TextStyle(color: Colors.white),
                                      h3: const TextStyle(color: Colors.white),
                                      listBullet: const TextStyle(
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        _guardarReferencia();
                        _comenzarDesdeCero();
                      },
                      icon: const Icon(Icons.replay),
                      label: Text(context.tr('repeat')),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    FilledButton.icon(
                      onPressed: () {
                        _guardarReferencia();
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.close),
                      label: Text(context.tr('exit')),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF6B8E5A),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_enDescanso) {
      final siguiente = _preparando ? _rutinas[0] : _rutinas[_indice + 1];
      final tieneImagen =
          siguiente.fotoPath != null && siguiente.fotoPath!.isNotEmpty;
      final size = MediaQuery.of(context).size;

      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          tooltip: context.tr('exit'),
                          onPressed: _confirmarSalida,
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.self_improvement,
                          size: 28,
                          color: Color(0xFF6B8E5A),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _preparando
                              ? context.tr('preparation')
                              : context.tr('rest'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          _formatear(_descansoRestante ?? 0),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: size.width - 48,
                            maxHeight: size.height * 0.38,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: tieneImagen
                                ? ImagenRemota(
                                    url: siguiente.fotoPath!,
                                    fit: BoxFit.contain,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            const Icon(
                                              Icons.broken_image,
                                              size: 100,
                                              color: Colors.white38,
                                            ),
                                  )
                                : const Icon(
                                    Icons.fitness_center,
                                    size: 140,
                                    color: Colors.white24,
                                  ),
                          ),
                        ),
                      ),
                    ),
                    Text(
                      _preparando
                          ? context.tr('first_exercise')
                          : context.tr('next').toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      siguiente.nombre,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (siguiente.description != null &&
                        siguiente.description!.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 110),
                        child: SingleChildScrollView(
                          child: MarkdownBody(
                            data: siguiente.description!,
                            styleSheet: MarkdownStyleSheet(
                              p: const TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                              h1: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                              h2: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                              ),
                              h3: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                              strong: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                              listBullet: const TextStyle(
                                color: Colors.white70,
                              ),
                              a: const TextStyle(color: Color(0xFFA8D08D)),
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        FilledButton.icon(
                          onPressed: _togglePausa,
                          icon: Icon(_pausado ? Icons.play_arrow : Icons.pause),
                          label: Text(
                            _pausado
                                ? context.tr('resume')
                                : context.tr('pause'),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF8B7355),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 14,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        FilledButton.icon(
                          onPressed: _avanzar,
                          icon: const Icon(Icons.skip_next),
                          label: Text(
                            _preparando
                                ? context.tr('begin')
                                : context.tr('skip_rest'),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF6B8E5A),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (!_preparando) ...[
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: _anterior,
                        icon: const Icon(Icons.arrow_back),
                        label: Text(context.tr('back_to_previous_routine')),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white70,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              // El número grande es solo decorativo: IgnorePointer deja pasar
              // los toques a Pausar/Reanudar. Si está en pausa se oculta, para
              // que no quede un número congelado tapando los controles al
              // volver a la app.
              if (!_pausado &&
                  _descansoRestante != null &&
                  _descansoRestante! <= _segundosConteo)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(
                      color: Colors.black54,
                      alignment: Alignment.center,
                      child: Text(
                        '${_descansoRestante}',
                        style: TextStyle(
                          color: _descansoRestante == 0
                              ? Colors.redAccent
                              : Colors.white,
                          fontSize: 140,
                          fontWeight: FontWeight.bold,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    final r = _rutinas[_indice];
    final instruccion = _instruccionActual;
    final imagen = r.fotoPath != null && r.fotoPath!.isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _iniciarArrastre,
          onPointerMove: _actualizarArrastre,
          child: Column(
            children: [
              if (!_panelOculto)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        tooltip: context.tr('exit'),
                        onPressed: _confirmarSalida,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.workout.nombre,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              context.tr(
                                'of_total',
                                params: {
                                  'current': '${_indice + 1}',
                                  'total': '${_rutinas.length}',
                                },
                              ),
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _panelOculto
                          ? () => setState(() => _panelOculto = false)
                          : null,
                      child: imagen
                          ? ImagenRemota(
                              url: r.fotoPath!,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Center(
                                    child: Icon(
                                      Icons.broken_image,
                                      size: 120,
                                      color: Colors.white38,
                                    ),
                                  ),
                            )
                          : const Center(
                              child: Icon(
                                Icons.fitness_center,
                                size: 160,
                                color: Colors.white24,
                              ),
                            ),
                    ),
                    if (_restante != null)
                      Positioned(
                        top: 16,
                        right: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF6B8E5A),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _formatear(_restante!),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ),
                    if (!_pausado &&
                        (instruccion == null
                            ? r.duracion > 0
                            : instruccion.porTiempo) &&
                        _restante != null &&
                        _restante! <= _segundosConteo)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: Container(
                            color: Colors.black54,
                            alignment: Alignment.center,
                            child: Text(
                              '$_restante',
                              style: TextStyle(
                                color: _restante == 0
                                    ? Colors.redAccent
                                    : Colors.white,
                                fontSize: 140,
                                fontWeight: FontWeight.bold,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (_panelOculto)
                      Positioned(
                        bottom: 12,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: GestureDetector(
                            onTap: () => setState(() => _panelOculto = false),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Icon(
                                Icons.keyboard_arrow_up,
                                color: Colors.white70,
                                size: 32,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeInOut,
                clipBehavior: Clip.hardEdge,
                child: _panelOculto
                    ? const SizedBox(width: double.infinity, height: 0)
                    : GestureDetector(
                        child: Container(
                          width: double.infinity,
                          constraints: BoxConstraints(
                            maxHeight:
                                MediaQuery.of(context).size.height * 0.45,
                          ),
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                          decoration: const BoxDecoration(
                            color: Color(0xFF1E1E1E),
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(20),
                            ),
                          ),
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Center(
                                  child: Semantics(
                                    label: context.tr('hide_panel'),
                                    child: GestureDetector(
                                      key: panelHandleKey,
                                      child: Container(
                                        width: 48,
                                        height: 20,
                                        alignment: Alignment.center,
                                        child: Container(
                                          width: 44,
                                          height: 4,
                                          decoration: BoxDecoration(
                                            color: Colors.white38,
                                            borderRadius: BorderRadius.circular(
                                              2,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  r.nombre,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                if (instruccion != null) ...[
                                  Wrap(
                                    spacing: 8,
                                    children: [
                                      Chip(
                                        label: Text(
                                          context.tr(
                                            'instruction_step_of',
                                            params: {
                                              'current':
                                                  '${_instruccionIndice + 1}',
                                              'total':
                                                  '${r.instrucciones.length}',
                                            },
                                          ),
                                        ),
                                        backgroundColor: const Color(
                                          0xFF6B8E5A,
                                        ),
                                        labelStyle: const TextStyle(
                                          color: Colors.white,
                                        ),
                                      ),
                                      if (_esperandoVoz)
                                        Chip(
                                          label: Text(context.tr('listening')),
                                          backgroundColor: Color(0xFF8B7355),
                                          labelStyle: TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                      if (instruccion.porTiempo)
                                        Chip(
                                          label: Text(
                                            context.tr(
                                              'seconds_chip',
                                              params: {
                                                'n':
                                                    '${instruccion.duracionSegundos}',
                                              },
                                            ),
                                          ),
                                          backgroundColor: const Color(
                                            0xFF8B7355,
                                          ),
                                          labelStyle: const TextStyle(
                                            color: Colors.white,
                                          ),
                                        )
                                      else
                                        Chip(
                                          label: Text(
                                            context.tr(
                                              'repetition_count',
                                              params: {
                                                'current':
                                                    '$_repeticionesHechas',
                                                'total':
                                                    '${instruccion.repeticiones}',
                                              },
                                            ),
                                          ),
                                          backgroundColor: const Color(
                                            0xFF8B7355,
                                          ),
                                          labelStyle: const TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    instruccion.texto,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ] else ...[
                                  Wrap(
                                    spacing: 8,
                                    children: [
                                      if (r.duracion > 0)
                                        Chip(
                                          label: Text(
                                            context.tr(
                                              'seconds_chip',
                                              params: {'n': '${r.duracion}'},
                                            ),
                                          ),
                                          backgroundColor: const Color(
                                            0xFF6B8E5A,
                                          ),
                                          labelStyle: const TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                      if (r.repeticiones > 0) ...[
                                        Chip(
                                          label: Text(
                                            context.tr(
                                              'repetition_count',
                                              params: {
                                                'current':
                                                    '$_repeticionesHechas',
                                                'total': '${r.repeticiones}',
                                              },
                                            ),
                                          ),
                                          backgroundColor: const Color(
                                            0xFF8B7355,
                                          ),
                                          labelStyle: const TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                        Chip(
                                          label: Text(
                                            context.tr(
                                              'every_seconds',
                                              params: {
                                                'n': '$_intervaloRepeticiones',
                                              },
                                            ),
                                          ),
                                          backgroundColor: const Color(
                                            0xFF8B7355,
                                          ),
                                          labelStyle: const TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  if (r.description != null &&
                                      r.description!.trim().isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    MarkdownBody(
                                      data: r.description!,
                                      styleSheet: MarkdownStyleSheet(
                                        p: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 15,
                                        ),
                                        h1: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 20,
                                        ),
                                        h2: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                        ),
                                        h3: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                        ),
                                        strong: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        listBullet: const TextStyle(
                                          color: Colors.white70,
                                        ),
                                        a: const TextStyle(
                                          color: Color(0xFFA8D08D),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    if (_indice > 0 ||
                                        (instruccion != null &&
                                            _instruccionIndice > 0) ||
                                        _descansoSegundos > 0)
                                      IconButton(
                                        icon: const Icon(
                                          Icons.skip_previous,
                                          color: Colors.white,
                                        ),
                                        tooltip: context.tr('previous'),
                                        onPressed: _anterior,
                                      ),
                                    Expanded(
                                      child: FilledButton.icon(
                                        onPressed: _siguiente,
                                        icon: const Icon(Icons.skip_next),
                                        label: Text(
                                          _indice == _rutinas.length - 1 &&
                                                  (instruccion == null ||
                                                      _instruccionIndice ==
                                                          r
                                                                  .instrucciones
                                                                  .length -
                                                              1)
                                              ? context.tr('finish')
                                              : context.tr('next'),
                                        ),
                                        style: FilledButton.styleFrom(
                                          backgroundColor: const Color(
                                            0xFF6B8E5A,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 14,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.timer,
                                      color: Colors.white60,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      context.tr('auto_pause'),
                                      style: const TextStyle(
                                        color: Colors.white70,
                                      ),
                                    ),
                                    const Spacer(),
                                    if (!_puedeAuto)
                                      Text(
                                        context.tr('only_with_duration'),
                                        style: TextStyle(
                                          color: Colors.white38,
                                          fontSize: 12,
                                        ),
                                      ),
                                    Switch(
                                      value: _auto && _puedeAuto,
                                      onChanged: _puedeAuto
                                          ? _toggleAuto
                                          : null,
                                      activeThumbColor: const Color(0xFF6B8E5A),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.self_improvement,
                                      color: Colors.white60,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      context.tr(
                                        'rest_value',
                                        params: {'n': '$_descansoSegundos'},
                                      ),
                                      style: const TextStyle(
                                        color: Colors.white70,
                                      ),
                                    ),
                                    const Spacer(),
                                    TextButton.icon(
                                      onPressed: () => _mostrarDialogoDescanso(
                                        inicial: false,
                                      ),
                                      icon: const Icon(Icons.edit, size: 16),
                                      label: Text(context.tr('modify')),
                                      style: TextButton.styleFrom(
                                        foregroundColor: const Color(
                                          0xFFA8D08D,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
