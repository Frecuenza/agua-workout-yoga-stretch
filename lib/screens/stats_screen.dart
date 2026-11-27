import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/estadisticas_service.dart';
import '../utils/colores_tema.dart';

/// Panel minimalista de progreso: volumen, constancia e historial reciente.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stats'),
        backgroundColor: const Color(0xFF6B8E5A),
        foregroundColor: Colors.white,
      ),
      body: Consumer<EstadisticasService>(
        builder: (context, stats, _) {
          if (stats.totalWorkouts == 0) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.bar_chart,
                      size: 64,
                      color: ColoresTema.textoSecundario(context),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Todavía no hay estadísticas',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Completá un workout y acá vas a ver tu progreso.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: ColoresTema.textoSecundario(context),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final conteos = stats.conteoUltimos7Dias();
          final maximo = conteos.fold<int>(0, (m, c) => c > m ? c : m);
          final etiquetas = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _Tarjeta(
                        valor: '${stats.totalWorkouts}',
                        etiqueta: 'Workouts',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _Tarjeta(
                        valor: '${stats.totalMinutos}',
                        etiqueta: 'Minutos',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _Tarjeta(
                        valor: '${stats.rachaActual}',
                        etiqueta: 'Racha (días)',
                        detalle: 'Mejor: ${stats.mejorRacha}',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _Tarjeta(
                        valor: '${stats.estaSemana}',
                        etiqueta: 'Últimos 7 días',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Constancia',
                  style: TextStyle(
                    fontSize: 16,
                    color: ColoresTema.acento(context),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: List.generate(7, (i) {
                        final altura = maximo == 0
                            ? 8.0
                            : 8.0 + (conteos[i] / maximo) * 56.0;
                        return Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Container(
                                height: altura,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: conteos[i] > 0
                                      ? const Color(0xFF6B8E5A)
                                      : ColoresTema.bordePanel(context),
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                etiquetas[i],
                                style: TextStyle(
                                  fontSize: 12,
                                  color: ColoresTema.textoSecundario(context),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Workouts realizados',
                  style: TextStyle(
                    fontSize: 16,
                    color: ColoresTema.acento(context),
                  ),
                ),
                const SizedBox(height: 8),
                ...stats.registros
                    .take(20)
                    .map(
                      (registro) => Card(
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFF6B8E5A),
                            child: Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                          title: Text(registro.nombre),
                          subtitle: Text(
                            '${_fechaCorta(registro.fecha)} · '
                            '${registro.rutinas} rut · '
                            '${registro.duracionSegundos ~/ 60} min',
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _fechaCorta(DateTime fecha) =>
      '${fecha.day.toString().padLeft(2, '0')}/'
      '${fecha.month.toString().padLeft(2, '0')}';
}

class _Tarjeta extends StatelessWidget {
  final String valor;
  final String etiqueta;
  final String? detalle;

  const _Tarjeta({required this.valor, required this.etiqueta, this.detalle});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              valor,
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              etiqueta,
              style: TextStyle(color: ColoresTema.textoSecundario(context)),
            ),
            if (detalle != null)
              Text(
                detalle!,
                style: TextStyle(
                  fontSize: 12,
                  color: ColoresTema.textoSecundario(context),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
