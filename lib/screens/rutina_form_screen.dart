import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart';
import '../models/rutina.dart';
import '../services/rutina_service.dart';
import '../services/workout_service.dart';
import '../utils/image_url.dart';

class RutinaFormScreen extends StatefulWidget {
  final Rutina? rutina;
  const RutinaFormScreen({super.key, this.rutina});
  @override
  State<RutinaFormScreen> createState() => _RutinaFormScreenState();
}

class _RutinaFormScreenState extends State<RutinaFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombreController;
  late final TextEditingController _duracionController;
  late final TextEditingController _repeticionesController;
  late final TextEditingController _descriptionController;
  String? _fotoPath;
  bool _esSegundos = false;
  bool _editandoDescripcion = false;
  late Set<String> _workoutIds;

  @override
  void initState() {
    super.initState();
    _nombreController = TextEditingController(text: widget.rutina?.nombre);
    _duracionController = TextEditingController(
      text: widget.rutina != null && widget.rutina!.duracion > 0
          ? widget.rutina!.duracion.toString()
          : '',
    );
    _esSegundos = widget.rutina?.esSegundos ?? false;
    _repeticionesController = TextEditingController(
      text: widget.rutina != null && widget.rutina!.repeticiones > 0
          ? widget.rutina!.repeticiones.toString()
          : '',
    );
    _descriptionController = TextEditingController(text: widget.rutina?.description);
    _editandoDescripcion = widget.rutina?.description == null ||
        widget.rutina!.description!.trim().isEmpty;
    _fotoPath = widget.rutina?.fotoPath;
    _workoutIds = widget.rutina == null
        ? <String>{}
        : context
            .read<WorkoutService>()
            .workoutsContaining(widget.rutina!.id)
            .map((w) => w.id)
            .toSet();
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _duracionController.dispose();
    _repeticionesController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String? _validarCantidad(String? v) {
    final dur = _duracionController.text.trim();
    final rep = _repeticionesController.text.trim();
    if (dur.isEmpty && rep.isEmpty) {
      return 'Ingresa duración o repeticiones';
    }
    if (v != null && v.trim().isNotEmpty && int.tryParse(v.trim()) == null) {
      return 'Número inválido';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final service = context.read<RutinaService>();
    final rutina = Rutina(
      id: widget.rutina?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      nombre: _nombreController.text.trim(),
      duracion: _duracionController.text.trim().isEmpty
          ? 0
          : int.parse(_duracionController.text),
      esSegundos: _esSegundos,
      repeticiones: _repeticionesController.text.trim().isEmpty
          ? 0
          : int.parse(_repeticionesController.text),
      fotoPath: _fotoPath,
      description: _descriptionController.text.trim(),
    );
    if (widget.rutina != null) {
      service.updateRutina(rutina);
    } else {
      service.addRutina(rutina);
    }
    // Sincronizar la pertenencia a workouts
    final workoutService = context.read<WorkoutService>();
    for (final workout in workoutService.workouts) {
      final debeEstar = _workoutIds.contains(workout.id);
      final esta = workout.rutinaIds.contains(rutina.id);
      if (debeEstar && !esta) {
        await workoutService.addRutina(workout.id, rutina.id);
      } else if (!debeEstar && esta) {
        await workoutService.removeRutina(workout.id, rutina.id);
      }
    }
    Navigator.pop(context);
  }

  void _pickImage() {
    final controller = TextEditingController(text: _fotoPath ?? '');
    showGeneralDialog(
      context: context,
      pageBuilder: (context, _, __) => Center(
        child: Container(
          margin: const EdgeInsets.all(32),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'URL de la foto',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: controller,
                  decoration: const InputDecoration(
                    border: UnderlineInputBorder(),
                    hintText: 'https://...',
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('CANCELAR'),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() => _fotoPath = controller.text.trim());
                        Navigator.pop(context);
                      },
                      child: const Text('OK'),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.rutina == null ? 'Nueva Rutina' : 'Editar Rutina'),
        backgroundColor: const Color(0xFF6B8E5A),
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: Container(
                width: 400,
                height: 400,
              decoration: BoxDecoration(
                color: const Color(0xFFE8D5C4),
                borderRadius: BorderRadius.circular(16),
              ),
              child: _fotoPath != null && _fotoPath!.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.network(
                        imageUrl(_fotoPath!),
                        fit: BoxFit.cover,
                        width: 400,
                        height: 400,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded /
                                      loadingProgress.expectedTotalBytes!
                                  : null,
                              color: const Color(0xFF6B8E5A),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          return Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.broken_image, size: 64, color: Color(0xFF8B7355)),
                              const SizedBox(height: 8),
                              const Text(
                                'Error cargando imagen',
                                style: TextStyle(color: Color(0xFF8B7355), fontSize: 12),
                              ),
                            ],
                          );
                        },
                      ),
                    )
                  : const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.photo_camera, size: 64, color: Color(0xFF8B7355)),
                        SizedBox(height: 8),
                        Text(
                          'Sin imagen',
                          style: TextStyle(color: Color(0xFF8B7355), fontSize: 14),
                        ),
                      ],
                    ),
            ),
          ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.center,
              child: TextButton.icon(
                onPressed: _pickImage,
                icon: const Icon(Icons.link),
                label: const Text(' Pegar URL de foto'),
              ),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _nombreController,
              decoration: const InputDecoration(
                border: UnderlineInputBorder(),
                labelText: 'Nombre de la rutina',
              ),
              validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _duracionController,
                    decoration: InputDecoration(
                      border: const UnderlineInputBorder(),
                      labelText: 'Duracion',
                      suffixIcon: Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: SizedBox(
                          height: 32,
                          width: 52,
                          child: ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _esSegundos = !_esSegundos;
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _esSegundos
                                  ? const Color(0xFF6B8E5A)
                                  : Colors.grey.shade400,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              _esSegundos ? 'SEG' : 'MIN',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                      ),
                    ),
                    keyboardType: TextInputType.number,
                    validator: _validarCantidad,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _repeticionesController,
                    decoration: const InputDecoration(
                      border: UnderlineInputBorder(),
                      labelText: 'Repeticiones',
                    ),
                    keyboardType: TextInputType.number,
                    validator: _validarCantidad,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text(
                  'Descripción',
                  style: TextStyle(fontSize: 16, color: Color(0xFF6B8E5A)),
                ),
                const Spacer(),
                if (_editandoDescripcion)
                  IconButton(
                    onPressed: () {
                      setState(() => _editandoDescripcion = false);
                    },
                    icon: const Icon(Icons.visibility, size: 20),
                    tooltip: 'Previsualizar',
                    color: const Color(0xFF6B8E5A),
                  )
                else
                  TextButton.icon(
                    onPressed: () {
                      setState(() => _editandoDescripcion = true);
                    },
                    icon: const Icon(Icons.edit, size: 16),
                    label: const Text('Editar'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _editandoDescripcion
                  ? null
                  : () {
                      setState(() => _editandoDescripcion = true);
                    },
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 80),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9F5F0),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE8D5C4)),
                ),
                child: _editandoDescripcion
                    ? TextFormField(
                        controller: _descriptionController,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Escribe en Markdown...',
                        ),
                        maxLines: null,
                        autofocus: true,
                      )
                    : (_descriptionController.text.trim().isEmpty
                        ? const Text(
                            'Sin descripción. Toca para agregar Markdown.',
                            style: TextStyle(color: Color(0xFF8B7355)),
                          )
                        : MarkdownBody(data: _descriptionController.text)),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Workouts (${_workoutIds.length} seleccionados)',
              style: const TextStyle(fontSize: 16, color: Color(0xFF6B8E5A)),
            ),
            const SizedBox(height: 8),
            Consumer<WorkoutService>(
              builder: (context, workoutService, _) {
                if (workoutService.workouts.isEmpty) {
                  return const Text('No hay workouts. Crea uno desde la pestaña Workouts.');
                }
                return Column(
                  children: workoutService.workouts.map((w) {
                    return CheckboxListTile(
                      title: Text(w.nombre),
                      value: _workoutIds.contains(w.id),
                      onChanged: (bool? value) {
                        setState(() {
                          if (value == true) {
                            _workoutIds.add(w.id);
                          } else {
                            _workoutIds.remove(w.id);
                          }
                        });
                      },
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF6B8E5A),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Guardar Rutina', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
