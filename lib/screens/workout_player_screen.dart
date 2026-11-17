import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart';
import '../models/rutina.dart';
import '../models/workout.dart';
import '../services/rutina_service.dart';
import '../utils/image_url.dart';

class WorkoutPlayerScreen extends StatefulWidget {
  final Workout workout;
  const WorkoutPlayerScreen({super.key, required this.workout});

  @override
  State<WorkoutPlayerScreen> createState() => _WorkoutPlayerScreenState();
}

class _WorkoutPlayerScreenState extends State<WorkoutPlayerScreen> {
  late final List<Rutina> _rutinas;
  int _indice = 0;
  bool _auto = true;
  bool _terminado = false;
  Timer? _timer;
  int? _restante;

  @override
  void initState() {
    super.initState();
    final service = context.read<RutinaService>();
    _rutinas = widget.workout.rutinaIds
        .map((id) => service.getRutina(id))
        .whereType<Rutina>()
        .toList();
    _configurarTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  bool get _puedeAuto =>
      _indice < _rutinas.length && _rutinas[_indice].duracion > 0;

  void _configurarTimer() {
    _timer?.cancel();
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
    if (_indice < _rutinas.length - 1) {
      _indice++;
      _configurarTimer();
      setState(() {});
    } else {
      _timer?.cancel();
      _restante = null;
      setState(() => _terminado = true);
    }
  }

  void _anterior() {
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
                  const Icon(Icons.check_circle, size: 120, color: Color(0xFF6B8E5A)),
                  const SizedBox(height: 24),
                  const Text(
                    '¡Workout completado!',
                    style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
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
                          _configurarTimer();
                          setState(() {});
                        },
                        icon: const Icon(Icons.replay),
                        label: const Text('Repetir'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        ),
                      ),
                      const SizedBox(width: 16),
                      FilledButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                        label: const Text('Salir'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF6B8E5A),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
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
                          style: const TextStyle(color: Colors.white60, fontSize: 13),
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
                      errorBuilder: (context, error, stackTrace) => const Center(
                        child: Icon(Icons.broken_image, size: 120, color: Colors.white38),
                      ),
                    )
                  else
                    const Center(
                      child: Icon(Icons.fitness_center, size: 160, color: Colors.white24),
                    ),
                  if (_restante != null)
                    Positioned(
                      top: 16,
                      right: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                            label: Text('${r.duracion} ${r.esSegundos ? 'seg' : 'min'}'),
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
                    if (r.description != null && r.description!.trim().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      MarkdownBody(
                        data: r.description!,
                        styleSheet: MarkdownStyleSheet(
                          p: const TextStyle(color: Colors.white70, fontSize: 15),
                          h1: const TextStyle(color: Colors.white, fontSize: 20),
                          h2: const TextStyle(color: Colors.white, fontSize: 18),
                          h3: const TextStyle(color: Colors.white, fontSize: 16),
                          strong: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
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
                            icon: const Icon(Icons.skip_previous, color: Colors.white),
                            tooltip: 'Anterior',
                            onPressed: _anterior,
                          ),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _siguiente,
                            icon: const Icon(Icons.skip_next),
                            label: Text(
                              _indice == _rutinas.length - 1 ? 'Finalizar' : 'Siguiente',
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
                        const Icon(Icons.timer, color: Colors.white60, size: 20),
                        const SizedBox(width: 8),
                        const Text('Auto', style: TextStyle(color: Colors.white70)),
                        const Spacer(),
                        if (!_puedeAuto)
                          const Text(
                            'Solo con duración',
                            style: TextStyle(color: Colors.white38, fontSize: 12),
                          ),
                        Switch(
                          value: _auto && _puedeAuto,
                          onChanged: _puedeAuto ? _toggleAuto : null,
                          activeThumbColor: const Color(0xFF6B8E5A),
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
