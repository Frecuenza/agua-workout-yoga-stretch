import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart';
import '../models/rutina.dart';
import '../models/workout.dart';
import '../services/rutina_service.dart';
import '../services/workout_service.dart';
import '../utils/image_url.dart';

class WorkoutFormScreen extends StatefulWidget {
  final Workout? workout;
  const WorkoutFormScreen({super.key, this.workout});

  @override
  State<WorkoutFormScreen> createState() => _WorkoutFormScreenState();
}

class _WorkoutFormScreenState extends State<WorkoutFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombreController;
  late final TextEditingController _descripcionController;
  late Set<String> _rutinaIds;
  bool _editandoDescripcion = false;

  @override
  void initState() {
    super.initState();
    _nombreController = TextEditingController(text: widget.workout?.nombre);
    _descripcionController =
        TextEditingController(text: widget.workout?.descripcion);
    _rutinaIds = Set<String>.from(widget.workout?.rutinaIds ?? <String>[]);
    _editandoDescripcion = widget.workout?.descripcion == null ||
        widget.workout!.descripcion!.trim().isEmpty;
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final service = context.read<WorkoutService>();
    final workout = Workout(
      id: widget.workout?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      nombre: _nombreController.text.trim(),
      descripcion: _descripcionController.text.trim().isEmpty
          ? null
          : _descripcionController.text.trim(),
      rutinaIds: _rutinaIds.toList(),
      fechaCreacion: widget.workout?.fechaCreacion,
    );
    if (widget.workout != null) {
      service.updateWorkout(workout);
    } else {
      service.addWorkout(workout);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final rutinas = context.watch<RutinaService>().rutinas;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.workout == null ? 'Nuevo Workout' : 'Editar Workout'),
        backgroundColor: const Color(0xFF6B8E5A),
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            TextFormField(
              controller: _nombreController,
              decoration: const InputDecoration(
                border: UnderlineInputBorder(),
                labelText: 'Nombre del workout',
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Requerido' : null,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                const Text(
                  'Descripción',
                  style: TextStyle(fontSize: 16, color: Color(0xFF6B8E5A)),
                ),
                const Spacer(),
                if (_editandoDescripcion)
                  IconButton(
                    onPressed: () => setState(() => _editandoDescripcion = false),
                    icon: const Icon(Icons.visibility, size: 20),
                    tooltip: 'Previsualizar',
                    color: const Color(0xFF6B8E5A),
                  )
                else
                  TextButton.icon(
                    onPressed: () => setState(() => _editandoDescripcion = true),
                    icon: const Icon(Icons.edit, size: 16),
                    label: const Text('Editar'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _editandoDescripcion
                  ? null
                  : () => setState(() => _editandoDescripcion = true),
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
                        controller: _descripcionController,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Escribe en Markdown...',
                        ),
                        maxLines: null,
                      )
                    : (_descripcionController.text.trim().isEmpty
                        ? const Text(
                            'Sin descripción. Toca para agregar Markdown.',
                            style: TextStyle(color: Color(0xFF8B7355)),
                          )
                        : MarkdownBody(data: _descripcionController.text)),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Rutinas (${_rutinaIds.length} seleccionadas)',
              style: const TextStyle(fontSize: 16, color: Color(0xFF6B8E5A)),
            ),
            const SizedBox(height: 8),
            if (rutinas.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('No hay rutinas. Crea algunas primero.'),
              )
            else
              ...rutinas.map((Rutina r) {
                final seleccionada = _rutinaIds.contains(r.id);
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: CheckboxListTile(
                    value: seleccionada,
                    onChanged: (bool? value) {
                      setState(() {
                        if (value == true) {
                          _rutinaIds.add(r.id);
                        } else {
                          _rutinaIds.remove(r.id);
                        }
                      });
                    },
                    secondary: r.fotoPath != null && r.fotoPath!.isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              imageUrl(r.fotoPath!),
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.broken_image,
                                color: Color(0xFF8B7355),
                              ),
                            ),
                          )
                        : const Icon(Icons.fitness_center,
                            color: Color(0xFF8B7355)),
                    title: Text(r.nombre),
                    subtitle: Text([
                      if (r.duracion > 0) '${r.duracion} ${r.esSegundos ? 'seg' : 'min'}',
                      if (r.repeticiones > 0) '${r.repeticiones} rep',
                    ].join(' · ')),
                  ),
                );
              }),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF6B8E5A),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Guardar Workout', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
