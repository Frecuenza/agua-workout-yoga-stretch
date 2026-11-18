import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart';

import '../models/instruccion.dart';
import '../models/rutina.dart';
import '../models/workout.dart';
import '../services/beep_service.dart';
import '../services/rutina_service.dart';
import '../services/workout_service.dart';
import '../services/config_service.dart';
import '../services/tts_service.dart';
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

  const WorkoutPlayerScreen({super.key, required this.workout, this.beeps});

  @override
  State<WorkoutPlayerScreen> createState() => _WorkoutPlayerScreenState();
}

class _WorkoutPlayerScreenState extends State<WorkoutPlayerScreen> {
  late final List<Rutina> _rutinas;
  late final TtsService _tts;
  late final BeepService _beeps;
  late final int _intervaloRepeticiones;
  late final int _segundosConteo;
  late final bool _leerInstrucciones;
  int _indice = 0;
  int _instruccionIndice = 0;
  int _repeticionesHechas = 0;
  int _instruccionToken = 0;
  bool _esperandoVoz = false;
  bool _auto = true;
  bool _terminado = false;

  /// El panel inferior (título, descripción, Auto/Pause…) se oculta deslizando
  /// hacia abajo para dejar solo la imagen. Se restaura deslizando hacia arriba.
  bool _panelOculto = false;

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

