import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../app_info.dart';

import '../services/app_config_service.dart';
import '../services/config_service.dart';
import '../services/theme_service.dart';
import '../services/update_service.dart';
import 'about_screen.dart';
import '../l10n/app_strings.dart';
import '../l10n/locale_service.dart';
import 'import_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _editarDescanso(BuildContext context, ConfigService config) {
    final controller = TextEditingController(
      text: '${config.descansoGlobalSegundos}',
    );
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(context.tr('rest_dialog_title')),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: InputDecoration(
              labelText: context.tr('rest_seconds_label'),
              suffixText: context.tr('seconds_short'),
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) => _guardar(context, config, controller.text),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.tr('cancel')),
            ),
            FilledButton(
              onPressed: () => _guardar(context, config, controller.text),
              child: Text(context.tr('save')),
            ),
          ],
        );
      },
    );
  }

  void _editarIntervalo(BuildContext context, ConfigService config) {
    final controller = TextEditingController(
      text: '${config.intervaloRepeticiones}',
    );
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(context.tr('interval_dialog_title')),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: InputDecoration(
              labelText: context.tr('interval_seconds_label'),
              suffixText: context.tr('seconds_short'),
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) =>
                _guardarIntervalo(context, config, controller.text),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.tr('cancel')),
            ),
            FilledButton(
              onPressed: () =>
                  _guardarIntervalo(context, config, controller.text),
              child: Text(context.tr('save')),
            ),
          ],
        );
      },
    );
  }

  void _guardarIntervalo(
    BuildContext context,
    ConfigService config,
    String texto,
  ) {
    final valor = int.tryParse(texto.trim()) ?? config.intervaloRepeticiones;
    config.setIntervaloRepeticiones(valor);
    Navigator.pop(context);
  }

  void _editarConteo(BuildContext context, ConfigService config) {
    final controller = TextEditingController(text: '${config.segundosConteo}');
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(context.tr('countdown_dialog_title')),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: InputDecoration(
              labelText: context.tr('countdown_label'),
              suffixText: context.tr('seconds_short'),
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) =>
                _guardarConteo(context, config, controller.text),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.tr('cancel')),
            ),
            FilledButton(
              onPressed: () => _guardarConteo(context, config, controller.text),
              child: Text(context.tr('save')),
            ),
          ],
        );
      },
    );
  }

  void _guardarConteo(
    BuildContext context,
    ConfigService config,
    String texto,
  ) {
    final valor = int.tryParse(texto.trim()) ?? config.segundosConteo;
    config.setSegundosConteo(valor);
    Navigator.pop(context);
  }

  void _editarLecturaVoz(BuildContext context, ConfigService config) {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(context.tr('voice_dialog_title')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.tr('voice_dialog_sub')),
              const SizedBox(height: 8),
              for (final modo in ModoLecturaVoz.values)
                RadioListTile<ModoLecturaVoz>(
                  title: Text(
                    modo.etiqueta(context.read<LocaleService>().language),
                  ),
                  value: modo,
                  groupValue: config.modoLecturaVoz,
                  onChanged: (value) {
                    if (value != null) config.setModoLecturaVoz(value);
                    Navigator.pop(context);
                  },
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.tr('cancel')),
            ),
          ],
        );
      },
    );
  }

  void _editarDetalleInstrucciones(BuildContext context, ConfigService config) {
    showDialog<void>(
      context: context,
      builder: (context) {
        var repeticiones = config.decirRepeticiones;
        var segundos = config.decirSegundos;
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(context.tr('instruction_detail_title')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('instruction_detail_sub')),
                  SwitchListTile(
                    title: Text(context.tr('say_repetitions')),
                    subtitle: Text(context.tr('say_repetitions_sub')),
                    value: repeticiones,
                    onChanged: (value) {
                      setState(() => repeticiones = value);
                      config.setDecirRepeticiones(value);
                    },
                  ),
                  SwitchListTile(
                    title: Text(context.tr('say_seconds')),
                    subtitle: Text(context.tr('say_seconds_sub')),
                    value: segundos,
                    onChanged: (value) {
                      setState(() => segundos = value);
                      config.setDecirSegundos(value);
                    },
                  ),
                  Text(context.tr('instruction_detail_hint')),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.tr('ready')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _editarVelocidadVoz(BuildContext context, ConfigService config) {
    var valor = config.velocidadVoz;
    showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(context.tr('voice_speed_dialog_title')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${valor.toStringAsFixed(1)}×',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  Slider(
                    value: valor,
                    min: ConfigService.velocidadVozMinima,
                    max: ConfigService.velocidadVozMaxima,
                    divisions: 10,
                    label: '${valor.toStringAsFixed(1)}×',
                    onChanged: (nuevo) => setState(() => valor = nuevo),
                  ),
                  Text(
                    context.tr('voice_speed_hint'),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.tr('cancel')),
                ),
                FilledButton(
                  onPressed: () {
                    config.setVelocidadVoz(valor);
                    Navigator.pop(context);
                  },
                  child: Text(context.tr('save')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _guardar(BuildContext context, ConfigService config, String texto) {
    final valor = int.tryParse(texto.trim()) ?? config.descansoGlobalSegundos;
    config.setDescansoGlobalSegundos(valor);
    Navigator.pop(context);
  }

  Future<void> _buscarActualizacion(BuildContext context) async {
    final config = context.read<AppConfigService>();
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(content: Text(context.tr('checking_update'))),
    );
    final service = UpdateService();
    final info = await service.check(manifestUrl: config.updateManifestUrl);
    service.dispose();
    messenger.hideCurrentSnackBar();
    if (!context.mounted) return;
    if (info == null) {
      messenger.showSnackBar(SnackBar(content: Text(context.tr('no_updates'))));
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          context.tr('update_available', params: {'version': info.versionName}),
        ),
        content: SelectableText(
          '${context.tr('update_current_version', params: {'version': AppInfo.versionName, 'code': '${AppInfo.versionCode}'})}\n'
          '${context.tr('update_new_version', params: {'version': info.versionName, 'code': '${info.versionCode}'})}\n\n'
          '${info.notes.isEmpty ? context.tr('no_notes') : info.notes}'
          '${info.sha256.isEmpty ? '' : '\n\nSHA-256 APK: ${info.sha256}'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('update_later')),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              await _abrirUrl(context, info.apkUrl);
            },
            child: Text(context.tr('download')),
          ),
        ],
      ),
    );
  }

  static const _channel = MethodChannel('com.frecuenza.workout/app');

  Future<void> _abrirUrl(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('invalid_download_url'))),
      );
      return;
    }
    try {
      final ok = await _channel.invokeMethod<bool>('openUrl', {'url': url});
      if (ok == true) return;
    } catch (_) {}
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.tr('could_not_open_url', params: {'url': url})),
      ),
    );
  }

  void _editarIdioma(BuildContext context, LocaleService localeService) {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(context.tr('language_dialog_title')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final option in AppLanguageOption.values)
                RadioListTile<AppLanguageOption>(
                  title: Text(option.label(localeService.language)),
                  value: option,
                  groupValue: localeService.option,
                  onChanged: (value) {
                    if (value != null) {
                      localeService.setOption(value);
                    }
                    Navigator.pop(context);
                  },
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.tr('cancel')),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('settings_title')),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Consumer<LocaleService>(
            builder: (context, localeService, _) {
              return ListTile(
                leading: const Icon(Icons.language),
                title: Text(context.tr('language')),
                subtitle: Text(
                  localeService.option.label(localeService.language),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _editarIdioma(context, localeService),
              );
            },
          ),
          Consumer<ThemeService>(
            builder: (context, theme, _) {
              return SwitchListTile(
                title: Text(context.tr('dark_mode')),
                subtitle: Text(context.tr('dark_mode_sub')),
                secondary: const Icon(Icons.dark_mode),
                value: theme.modoNoche,
                onChanged: (value) => theme.setModoNoche(value),
              );
            },
          ),
          Consumer<ConfigService>(
            builder: (context, config, _) {
              return ListTile(
                leading: const Icon(Icons.self_improvement),
                title: Text(context.tr('rest_between_routines')),
                subtitle: Text(
                  context.tr(
                    'rest_default_value',
                    params: {'n': '${config.descansoGlobalSegundos}'},
                  ),
                ),
                trailing: const Icon(Icons.edit),
                onTap: () => _editarDescanso(context, config),
              );
            },
          ),
          Consumer<ConfigService>(
            builder: (context, config, _) {
              return ListTile(
                leading: const Icon(Icons.repeat),
                title: Text(context.tr('repetition_interval')),
                subtitle: Text(
                  context.tr(
                    'repetition_interval_value',
                    params: {'n': '${config.intervaloRepeticiones}'},
                  ),
                ),
                trailing: const Icon(Icons.edit),
                onTap: () => _editarIntervalo(context, config),
              );
            },
          ),
          Consumer<ConfigService>(
            builder: (context, config, _) {
              return ListTile(
                leading: const Icon(Icons.countertops),
                title: Text(context.tr('countdown_seconds')),
                subtitle: Text(
                  context.tr(
                    'countdown_seconds_value',
                    params: {'n': '${config.segundosConteo}'},
                  ),
                ),
                trailing: const Icon(Icons.edit),
                onTap: () => _editarConteo(context, config),
              );
            },
          ),
          Consumer<ConfigService>(
            builder: (context, config, _) {
              return ListTile(
                leading: const Icon(Icons.record_voice_over),
                title: Text(context.tr('voice_reading')),
                subtitle: Text(
                  config.modoLecturaVoz.etiqueta(
                    context.read<LocaleService>().language,
                  ),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _editarLecturaVoz(context, config),
              );
            },
          ),
          Consumer<ConfigService>(
            builder: (context, config, _) {
              return SwitchListTile(
                secondary: const Icon(Icons.volume_up),
                title: Text(context.tr('read_instructions')),
                subtitle: Text(context.tr('read_instructions_sub')),
                value: config.leerInstrucciones,
                onChanged: (value) => config.setLeerInstrucciones(value),
              );
            },
          ),
          Consumer<ConfigService>(
            builder: (context, config, _) {
              final detalles = <String>[];
              if (config.decirRepeticiones) {
                detalles.add(context.tr('detail_word_reps'));
              }
              if (config.decirSegundos) {
                detalles.add(context.tr('detail_word_seconds'));
              }
              return ListTile(
                leading: const Icon(Icons.text_fields),
                title: Text(context.tr('instruction_detail')),
                subtitle: Text(
                  detalles.isEmpty
                      ? context.tr('detail_only_text')
                      : context.tr(
                          'detail_say',
                          params: {'items': detalles.join(' y ')},
                        ),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _editarDetalleInstrucciones(context, config),
              );
            },
          ),
          Consumer<ConfigService>(
            builder: (context, config, _) {
              return ListTile(
                leading: const Icon(Icons.speed),
                title: Text(context.tr('voice_speed')),
                subtitle: Text(
                  context.tr(
                    'voice_speed_subtitle',
                    params: {'n': config.velocidadVoz.toStringAsFixed(1)},
                  ),
                ),
                trailing: const Icon(Icons.edit),
                onTap: () => _editarVelocidadVoz(context, config),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.upload_file),
            title: Text(context.tr('import_routines_csv')),
            subtitle: Text(context.tr('import_routines_csv_sub')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ImportScreen()),
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.system_update),
            title: Text(context.tr('check_update')),
            subtitle: Text(context.tr('check_update_sub')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _buscarActualizacion(context),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(context.tr('about')),
            subtitle: Text(context.tr('about_sub')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AboutScreen()),
            ),
          ),
        ],
      ),
    );
  }
}
