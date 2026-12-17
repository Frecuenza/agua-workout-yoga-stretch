import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/app_strings.dart';
import '../l10n/locale_service.dart';
import '../services/csv_export_service.dart';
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
  bool _borrarExistentes = false;
  bool _importando = false;
  bool _exportando = false;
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

      if (_borrarExistentes) {
        final confirmado = await showDialog<bool>(
          context: context,
          builder: (context) {
            return AlertDialog(
              title: Text(context.tr('delete_existing_confirm_title')),
              content: Text(context.tr('delete_existing_confirm_body')),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(context.tr('cancel')),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.error,
                  ),
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(context.tr('delete_and_import')),
                ),
              ],
            );
          },
        );
        if (!mounted) return;
        if (confirmado != true) {
          setState(() => _importando = false);
          return;
        }
      }

      final lang = context.read<LocaleService>().language;
      final service = CsvImportService(
        context.read<RutinaService>(),
        context.read<WorkoutService>(),
        text: (key, {params = const {}}) =>
            AppStrings.trLang(lang, key, params: params),
      );
      final resultado = await service.importar(
        contenido,
        actualizarExistentes: _actualizar,
        borrarExistentes: _borrarExistentes,
      );
      if (!mounted) return;
      setState(() {
        _resultado = resultado;
        _importando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = context.tr('import_error', params: {'error': '$e'});
        _importando = false;
      });
    }
  }

  Future<void> _exportarCsv() async {
    setState(() => _exportando = true);
    try {
      final rutinas = context.read<RutinaService>().rutinas;
      final workouts = context.read<WorkoutService>().workouts;
      if (rutinas.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('export_csv_empty'))),
        );
        return;
      }

      final csv = CsvExportService.exportar(rutinas: rutinas, workouts: workouts);
      final archivo = XFile.fromData(
        utf8.encode(csv),
        mimeType: 'text/csv',
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [archivo],
          fileNameOverrides: ['agua-rutinas.csv'],
          subject: context.tr('export_csv_subject'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr('export_csv_error', params: {'error': '$e'}),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _exportando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('import_title')),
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
                    context.tr('file_format'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(context.tr('file_format_desc')),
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
                  Text(context.tr('example')),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const SelectableText(
                      'nombre,duracion (seg),repeticiones,foto,descripcion,workout,instrucciones\n'
                      'Postura del gato,30,0,https://ejemplo.com/gato.png,"Estira la columna, suave",Yoga matutino,\n'
                      'Respiración,,,,"Inhala y exhala",Yoga matutino,"Inhala:seg:10|Exhala:seg:20|Repite:rep:5"',
                      style: TextStyle(fontFamily: 'monospace', fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(context.tr('import_instructions_note')),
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
                    context.tr('existing_routines'),
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(
                        value: false,
                        label: Text(context.tr('skip')),
                      ),
                      ButtonSegment(
                        value: true,
                        label: Text(context.tr('update')),
                      ),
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
                        ? context.tr('update_existing_desc')
                        : context.tr('skip_existing_desc'),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: SwitchListTile(
              title: Text(context.tr('delete_existing')),
              subtitle: Text(context.tr('delete_existing_sub')),
              value: _borrarExistentes,
              onChanged: _importando
                  ? null
                  : (value) => setState(() => _borrarExistentes = value),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('export_csv_title'),
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.tr('export_csv_desc'),
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _exportando ? null : _exportarCsv,
                    icon: _exportando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.ios_share),
                    label: Text(
                      _exportando
                          ? context.tr('exporting_csv')
                          : context.tr('export_csv_button'),
                    ),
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
              _importando
                  ? context.tr('importing')
                  : context.tr('select_csv_file'),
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
                      context.tr('import_finished'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.tr(
                        'routines_deleted',
                        params: {'n': '${_resultado!.rutinasEliminadas}'},
                      ),
                    ),
                    Text(
                      context.tr(
                        'routines_created',
                        params: {'n': '${_resultado!.creadas}'},
                      ),
                    ),
                    Text(
                      context.tr(
                        'routines_updated',
                        params: {'n': '${_resultado!.actualizadas}'},
                      ),
                    ),
                    Text(
                      context.tr(
                        'routines_skipped',
                        params: {'n': '${_resultado!.omitidas}'},
                      ),
                    ),
                    Text(
                      context.tr(
                        'workouts_created',
                        params: {'n': '${_resultado!.workoutsCreados}'},
                      ),
                    ),
                    Text(
                      context.tr(
                        'workout_links',
                        params: {'n': '${_resultado!.vinculaciones}'},
                      ),
                    ),
                    if (_resultado!.hayErrores) ...[
                      const SizedBox(height: 12),
                      Text(
                        context.tr(
                          'errors_count',
                          params: {'n': '${_resultado!.errores.length}'},
                        ),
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
