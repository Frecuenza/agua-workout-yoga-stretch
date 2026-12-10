import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../app_info.dart';
import '../services/app_config_service.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const MethodChannel _channel = MethodChannel(
    'com.frecuenza.workout/app',
  );

  Future<void> _abrirUrl(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      return;
    }
    try {
      final ok = await _channel.invokeMethod<bool>('openUrl', {'url': url});
      if (ok == true) return;
    } catch (_) {
      // fallback abajo
    }
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Abrir enlace'),
        content: SelectableText(url),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: url));
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Copiar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final config = context.watch<AppConfigService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Acerca de')),
      body: ListView(
        children: [
          const SizedBox(height: 24),
          const Icon(
            Icons.self_improvement,
            size: 72,
            color: Color(0xFF6B8E5A),
          ),
          const SizedBox(height: 12),
          Text(
            AppInfo.appName,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Versión ${AppInfo.versionName} (${AppInfo.versionCode})',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.public),
            title: const Text('Sitio web'),
            subtitle: Text(config.websiteUrl),
            onTap: () => _abrirUrl(context, config.websiteUrl),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Política de privacidad'),
            subtitle: Text(config.privacyPolicyUrl),
            onTap: () => _abrirUrl(context, config.privacyPolicyUrl),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('Licencias de terceros'),
            subtitle: const Text('Librerías open source incluidas'),
            onTap: () {
              showLicensePage(
                context: context,
                applicationName: AppInfo.appName,
                applicationVersion:
                    '${AppInfo.versionName} (${AppInfo.versionCode})',
              );
            },
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Distribución directa (sin Google Play). Las actualizaciones se '
              'comprueban desde una URL configurable y se descargan en el navegador.',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
