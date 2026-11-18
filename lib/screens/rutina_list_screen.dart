import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/rutina_service.dart';
import '../services/workout_service.dart';
import '../models/rutina.dart';
import '../models/workout.dart';
import '../widgets/imagen_remota.dart';
import 'rutina_form_screen.dart';

class RutinaListScreen extends StatefulWidget {
  const RutinaListScreen({super.key});

  @override
  State<RutinaListScreen> createState() => _RutinaListScreenState();
}

class _RutinaListScreenState extends State<RutinaListScreen> {
  final _busquedaController = TextEditingController();
  String _query = '';
  final Set<String> _filtrosWorkoutIds = <String>{};
  bool _modoSeleccion = false;
  final Set<String> _seleccionadas = <String>{};

  @override
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  void _mostrarWorkouts(BuildContext context, Rutina r, WorkoutService ws) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Agregar "${r.nombre}" a workouts'),
          content: SizedBox(
            width: double.minPositive,
            child: Consumer<WorkoutService>(
              builder: (context, service, _) {
                if (service.workouts.isEmpty) {
                  return const Text('No hay workouts. Crea uno primero.');
                }
                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: service.workouts.map((w) {
                      final tiene = w.rutinaIds.contains(r.id);
                      return CheckboxListTile(
                        title: Text(w.nombre),
                        value: tiene,
                        onChanged: (bool? value) {
                          service.toggleRutina(w.id, r.id);
                        },
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Listo'),
            ),
          ],
        );
      },
    );
  }

  void _toggleSeleccion(String id, bool seleccionada) {
    setState(() {
      if (seleccionada) {
        _seleccionadas.add(id);
      } else {
        _seleccionadas.remove(id);
      }
    });
  }

  void _salirSeleccion() {
    setState(() {
      _modoSeleccion = false;
      _seleccionadas.clear();
    });
  }

