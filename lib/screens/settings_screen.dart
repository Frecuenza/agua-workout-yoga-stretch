import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/theme_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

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
          const Divider(),
          // Espacio para futuras configuraciones
        ],
      ),
    );
  }
}
