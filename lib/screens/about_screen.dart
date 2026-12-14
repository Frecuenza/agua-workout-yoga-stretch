import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../app_info.dart';
import '../l10n/app_strings.dart';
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
        title: Text(context.tr('open_link')),
        content: SelectableText(url),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: url));
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(context.tr('copy')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('close')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final config = context.watch<AppConfigService>();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('about_title'))),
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
            context.tr(
              'version_label',
              params: {
                'version': AppInfo.versionName,
                'code': '${AppInfo.versionCode}',
              },
            ),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.public),
            title: Text(context.tr('website')),
            subtitle: Text(config.websiteUrl),
            onTap: () => _abrirUrl(context, config.websiteUrl),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(context.tr('privacy_policy')),
            subtitle: Text(config.privacyPolicyUrl),
            onTap: () => _abrirUrl(context, config.privacyPolicyUrl),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(context.tr('third_party_licenses')),
            subtitle: Text(context.tr('third_party_licenses_sub')),
            onTap: () {
              showLicensePage(
                context: context,
                applicationName: AppInfo.appName,
                applicationVersion:
                    '${AppInfo.versionName} (${AppInfo.versionCode})',
              );
            },
          ),
        ],
      ),
    );
  }
}