  @override
  void initState() {
    super.initState();
    _tts = context.read<TtsService>();
    _beeps = widget.beeps ?? BeepService();
    final service = context.read<RutinaService>();
    _rutinas = widget.workout.rutinaIds
        .map((id) => service.getRutina(id))
        .whereType<Rutina>()
        .toList();

    final config = context.read<ConfigService>();
    _descansoSegundos =
        widget.workout.descansoSegundos ?? config.descansoGlobalSegundos;
    _intervaloRepeticiones = config.intervaloRepeticiones;
    _segundosConteo = config.segundosConteo;
    _leerInstrucciones = config.leerInstrucciones;

    if (_rutinas.isEmpty || widget.workout.descansoSegundos != null) {
      // Sin rutinas, o el workout ya tiene su descanso definido: arranca directo.
      _inicioConfirmado = true;
      _iniciarPreparacion();
    } else {
      // Primera vez que se juega este workout: se pregunta el descanso una sola vez.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _mostrarDialogoDescanso(inicial: true);
      });
    }
  }

  @override
  void dispose() {
    _instruccionToken++;
    _timer?.cancel();
    _descansoTimer?.cancel();
    _tts.detener();
    _beeps.dispose();
    super.dispose();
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
            inicial ? 'Descanso entre rutinas' : 'Modificar descanso',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                inicial
                    ? 'Elegí cuántos segundos de descanso habrá entre rutinas. Se guardará para este workout y no se volverá a preguntar.'
                    : 'El nuevo valor se guardará para este workout.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                autofocus: true,
                textAlign: TextAlign.center,
                decoration: const InputDecoration(
                  labelText: 'Descanso (segundos)',
                  suffixText: 'seg',
                  border: OutlineInputBorder(),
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
                child: const Text('Cancelar'),
              ),
            FilledButton(
              onPressed: () =>
                  _confirmarDescanso(controller.text, inicial: inicial),
              child: Text(inicial ? 'Iniciar' : 'Guardar'),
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
    if (!_inicioConfirmado || _enDescanso) return;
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

  /// Cuenta regresiva compartida por instrucciones de tiempo y rutinas con
  /// duración. El aviso y el conteo grande usan [_segundosConteo].
  void _configurarTiempo(int segundos, {required VoidCallback onFin}) {
    _timer?.cancel();
    _timer = null;
    _repeticionesHechas = 0;
    if (!_auto) {
      _restante = null;
      return;
    }
    setState(() => _restante = segundos);
    if (segundos <= _segundosConteo) _beeps.aviso();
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
        if (nuevo == _segundosConteo) _beeps.aviso();
      }
    });
  }

  /// Avance de repeticiones compartido por instrucciones y rutinas configuradas
  /// por repeticiones. Cada repetición se cuenta y suena **al comenzar** su
  /// intervalo, incluida la primera; la última usa el pitido final. El aviso de
  /// "segundos de conteo" no aplica acá para no superponer sonidos.
  void _configurarRepeticiones(int total, {required VoidCallback onFin}) {
    _timer?.cancel();
    _timer = null;
    _repeticionesHechas = 0;
    if (!_auto) {
      _restante = null;
      return;
    }

    void contarRepeticion() {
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
    }

    // Primera repetición apenas arranca el paso (sin esperar al primer intervalo).
    contarRepeticion();
    if (_repeticionesHechas >= total) return;

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _restante == null || _repeticionesHechas >= total) {
        return;
      }
      final nuevo = _restante! - 1;
      if (nuevo <= 0) {
        contarRepeticion();
      } else {
        setState(() => _restante = nuevo);
      }
    });
  }

  /// Texto leído para el paso actual: instrucción + duración/repeticiones.
  String _textoInstruccion(Instruccion instruccion) {
    final detalle = instruccion.porTiempo
        ? '${instruccion.duracionSegundos} '
              '${instruccion.duracionSegundos == 1 ? 'segundo' : 'segundos'}'
        : '${instruccion.repeticiones} '
              '${instruccion.repeticiones == 1 ? 'repetición' : 'repeticiones'}';
    return '${instruccion.texto}, $detalle';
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
      if (!mounted || token != _instruccionToken) return;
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
    unawaited(
      _tts
          .hablarInstruccion(_textoInstruccion(instruccion))
          .then((_) => iniciarConteo()),
    );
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
      _configurarInstruccion(r.instrucciones[_instruccionIndice]);
    } else {
      _siguiente();
    }
  }

  void _siguiente() {
    _instruccionToken++;
    _esperandoVoz = false;
    _timer?.cancel();
    _restante = null;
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
      setState(() => _terminado = true);
    }
  }

  void _iniciarDescanso() {
    _descansoTimer?.cancel();
    setState(() {
      _enDescanso = true;
      _descansoRestante = _descansoSegundos;
    });
    _leerEnVozAlta();
    if (_descansoSegundos <= _segundosConteo) _beeps.aviso();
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
        if (nuevo == _segundosConteo) _beeps.aviso();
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
      _descansoRestante = null;
      if (!eraPreparacion) {
        _indice++;
        _instruccionIndice = 0;
        _repeticionesHechas = 0;
      }
    });
    _configurarTimer();
  }

  void _anterior() {
    if (_enDescanso) {
      if (_preparando) return;
      _tts.detener();
      _descansoTimer?.cancel();
      _descansoTimer = null;
      setState(() {
        _enDescanso = false;
        _descansoRestante = null;
        _instruccionIndice = 0;
        _repeticionesHechas = 0;
      });
      _configurarTimer();
      return;
    }
    if (_usaInstrucciones && _instruccionIndice > 0) {
      _timer?.cancel();
      setState(() => _instruccionIndice--);
      _configurarInstruccion(_rutinaActual!.instrucciones[_instruccionIndice]);
      return;
    }
    if (_indice > 0) {
      _indice--;
      _instruccionIndice = 0;
      _repeticionesHechas = 0;
      _configurarTimer();
      setState(() {});
    }
  }

  void _toggleAuto(bool value) {
    _auto = value;
    _configurarTimer();
    setState(() {});
  }

  String _formatear(int seg) {
    final m = seg ~/ 60;
    final s = seg % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    if (_rutinas.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.workout.nombre),
          backgroundColor: const Color(0xFF6B8E5A),
          foregroundColor: Colors.white,
        ),
        body: const Center(child: Text('Este workout no tiene rutinas.')),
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
                  child: const Text(
                    'Salir',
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
      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.check_circle,
                    size: 120,
                    color: Color(0xFF6B8E5A),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    '¡Workout completado!',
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
                  const SizedBox(height: 40),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () {
                          _indice = 0;
                          _instruccionIndice = 0;
                          _repeticionesHechas = 0;
                          _terminado = false;
                          _enDescanso = false;
                          _preparando = false;
                          _descansoRestante = null;
                          _iniciarPreparacion();
                          setState(() {});
                        },
                        icon: const Icon(Icons.replay),
                        label: const Text('Repetir'),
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
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                        label: const Text('Salir'),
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
                        const Icon(
                          Icons.self_improvement,
                          size: 28,
                          color: Color(0xFF6B8E5A),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _preparando ? 'Preparación' : 'Descanso',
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
                      _preparando ? 'PRIMER EJERCICIO' : 'SIGUIENTE',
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
                    FilledButton.icon(
                      onPressed: _avanzar,
                      icon: const Icon(Icons.skip_next),
                      label: Text(_preparando ? 'Empezar' : 'Saltar descanso'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF6B8E5A),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_preparando)
                      TextButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                        label: const Text('Salir'),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white70,
                        ),
                      )
                    else
                      TextButton.icon(
                        onPressed: _anterior,
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('Volver a la rutina anterior'),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white70,
                        ),
                      ),
                  ],
                ),
              ),
              if (_descansoRestante != null &&
                  _descansoRestante! <= _segundosConteo)
                Positioned.fill(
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
                        tooltip: 'Salir',
                        onPressed: () => Navigator.pop(context),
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
                              '${_indice + 1} de ${_rutinas.length}',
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
                    if ((instruccion == null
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
                                    label: 'Ocultar panel',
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
                                          'Paso ${_instruccionIndice + 1} de '
                                          '${r.instrucciones.length}',
                                        ),
                                        backgroundColor: const Color(
                                          0xFF6B8E5A,
                                        ),
                                        labelStyle: const TextStyle(
                                          color: Colors.white,
                                        ),
                                      ),
                                      if (_esperandoVoz)
                                        const Chip(
                                          label: Text('Escuchando…'),
                                          backgroundColor: Color(0xFF8B7355),
                                          labelStyle: TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                      if (instruccion.porTiempo)
                                        Chip(
                                          label: Text(
                                            '${instruccion.duracionSegundos} seg',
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
                                            'Repetición $_repeticionesHechas de '
                                            '${instruccion.repeticiones}',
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
                                          label: Text('${r.duracion} seg'),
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
                                            'Repetición $_repeticionesHechas de '
                                            '${r.repeticiones}',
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
                                            'cada $_intervaloRepeticiones seg',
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
                                            _instruccionIndice > 0))
                                      IconButton(
                                        icon: const Icon(
                                          Icons.skip_previous,
                                          color: Colors.white,
                                        ),
                                        tooltip: 'Anterior',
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
                                              ? 'Finalizar'
                                              : 'Siguiente',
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
                                    const Text(
                                      'Auto/Pause',
                                      style: TextStyle(color: Colors.white70),
                                    ),
                                    const Spacer(),
                                    if (!_puedeAuto)
                                      const Text(
                                        'Solo con duración',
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
                                      'Descanso: $_descansoSegundos seg',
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
                                      label: const Text('Modificar'),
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
