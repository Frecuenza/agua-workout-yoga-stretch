import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart';

import '../models/rutina.dart';
import '../models/workout.dart';
import '../services/rutina_service.dart';
import '../services/workout_service.dart';
import '../services/config_service.dart';
import '../services/tts_service.dart';
import '../utils/image_url.dart';

class WorkoutPlayerScreen extends StatefulWidget {
  final Workout workout;
  const WorkoutPlayerScreen({super.key, required this.workout});

  @override
  State<WorkoutPlayerScreen> createState() => _WorkoutPlayerScreenState();
}

class _WorkoutPlayerScreenState extends State<WorkoutPlayerScreen> {
  late final List<Rutina> _rutinas;
  late final TtsService _tts;
  int _indice = 0;
  bool _auto = true;
  bool _terminado = false;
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
    final service = context.read<RutinaService>();
    _rutinas = widget.workout.rutinaIds
        .map((id) => service.getRutina(id))
        .whereType<Rutina>()
        .toList();

    final config = context.read<ConfigService>();
    _descansoSegundos =
        widget.workout.descansoSegundos ?? config.descansoGlobalSegundos;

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
    _timer?.cancel();
    _descansoTimer?.cancel();
    _tts.detener();
    super.dispose();
  }

  bool get _puedeAuto =>
      _indice < _rutinas.length && _rutinas[_indice].duracion > 0;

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

  void _configurarTimer() {
    _timer?.cancel();
    if (!_inicioConfirmado || _enDescanso) return;
    if (_auto && _puedeAuto) {
      final r = _rutinas[_indice];
      _restante = r.esSegundos ? r.duracion : r.duracion * 60;
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || _restante == null) return;
        if (_restante! <= 1) {
          _timer?.cancel();
          _siguiente();
        } else {
          setState(() => _restante = _restante! - 1);
        }
      });
    } else {
      _restante = null;
    }
  }

  void _siguiente() {
    _timer?.cancel();
    _restante = null;
    if (_indice < _rutinas.length - 1) {
      if (_descansoSegundos > 0) {
        _iniciarDescanso();
      } else {
        _avanzar();
      }
    } else {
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
    _descansoTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _descansoRestante == null) return;
      if (_descansoRestante! <= 1) {
        _avanzar();
      } else {
        setState(() => _descansoRestante = _descansoRestante! - 1);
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
      leerDescripcion: config.leerDescripcion,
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
      if (!eraPreparacion) _indice++;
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
      });
      _configurarTimer();
      return;
    }
    if (_indice > 0) {
      _indice--;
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
          child: Padding(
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
                            ? Image.network(
                                imageUrl(siguiente.fotoPath!),
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) =>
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
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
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
                          listBullet: const TextStyle(color: Colors.white70),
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
        ),
      );
    }

    final r = _rutinas[_indice];
    final imagen = r.fotoPath != null && r.fotoPath!.isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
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
                  if (imagen)
                    Image.network(
                      imageUrl(r.fotoPath!),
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
                  else
                    const Center(
                      child: Icon(
                        Icons.fitness_center,
                        size: 160,
                        color: Colors.white24,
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
                ],
              ),
            ),
            Container(
              width: double.infinity,
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.45,
              ),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              decoration: const BoxDecoration(
                color: Color(0xFF1E1E1E),
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.nombre,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        if (r.duracion > 0)
                          Chip(
                            label: Text(
                              '${r.duracion} ${r.esSegundos ? 'seg' : 'min'}',
                            ),
                            backgroundColor: const Color(0xFF6B8E5A),
                            labelStyle: const TextStyle(color: Colors.white),
                          ),
                        if (r.repeticiones > 0)
                          Chip(
                            label: Text('${r.repeticiones} rep'),
                            backgroundColor: const Color(0xFF8B7355),
                            labelStyle: const TextStyle(color: Colors.white),
                          ),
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
                          listBullet: const TextStyle(color: Colors.white70),
                          a: const TextStyle(color: Color(0xFFA8D08D)),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        if (_indice > 0)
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
                              _indice == _rutinas.length - 1
                                  ? 'Finalizar'
                                  : 'Siguiente',
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF6B8E5A),
                              padding: const EdgeInsets.symmetric(vertical: 14),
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
                          'Auto',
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
                          onChanged: _puedeAuto ? _toggleAuto : null,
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
                          style: const TextStyle(color: Colors.white70),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: () =>
                              _mostrarDialogoDescanso(inicial: false),
                          icon: const Icon(Icons.edit, size: 16),
                          label: const Text('Modificar'),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFFA8D08D),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
