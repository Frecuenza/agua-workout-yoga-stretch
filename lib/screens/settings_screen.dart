import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../app_info.dart';

import '../services/app_config_service.dart';
import '../services/config_service.dart';
import '../services/theme_service.dart';
import '../services/update_service.dart';
import 'about_screen.dart';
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
          title: const Text('Descanso entre rutinas'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Segundos',
              suffixText: 'seg',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _guardar(context, config, controller.text),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => _guardar(context, config, controller.text),
              child: const Text('Guardar'),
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
          title: const Text('Intervalo de repeticiones'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Segundos entre repeticiones',
              suffixText: 'seg',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) =>
                _guardarIntervalo(context, config, controller.text),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () =>
                  _guardarIntervalo(context, config, controller.text),
              child: const Text('Guardar'),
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
          title: const Text('Segundos de conteo'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Avisar cuando queden',
              suffixText: 'seg',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) =>
                _guardarConteo(context, config, controller.text),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => _guardarConteo(context, config, controller.text),
              child: const Text('Guardar'),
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
          title: const Text('Lectura en voz alta'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Qué se lee en preparación y descansos:'),
              const SizedBox(height: 8),
              for (final modo in ModoLecturaVoz.values)
                RadioListTile<ModoLecturaVoz>(
                  title: Text(modo.etiqueta),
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
              child: const Text('Cancelar'),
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
              title: const Text('Detalle de las instrucciones'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Cuando «Leer instrucciones» está activo:'),
                  SwitchListTile(
                    title: const Text('Decir repeticiones'),
                    subtitle: const Text('Ej.: «Inhala, 5 repeticiones»'),
                    value: repeticiones,
                    onChanged: (value) {
                      setState(() => repeticiones = value);
                      config.setDecirRepeticiones(value);
                    },
                  ),
                  SwitchListTile(
                    title: const Text('Decir segundos'),
                    subtitle: const Text('Ej.: «Inhala, 30 segundos»'),
                    value: segundos,
                    onChanged: (value) {
                      setState(() => segundos = value);
                      config.setDecirSegundos(value);
                    },
                  ),
                  const Text(
                    'Si ambos están apagados, solo se lee el texto del paso.',
                  ),
                ],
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
              title: const Text('Velocidad de la voz'),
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
                  const Text(
                    '1.0× es la velocidad normal. Menos es más lento.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () {
                    config.setVelocidadVoz(valor);
                    Navigator.pop(context);
                  },
                  child: const Text('Guardar'),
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
      const SnackBar(content: Text('Buscando actualización...')),
    );
    final service = UpdateService();
    final info = await service.check(manifestUrl: config.updateManifestUrl);
    service.dispose();
    messenger.hideCurrentSnackBar();
    if (!context.mounted) return;
    if (info == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('No hay actualizaciones disponibles.')),
      );
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Actualización disponible: ${info.versionName}'),
        content: SelectableText(
          'Versión actual: ${AppInfo.versionName} (${AppInfo.versionCode})\n'
          'Nueva versión: ${info.versionName} (${info.versionCode})\n\n'
          '${info.notes.isEmpty ? 'Sin notas.' : info.notes}'
          '${info.sha256.isEmpty ? '' : '\n\nSHA-256 APK: ${info.sha256}'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Después'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              await _abrirUrl(context, info.apkUrl);
            },
            child: const Text('Descargar'),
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
        const SnackBar(content: Text('URL de descarga no válida.')),
      );
      return;
    }
    try {
      final ok = await _channel.invokeMethod<bool>('openUrl', {'url': url});
      if (ok == true) return;
    } catch (_) {}
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('No se pudo abrir: $url')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuración'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Consumer<ThemeService>(
            builder: (context, theme, _) {
              return SwitchListTile(
                title: const Text('Modo noche'),
                subtitle: const Text('Activa el tema oscuro de la app'),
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
                title: const Text('Descanso entre rutinas'),
                subtitle: Text(
                  'Valor global por defecto: ${config.descansoGlobalSegundos} seg',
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
                title: const Text('Intervalo de repeticiones'),
                subtitle: Text(
                  'Cada ${config.intervaloRepeticiones} seg: instrucciones y '
                  'rutinas por repeticiones',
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
                title: const Text('Segundos de conteo'),
                subtitle: Text(
                  'Aviso a ${config.segundosConteo} seg del final '
                  '(instrucciones, rutinas, preparación y descansos)',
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
                title: const Text('Lectura en voz alta'),
                subtitle: Text(config.modoLecturaVoz.etiqueta),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _editarLecturaVoz(context, config),
              );
            },
          ),
          Consumer<ConfigService>(
            builder: (context, config, _) {
              return SwitchListTile(
                secondary: const Icon(Icons.volume_up),
                title: const Text('Leer instrucciones'),
                subtitle: const Text('Lee el texto de cada paso al iniciarlo'),
                value: config.leerInstrucciones,
                onChanged: (value) => config.setLeerInstrucciones(value),
              );
            },
          ),
          Consumer<ConfigService>(
            builder: (context, config, _) {
              final detalles = <String>[];
              if (config.decirRepeticiones) detalles.add('repeticiones');
              if (config.decirSegundos) detalles.add('segundos');
              return ListTile(
                leading: const Icon(Icons.text_fields),
                title: const Text('Detalle de las instrucciones'),
                subtitle: Text(
                  detalles.isEmpty
                      ? 'Solo el texto de cada paso'
                      : 'Decir ${detalles.join(' y ')}',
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
                title: const Text('Velocidad de la voz'),
                subtitle: Text(
                  '${config.velocidadVoz.toStringAsFixed(1)}× '
                  '(preparación, descansos e instrucciones)',
                ),
                trailing: const Icon(Icons.edit),
                onTap: () => _editarVelocidadVoz(context, config),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.upload_file),
            title: const Text('Importar rutinas (CSV)'),
            subtitle: const Text('Carga masiva y vínculo con workouts'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ImportScreen()),
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.system_update),
            title: const Text('Buscar actualización'),
            subtitle: const Text('Comprueba si hay una versión nueva'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _buscarActualizacion(context),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Acerca de'),
            subtitle: const Text('Versión, web, privacidad y licencias'),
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