  Future<bool> _confirmarEliminar(
    BuildContext context,
    String titulo,
    String mensaje,
  ) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(titulo),
          content: Text(mensaje),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );
    return confirmado ?? false;
  }

  Future<void> _eliminarRutina(
    Rutina r,
    RutinaService service,
    WorkoutService workouts,
  ) async {
    await workouts.removeRutinaEverywhere(r.id);
    await service.deleteRutina(r.id);
  }

  Future<void> _eliminarSeleccionadas(
    RutinaService service,
    WorkoutService workouts,
  ) async {
    final ids = _seleccionadas.toList();
    if (ids.isEmpty) return;
    final confirmado = await _confirmarEliminar(
      context,
      'Eliminar ${ids.length} ${ids.length == 1 ? 'rutina' : 'rutinas'}',
      '¿Eliminar las rutinas seleccionadas? También se quitarán de todos '
          'los workouts. Esta acción no se puede deshacer.',
    );
    if (!confirmado || !mounted) return;
    await workouts.removeRutinasEverywhere(ids);
    await service.deleteRutinas(ids);
    _salirSeleccion();
  }

  void _mostrarWorkoutsMulti(BuildContext context, WorkoutService ws) {
    final seleccionados = <String>{};
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                'Agregar ${_seleccionadas.length} ${_seleccionadas.length == 1 ? 'rutina' : 'rutinas'} a workouts',
              ),
              content: SizedBox(
                width: double.minPositive,
                child: ws.workouts.isEmpty
                    ? const Text('No hay workouts. Crea uno primero.')
                    : SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: ws.workouts.map((w) {
                            final marcado = seleccionados.contains(w.id);
                            return CheckboxListTile(
                              title: Text(w.nombre),
                              subtitle: Text('${w.rutinaIds.length} rutinas'),
                              value: marcado,
                              onChanged: (bool? value) {
                                setDialogState(() {
                                  if (value == true) {
                                    seleccionados.add(w.id);
                                  } else {
                                    seleccionados.remove(w.id);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                      ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: seleccionados.isEmpty
                      ? null
                      : () {
                          for (final wid in seleccionados) {
                            ws.addRutinas(wid, _seleccionadas.toList());
                          }
                          Navigator.pop(context);
                          _salirSeleccion();
                        },
                  child: const Text('Agregar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _mostrarFiltros(BuildContext context, List<Workout> workouts) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Filtrar por workouts',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF6B8E5A),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setModalState(() => _filtrosWorkoutIds.clear());
                            setState(() {});
                          },
                          child: const Text('Limpiar'),
                        ),
                      ],
                    ),
                  ),
                  if (workouts.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('No hay workouts. Crea uno primero.'),
                    )
                  else
                    ...workouts.map(
                      (w) => CheckboxListTile(
                        title: Text(w.nombre),
                        subtitle: Text('${w.rutinaIds.length} rutinas'),
                        value: _filtrosWorkoutIds.contains(w.id),
                        onChanged: (bool? value) {
                          setModalState(() {
                            if (value == true) {
                              _filtrosWorkoutIds.add(w.id);
                            } else {
                              _filtrosWorkoutIds.remove(w.id);
                            }
                          });
                          setState(() {});
                        },
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF6B8E5A),
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: const Text('Aplicar'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // Determina si una rutina coincide con la búsqueda (por nombre de rutina o de workout)
  bool _coincide(Rutina r, List<Workout> workouts) {
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    if (r.nombre.toLowerCase().contains(q)) return true;
    return workouts.any(
      (w) => w.rutinaIds.contains(r.id) && w.nombre.toLowerCase().contains(q),
    );
  }

  List<Rutina> _filtrar(List<Rutina> rutinas, List<Workout> workouts) {
    return rutinas.where((r) {
      if (_filtrosWorkoutIds.isNotEmpty) {
        final pertenece = workouts.any(
          (w) =>
              _filtrosWorkoutIds.contains(w.id) && w.rutinaIds.contains(r.id),
        );
        if (!pertenece) return false;
      }
      return _coincide(r, workouts);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 0,
        backgroundColor: const Color(0xFF6B8E5A),
      ),
      body: Consumer2<RutinaService, WorkoutService>(
        builder: (context, service, workoutService, child) {
          final rutinas = service.rutinas;
          final workouts = workoutService.workouts;
          final filtradas = _filtrar(rutinas, workouts);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _busquedaController,
                        onChanged: (v) => setState(() => _query = v.trim()),
                        decoration: InputDecoration(
                          hintText: 'Buscar rutina o workout...',
                          prefixIcon: const Icon(
                            Icons.search,
                            color: Color(0xFF8B7355),
                          ),
                          suffixIcon: _query.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    _busquedaController.clear();
                                    setState(() => _query = '');
                                  },
                                )
                              : null,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Badge(
                      isLabelVisible: _filtrosWorkoutIds.isNotEmpty,
                      label: Text('${_filtrosWorkoutIds.length}'),
                      backgroundColor: const Color(0xFF6B8E5A),
                      child: IconButton(
                        onPressed: () => _mostrarFiltros(context, workouts),
                        icon: const Icon(Icons.filter_list),
                        tooltip: 'Filtrar por workouts',
                        color: _filtrosWorkoutIds.isNotEmpty
                            ? const Color(0xFF6B8E5A)
                            : null,
                        padding: const EdgeInsets.all(12),
                        constraints: const BoxConstraints(),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Badge(
                      isLabelVisible:
                          _modoSeleccion && _seleccionadas.isNotEmpty,
                      label: Text('${_seleccionadas.length}'),
                      backgroundColor: const Color(0xFF6B8E5A),
                      child: IconButton(
                        onPressed: _modoSeleccion
                            ? _salirSeleccion
                            : () => setState(() {
                                _modoSeleccion = true;
                                _seleccionadas.clear();
                              }),
                        icon: Icon(
                          _modoSeleccion ? Icons.close : Icons.checklist,
                        ),
                        tooltip: _modoSeleccion
                            ? 'Cancelar selección'
                            : 'Seleccionar rutinas',
                        color: _modoSeleccion ? const Color(0xFF6B8E5A) : null,
                        padding: const EdgeInsets.all(12),
                        constraints: const BoxConstraints(),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: rutinas.isEmpty
                    ? const Center(child: Text('No hay rutinas. ¡Crea una!'))
                    : filtradas.isEmpty
                    ? const Center(child: Text('No se encontraron rutinas.'))
                    : ReorderableListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: filtradas.length,
                        buildDefaultDragHandles: false,
                        onReorder: (oldIndex, newIndex) {
                          if (_modoSeleccion) return;
                          if (newIndex > oldIndex) newIndex -= 1;
                          final nuevoOrden = filtradas
                              .map((r) => r.id)
                              .toList();
                          final id = nuevoOrden.removeAt(oldIndex);
                          nuevoOrden.insert(newIndex, id);
                          service.reorderRutinas(nuevoOrden);
                        },
                        itemBuilder: (context, index) {
                          final r = filtradas[index];
                          return Dismissible(
                            key: ValueKey(r.id),
                            direction: _modoSeleccion
                                ? DismissDirection.none
                                : DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              color: Theme.of(context).colorScheme.error,
                              child: const Icon(
                                Icons.delete,
                                color: Colors.white,
                              ),
                            ),
                            confirmDismiss: (_) async {
                              return _confirmarEliminar(
                                context,
                                'Eliminar rutina',
                                '¿Eliminar "${r.nombre}"? También se quitará '
                                    'de todos los workouts. Esta acción no se '
                                    'puede deshacer.',
                              );
                            },
                            onDismissed: (_) {
                              _eliminarRutina(
                                r,
                                context.read<RutinaService>(),
                                context.read<WorkoutService>(),
                              );
                            },
                            child: Card(
                              margin: const EdgeInsets.only(bottom: 16),
                              child: ListTile(
                                leading: _modoSeleccion
                                    ? Checkbox(
                                        value: _seleccionadas.contains(r.id),
                                        onChanged: (bool? value) =>
                                            _toggleSeleccion(
                                              r.id,
                                              value ?? false,
                                            ),
                                      )
                                    : Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          ReorderableDragStartListener(
                                            index: index,
                                            child: const Padding(
                                              padding: EdgeInsets.only(
                                                right: 8,
                                              ),
                                              child: Icon(
                                                Icons.drag_indicator,
                                                color: Color(0xFF8B7355),
                                              ),
                                            ),
                                          ),
                                          r.fotoPath != null &&
                                                  r.fotoPath!.isNotEmpty
                                              ? ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  child: ImagenRemota(
                                                    url: r.fotoPath!,
                                                    width: 48,
                                                    height: 48,
                                                    fallback: const Icon(
                                                      Icons.broken_image,
                                                      color: Color(0xFF8B7355),
                                                    ),
                                                  ),
                                                )
                                              : const Icon(
                                                  Icons.fitness_center,
                                                  color: Color(0xFF8B7355),
                                                ),
                                        ],
                                      ),
                                title: Text(r.nombre),
                                subtitle: Text(
                                  [
                                    if (r.duracion > 0) '${r.duracion} seg',
                                    if (r.repeticiones > 0)
                                      '${r.repeticiones} rep',
                                  ].join(' · '),
                                ),
                                trailing: !_modoSeleccion
                                    ? IconButton(
                                        icon: const Icon(
                                          Icons.add_circle_outline,
                                        ),
                                        tooltip: 'Agregar a workout',
                                        onPressed: () => _mostrarWorkouts(
                                          context,
                                          r,
                                          workoutService,
                                        ),
                                      )
                                    : null,
                                onTap: _modoSeleccion
                                    ? () => _toggleSeleccion(
                                        r.id,
                                        !_seleccionadas.contains(r.id),
                                      )
                                    : () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                RutinaFormScreen(rutina: r),
                                          ),
                                        );
                                      },
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: _modoSeleccion
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingActionButton.extended(
                  heroTag: 'eliminar_rutinas',
                  backgroundColor: Theme.of(context).colorScheme.error,
                  foregroundColor: Colors.white,
                  onPressed: _seleccionadas.isEmpty
                      ? null
                      : () => _eliminarSeleccionadas(
                          context.read<RutinaService>(),
                          context.read<WorkoutService>(),
                        ),
                  icon: const Icon(Icons.delete),
                  label: const Text('Eliminar rutinas'),
                ),
                const SizedBox(width: 8),
                FloatingActionButton.extended(
                  heroTag: 'agregar_workouts',
                  backgroundColor: const Color(0xFF6B8E5A),
                  foregroundColor: Colors.white,
                  onPressed: _seleccionadas.isEmpty
                      ? null
                      : () => _mostrarWorkoutsMulti(
                          context,
                          context.read<WorkoutService>(),
                        ),
                  icon: const Icon(Icons.playlist_add),
                  label: const Text('Agregar a workouts'),
                ),
              ],
            )
          : FloatingActionButton(
              backgroundColor: const Color(0xFF6B8E5A),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RutinaFormScreen()),
                );
              },
              child: const Icon(Icons.add),
            ),
    );
  }
}
