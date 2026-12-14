import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../l10n/locale_service.dart';

import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart';

import '../models/instruccion.dart';
import '../models/rutina.dart';
import '../services/rutina_service.dart';
import '../services/workout_service.dart';
import '../utils/colores_tema.dart';
import '../widgets/imagen_remota.dart';

enum _TipoInstruccion { tiempo, repeticiones }

class _InstruccionForm {
  final TextEditingController texto;
  final TextEditingController cantidad;
  _TipoInstruccion tipo;

  _InstruccionForm({
    String texto = '',
    String cantidad = '',
    this.tipo = _TipoInstruccion.tiempo,
  }) : texto = TextEditingController(text: texto),
       cantidad = TextEditingController(text: cantidad);

  void dispose() {
    texto.dispose();
    cantidad.dispose();
  }
}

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
  final FocusNode _descripcionFocus = FocusNode();
  final List<_InstruccionForm> _instrucciones = [];
  String? _fotoPath;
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
    _repeticionesController = TextEditingController(
      text:
          widget.rutina != null &&
              widget.rutina!.repeticiones > 0 &&
              widget.rutina!.duracion <= 0
          ? widget.rutina!.repeticiones.toString()
          : '',
    );
    for (final instruccion in widget.rutina?.instrucciones ?? const []) {
      _instrucciones.add(
        _InstruccionForm(
          texto: instruccion.texto,
          cantidad: instruccion.porTiempo
              ? '${instruccion.duracionSegundos}'
              : '${instruccion.repeticiones}',
          tipo: instruccion.porTiempo
              ? _TipoInstruccion.tiempo
              : _TipoInstruccion.repeticiones,
        ),
      );
    }
    _descriptionController = TextEditingController(
      text: widget.rutina?.description,
    );
    _editandoDescripcion =
        widget.rutina?.description == null ||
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
    _descripcionFocus.dispose();
    for (final instruccion in _instrucciones) {
      instruccion.dispose();
    }
    super.dispose();
  }

  /// Entra en modo edición y enfoca la descripción, pero solo cuando el
  /// usuario la pide (al abrir el formulario el foco va al nombre).
  void _editarDescripcion() {
    setState(() => _editandoDescripcion = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _descripcionFocus.requestFocus();
    });
  }

  String? _validarCantidad(String? v) {
    final dur = _duracionController.text.trim();
    final rep = _repeticionesController.text.trim();
    if (dur.isEmpty && rep.isEmpty) {
      return context.tr('enter_duration_or_reps');
    }
    if (dur.isNotEmpty && rep.isNotEmpty) {
      return context.tr('use_one_duration_or_reps');
    }
    // El campo vacío es válido cuando el otro tiene el valor.
    if (v == null || v.trim().isEmpty) return null;
    return _validarNumero(v);
  }

  /// Al escribir una opción se limpia la otra: la rutina usa una sola.
  void _exclusividad(String campo, String valor) {
    if (valor.trim().isEmpty) return;
    if (campo == 'duracion') {
      _repeticionesController.clear();
    } else {
      _duracionController.clear();
    }
  }

  String? _validarNumero(String? v) {
    if (v == null || v.trim().isEmpty) return context.tr('required');
    final numero = int.tryParse(v.trim());
    if (numero == null || numero <= 0) return context.tr('invalid_number');
    return null;
  }

  String? _validarTexto(String? v) =>
      v == null || v.trim().isEmpty ? context.tr('required') : null;

  int _suma(bool Function(_InstruccionForm) filtro) => _instrucciones
      .where(filtro)
      .fold(
        0,
        (total, instruccion) =>
            total + (int.tryParse(instruccion.cantidad.text.trim()) ?? 0),
      );

  void _agregarInstruccion() {
    setState(() => _instrucciones.add(_InstruccionForm()));
  }

  void _eliminarInstruccion(int index) {
    setState(() {
      _instrucciones.removeAt(index).dispose();
    });
  }

  void _moverInstruccion(int index, int delta) {
    final destino = index + delta;
    if (destino < 0 || destino >= _instrucciones.length) return;
    setState(() {
      final instruccion = _instrucciones.removeAt(index);
      _instrucciones.insert(destino, instruccion);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final service = context.read<RutinaService>();

    final instrucciones = <Instruccion>[];
    for (final instruccion in _instrucciones) {
      final cantidad = int.parse(instruccion.cantidad.text.trim());
      instrucciones.add(
        Instruccion(
          texto: instruccion.texto.text.trim(),
          duracionSegundos: instruccion.tipo == _TipoInstruccion.tiempo
              ? cantidad
              : 0,
          repeticiones: instruccion.tipo == _TipoInstruccion.repeticiones
              ? cantidad
              : 0,
        ),
      );
    }

    // Con instrucciones, la duración y repeticiones de la rutina son la suma.
    // Sin instrucciones, se guarda solo una: si llegaran ambos, gana duración.
    final duracionDirecta = int.tryParse(_duracionController.text.trim()) ?? 0;
    final repeticionesDirectas =
        int.tryParse(_repeticionesController.text.trim()) ?? 0;
    final duracion = instrucciones.isNotEmpty
        ? instrucciones.fold(0, (total, i) => total + i.duracionSegundos)
        : duracionDirecta;
    final repeticiones = instrucciones.isNotEmpty
        ? instrucciones.fold(0, (total, i) => total + i.repeticiones)
        : (duracion > 0 ? 0 : repeticionesDirectas);

    final rutina = Rutina(
      id: widget.rutina?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      nombre: _nombreController.text.trim(),
      duracion: duracion,
      repeticiones: repeticiones,
      fotoPath: _fotoPath,
      description: _descriptionController.text.trim(),
      instrucciones: instrucciones,
    );
    if (widget.rutina != null) {
      service.updateRutina(rutina);
    } else {
      service.addRutina(rutina);
    }
    // La pertenencia a workouts solo se edita al crear la rutina.
    if (widget.rutina == null) {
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
                  context.tr('photo_url'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: controller,
                  decoration: InputDecoration(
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
                      child: Text(context.tr('cancel').toUpperCase()),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() => _fotoPath = controller.text.trim());
                        Navigator.pop(context);
                      },
                      child: Text(context.tr('save')),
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

  Widget _instruccionTile(_InstruccionForm instruccion, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ColoresTema.fondoPanel(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ColoresTema.bordePanel(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: ColoresTema.acento(context),
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  controller: instruccion.texto,
                  decoration: InputDecoration(
                    border: const UnderlineInputBorder(),
                    labelText: context.tr(
                      'instruction_n',
                      params: {'n': '${index + 1}'},
                    ),
                  ),
                  validator: _validarTexto,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.arrow_upward, size: 18),
                tooltip: context.tr('move_up'),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: index > 0
                    ? () => _moverInstruccion(index, -1)
                    : null,
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.arrow_downward, size: 18),
                tooltip: context.tr('move_down'),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: index < _instrucciones.length - 1
                    ? () => _moverInstruccion(index, 1)
                    : null,
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 18),
                tooltip: context.tr('delete'),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => _eliminarInstruccion(index),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SegmentedButton<_TipoInstruccion>(
                segments: [
                  ButtonSegment(
                    value: _TipoInstruccion.tiempo,
                    label: Text(context.tr('time')),
                    icon: const Icon(Icons.timer, size: 16),
                  ),
                  ButtonSegment(
                    value: _TipoInstruccion.repeticiones,
                    label: Text(context.tr('reps')),
                    icon: const Icon(Icons.repeat, size: 16),
                  ),
                ],
                selected: {instruccion.tipo},
                onSelectionChanged: (seleccion) {
                  if (seleccion.isEmpty) return;
                  setState(() => instruccion.tipo = seleccion.first);
                },
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: instruccion.cantidad,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    border: const UnderlineInputBorder(),
                    labelText: instruccion.tipo == _TipoInstruccion.tiempo
                        ? context.tr('duration')
                        : context.tr('repetitions'),
                    suffixText: instruccion.tipo == _TipoInstruccion.tiempo
                        ? context.tr('seconds_short')
                        : context.tr('reps_short'),
                  ),
                  validator: _validarNumero,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.rutina == null
              ? context.tr('new_routine')
              : context.tr('edit_routine'),
        ),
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
                  color: ColoresTema.bordePanel(context),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: _fotoPath != null && _fotoPath!.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: ImagenRemota(
                          url: _fotoPath!,
                          width: 400,
                          height: 400,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return Center(
                              child: CircularProgressIndicator(
                                value:
                                    loadingProgress.expectedTotalBytes != null
                                    ? loadingProgress.cumulativeBytesLoaded /
                                          loadingProgress.expectedTotalBytes!
                                    : null,
                                color: const Color(0xFF6B8E5A),
                              ),
                            );
                          },
                          fallback: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.broken_image,
                                size: 64,
                                color: ColoresTema.textoSecundario(context),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                context.tr('image_load_error'),
                                style: TextStyle(
                                  color: ColoresTema.textoSecundario(context),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.photo_camera,
                            size: 64,
                            color: ColoresTema.textoSecundario(context),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            context.tr('no_image'),
                            style: TextStyle(
                              color: ColoresTema.textoSecundario(context),
                              fontSize: 14,
                            ),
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
                label: Text(context.tr('paste_photo_url')),
              ),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _nombreController,
              autofocus: true,
              decoration: InputDecoration(
                border: UnderlineInputBorder(),
                labelText: context.tr('routine_name'),
              ),
              validator: _validarTexto,
            ),
            const SizedBox(height: 16),
            if (_instrucciones.isEmpty)
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _duracionController,
                      decoration: InputDecoration(
                        border: UnderlineInputBorder(),
                        labelText: context.tr('duration'),
                        suffixText: context.tr('seconds_short'),
                      ),
                      keyboardType: TextInputType.number,
                      validator: _validarCantidad,
                      onChanged: (value) => _exclusividad('duracion', value),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _repeticionesController,
                      decoration: InputDecoration(
                        border: UnderlineInputBorder(),
                        labelText: context.tr('repetitions'),
                      ),
                      keyboardType: TextInputType.number,
                      validator: _validarCantidad,
                      onChanged: (value) =>
                          _exclusividad('repeticiones', value),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 24),
            Row(
              children: [
                Text(
                  context.tr('instructions'),
                  style: TextStyle(
                    fontSize: 16,
                    color: ColoresTema.acento(context),
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: _agregarInstruccion,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(context.tr('add')),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_instrucciones.isEmpty)
              Text(
                context.tr('no_instructions_hint'),
                style: TextStyle(
                  color: ColoresTema.textoSecundario(context),
                  fontSize: 13,
                ),
              )
            else ...[
              Text(
                context.tr(
                  'total_instructions',
                  params: {
                    'sec': '${_suma((i) => i.tipo == _TipoInstruccion.tiempo)}',
                    'reps':
                        '${_suma((i) => i.tipo == _TipoInstruccion.repeticiones)}',
                  },
                ),
                style: TextStyle(
                  color: ColoresTema.acento(context),
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ..._instrucciones.asMap().entries.map(
                (entry) => _instruccionTile(entry.value, entry.key),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                Text(
                  context.tr('description'),
                  style: TextStyle(
                    fontSize: 16,
                    color: ColoresTema.acento(context),
                  ),
                ),
                const Spacer(),
                if (_editandoDescripcion)
                  IconButton(
                    onPressed: () {
                      setState(() => _editandoDescripcion = false);
                    },
                    icon: const Icon(Icons.visibility, size: 20),
                    tooltip: context.tr('preview'),
                    color: ColoresTema.acento(context),
                  )
                else
                  TextButton.icon(
                    onPressed: _editarDescripcion,
                    icon: const Icon(Icons.edit, size: 16),
                    label: Text(context.tr('edit')),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _editandoDescripcion ? null : _editarDescripcion,
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 80),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: ColoresTema.fondoPanel(context),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: ColoresTema.bordePanel(context)),
                ),
                child: _editandoDescripcion
                    ? TextFormField(
                        controller: _descriptionController,
                        focusNode: _descripcionFocus,
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: context.tr('write_markdown'),
                        ),
                        maxLines: null,
                      )
                    : (_descriptionController.text.trim().isEmpty
                          ? Text(
                              context.tr('no_description_hint'),
                              style: TextStyle(
                                color: ColoresTema.textoSecundario(context),
                              ),
                            )
                          : MarkdownBody(
                              data: _descriptionController.text,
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
            if (widget.rutina == null) ...[
              const SizedBox(height: 24),
              Text(
                context.tr(
                  'workouts_selected_count',
                  params: {'n': '${_workoutIds.length}'},
                ),
                style: TextStyle(
                  fontSize: 16,
                  color: ColoresTema.acento(context),
                ),
              ),
              const SizedBox(height: 8),
              Consumer<WorkoutService>(
                builder: (context, workoutService, _) {
                  if (workoutService.workouts.isEmpty) {
                    return Text(context.tr('no_workouts_tab_hint'));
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
            ],
            const SizedBox(height: 32),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF6B8E5A),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(
                context.tr('save_routine'),
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
