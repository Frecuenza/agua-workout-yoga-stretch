import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/csv_import_service.dart';
import '../services/rutina_service.dart';
import '../services/workout_service.dart';

class ImportScreen extends StatefulWidget {
  const ImportScreen({super.key});

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  bool _actualizar = false;
  bool _importando = false;
  CsvImportResult? _resultado;
  String? _error;

  Future<void> _seleccionarArchivo() async {
    setState(() {
      _importando = true;
      _error = null;
      _resultado = null;
    });

    try {
      final archivo = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['csv', 'txt'],
      );
      if (archivo == null) {
        setState(() => _importando = false);
        return;
      }
      final bytes = await archivo.readAsBytes();
      final contenido = utf8.decode(bytes, allowMalformed: true);
      final service = CsvImportService(
        context.read<RutinaService>(),
        context.read<WorkoutService>(),
      );
      final resultado = await service.importar(
        contenido,
        actualizarExistentes: _actualizar,
      );
      if (!mounted) return;
      setState(() {
        _resultado = resultado;
        _importando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Error al importar: $e';
        _importando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Importar rutinas (CSV)'),
        backgroundColor: theme.colorScheme.inversePrimary,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Formato del archivo',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Se importan rutinas. Los workouts se vinculan por nombre '
                    '(si no existen, se crean). Encabezado opcional:',
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const SelectableText(
                      CsvImportService.formato,
                      style: TextStyle(fontFamily: 'monospace', fontSize: 13),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Ejemplo (los campos con comas van entre comillas):',
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const SelectableText(
                      'nombre,duracion,unidad,repeticiones,foto,descripcion,workout,instrucciones\n'
                      'Postura del gato,30,seg,0,https://ejemplo.com/gato.png,"Estira la columna, suave",Yoga matutino,\n'
                      'Respiración,,,,,"Inhala y exhala",Yoga matutino,"Inhala::seg::10|Exhala::seg::20|Repite::rep::5"',
                      style: TextStyle(fontFamily: 'monospace', fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Instrucciones: texto::seg::10 o texto::rep::5, separadas '
                    'con | en un solo campo. Si hay instrucciones, se ignoran '
                    'duración y repeticiones de la rutina.\n'
                    'Varios workouts en una misma rutina: separalos con | o ;. '
                    'Unidad: min o seg (por defecto min). '
                    'El nombre de la rutina se usa para detectar duplicados.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rutinas que ya existen',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('Omitir')),
                      ButtonSegment(value: true, label: Text('Actualizar')),
                    ],
                    selected: {_actualizar},
                    onSelectionChanged: _importando
                        ? null
                        : (selection) =>
                              setState(() => _actualizar = selection.first),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _actualizar
                        ? 'Se sobrescriben los datos de la rutina con el mismo nombre.'
                        : 'Se conserva la rutina existente. Igual se vincula a los workouts indicados.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _importando ? null : _seleccionarArchivo,
            icon: _importando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.upload_file),
            label: Text(
              _importando ? 'Importando...' : 'Seleccionar archivo CSV',
            ),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          if (_resultado != null) ...[
            const SizedBox(height: 16),
            Card(
              color: theme.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Importación finalizada',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('Rutinas creadas: ${_resultado!.creadas}'),
                    Text('Rutinas actualizadas: ${_resultado!.actualizadas}'),
                    Text('Rutinas omitidas: ${_resultado!.omitidas}'),
                    Text('Workouts creados: ${_resultado!.workoutsCreados}'),
                    Text('Vínculos con workouts: ${_resultado!.vinculaciones}'),
                    if (_resultado!.hayErrores) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Errores (${_resultado!.errores.length}):',
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                      const SizedBox(height: 4),
                      ..._resultado!.errores.map(
                        (e) => Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text('• $e', style: theme.textTheme.bodySmall),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
