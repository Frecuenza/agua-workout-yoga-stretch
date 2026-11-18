import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart';

import '../models/rutina.dart';
import '../models/workout.dart';
import '../services/rutina_service.dart';
import '../services/workout_service.dart';
import '../utils/colores_tema.dart';
import '../widgets/imagen_remota.dart';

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
  late List<String> _rutinaIds;
  bool _editandoDescripcion = false;

  @override
  void initState() {
    super.initState();
    _nombreController = TextEditingController(text: widget.workout?.nombre);
    _descripcionController = TextEditingController(
      text: widget.workout?.descripcion,
    );
    // Lista (no Set) para respetar el orden de ejecución guardado.
    _rutinaIds = List<String>.from(widget.workout?.rutinaIds ?? <String>[]);
    _editandoDescripcion =
        widget.workout?.descripcion == null ||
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
      id:
          widget.workout?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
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

  void _toggleRutina(String id, bool agregar) {
    setState(() {
      if (agregar) {
        if (!_rutinaIds.contains(id)) _rutinaIds.add(id);
      } else {
        _rutinaIds.remove(id);
      }
    });
  }

  Widget _miniatura(Rutina r) {
    if (r.fotoPath == null || r.fotoPath!.isEmpty) {
      return Icon(
        Icons.fitness_center,
        color: ColoresTema.textoSecundario(context),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: ImagenRemota(
        url: r.fotoPath!,
        width: 48,
        height: 48,
        fallback: Icon(
          Icons.broken_image,
          color: ColoresTema.textoSecundario(context),
        ),
      ),
    );
  }

  String _subtitulo(Rutina r) => [
    if (r.duracion > 0) '${r.duracion} seg',
    if (r.repeticiones > 0) '${r.repeticiones} rep',
  ].join(' · ');

  @override
  Widget build(BuildContext context) {
    final rutinas = context.watch<RutinaService>().rutinas;
    final porId = {for (final r in rutinas) r.id: r};
    final seleccionadas = _rutinaIds
        .where((id) => porId.containsKey(id))
        .map((id) => porId[id]!)
        .toList();
    final disponibles = rutinas
        .where((r) => !_rutinaIds.contains(r.id))
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.workout == null ? 'Nuevo Workout' : 'Editar Workout',
        ),
        backgroundColor: const Color(0xFF6B8E5A),
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                        Text(
                          'Descripción',
                          style: TextStyle(
                            fontSize: 16,
                            color: ColoresTema.acento(context),
                          ),
                        ),
                        const Spacer(),
                        if (_editandoDescripcion)
                          IconButton(
                            onPressed: () =>
                                setState(() => _editandoDescripcion = false),
                            icon: const Icon(Icons.visibility, size: 20),
                            tooltip: 'Previsualizar',
                            color: ColoresTema.acento(context),
                          )
                        else
                          TextButton.icon(
                            onPressed: () =>
                                setState(() => _editandoDescripcion = true),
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
                          color: ColoresTema.fondoPanel(context),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: ColoresTema.bordePanel(context),
                          ),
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
                                  ? Text(
                                      'Sin descripción. Toca para agregar Markdown.',
                                      style: TextStyle(
                                        color: ColoresTema.textoSecundario(
                                          context,
                                        ),
                                      ),
                                    )
                                  : MarkdownBody(
                                      data: _descripcionController.text,
                                      styleSheet: MarkdownStyleSheet(
                                        p: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                        ),
                                        strong: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        em: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                        ),
                                        h1: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                        ),
                                        h2: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                        ),
                                        h3: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                        ),
                                        listBullet: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                        ),
                                        a: const TextStyle(
                                          color: ColoresTema.verdeClaro,
                                        ),
                                      ),
                                    )),
                      ),
                    ),
                  ],
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 24, bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Orden de ejecución',
                        style: TextStyle(
                          fontSize: 16,
                          color: ColoresTema.acento(context),
                        ),
                      ),
                      if (seleccionadas.isNotEmpty)
                        Text(
                          'Arrastrá ⋮≡ para cambiar el orden en que aparecerán al dar play.',
                          style: TextStyle(
                            fontSize: 12,
                            color: ColoresTema.textoSecundario(context),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (seleccionadas.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Marcá rutinas más abajo para que aparezcan aquí.',
                    ),
                  ),
                )
              else
                SliverReorderableList(
                  itemCount: seleccionadas.length,
                  // Altura fija: en Web el widget que se arrastra se dimensiona
                  // mal si el item no tiene extent conocido (llega a cubrir
                  // toda la pantalla con el borde de la tarjeta).
                  itemExtent: 80,
                  itemBuilder: (context, index) {
                    final r = seleccionadas[index];
                    return SizedBox(
                      key: ValueKey(r.id),
                      height: 80,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: ColoresTema.bordePanel(context),
                            ),
                          ),
                          child: ListTile(
                            visualDensity: VisualDensity.compact,
                            leading: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ReorderableDragStartListener(
                                  index: index,
                                  child: SizedBox(
                                    width: 32,
                                    height: 48,
                                    child: Icon(
                                      Icons.drag_indicator,
                                      color: ColoresTema.textoSecundario(
                                        context,
                                      ),
                                    ),
                                  ),
                                ),
                                CircleAvatar(
                                  radius: 13,
                                  backgroundColor: const Color(0xFF6B8E5A),
                                  child: Text(
                                    '${index + 1}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            title: Text(
                              r.nombre,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              _subtitulo(r),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.close),
                              tooltip: 'Quitar del workout',
                              onPressed: () => _toggleRutina(r.id, false),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                  onReorder: (oldIndex, newIndex) {
                    if (newIndex > oldIndex) newIndex -= 1;
                    setState(() {
                      final orden = seleccionadas.map((r) => r.id).toList();
                      final id = orden.removeAt(oldIndex);
                      orden.insert(newIndex, id);
                      _rutinaIds = orden;
                    });
                  },
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 24, bottom: 8),
                  child: Text(
                    'Agregar rutinas',
                    style: TextStyle(
                      fontSize: 16,
                      color: ColoresTema.acento(context),
                    ),
                  ),
                ),
              ),
              if (rutinas.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text('No hay rutinas. Crea algunas primero.'),
                  ),
                )
              else
                SliverList.builder(
                  itemCount: disponibles.length,
                  itemBuilder: (context, index) {
                    final r = disponibles[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: CheckboxListTile(
                        value: false,
                        onChanged: (_) => _toggleRutina(r.id, true),
                        secondary: _miniatura(r),
                        title: Text(r.nombre),
                        subtitle: Text(_subtitulo(r)),
                      ),
                    );
                  },
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 32),
                  child: FilledButton(
                    onPressed: _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF6B8E5A),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text(
                      'Guardar Workout',
                      style: TextStyle(fontSize: 16),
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
