import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/formatos.dart';
import '../../../charlas/presentation/providers/charlas_providers.dart';
import '../../../sync/sync_controller.dart';
import '../../domain/entities/asistencia.dart';
import '../providers/asistencia_providers.dart';
import '../widgets/estado_asistencia_chip.dart';

/// Historial del estudiante: horas acumuladas y estado de cada registro.
class HistorialView extends ConsumerWidget {
  const HistorialView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asistencias = ref.watch(misAsistenciasProvider);
    final resumen = ref.watch(resumenAsistenciasProvider);

    return RefreshIndicator(
      onRefresh: () => ref.read(syncControllerProvider.notifier).sincronizar(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _Resumen(resumen: resumen),
          const SizedBox(height: 16),
          ...asistencias.when(
            loading: () => [const Center(child: CircularProgressIndicator())],
            error: (e, _) => [Text(mensajeDeError(e))],
            data: (lista) => lista.isEmpty
                ? [
                    const SizedBox(height: 40),
                    const Icon(Icons.event_available_outlined, size: 48),
                    const SizedBox(height: 8),
                    const Text(
                      'Aún no registras asistencias.\nEscanea el QR del ponente en la próxima charla.',
                      textAlign: TextAlign.center,
                    ),
                  ]
                : [for (final a in lista) _ItemAsistencia(asistencia: a)],
          ),
        ],
      ),
    );
  }
}

class _Resumen extends StatelessWidget {
  const _Resumen({required this.resumen});
  final ResumenAsistencias resumen;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      color: tema.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Horas acumuladas (validadas)',
              style: tema.textTheme.labelLarge?.copyWith(color: tema.colorScheme.onPrimaryContainer),
            ),
            Text(
              formatoHoras(resumen.horasValidadas),
              style: tema.textTheme.displaySmall?.copyWith(
                color: tema.colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _Contador('Validadas', resumen.charlasValidadas, Colors.green.shade700),
                _Contador('En revisión', resumen.pendientes, Colors.orange.shade800),
                _Contador('Rechazadas', resumen.rechazadas, Colors.red.shade700),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Contador extends StatelessWidget {
  const _Contador(this.etiqueta, this.valor, this.color);
  final String etiqueta;
  final int valor;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            '$valor',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color),
          ),
          Text(etiqueta, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    ),
  );
}

class _ItemAsistencia extends ConsumerWidget {
  const _ItemAsistencia({required this.asistencia});
  final Asistencia asistencia;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final charla = ref.watch(charlaPorIdProvider(asistencia.charlaId));
    final metodo = asistencia.metodo == MetodoAsistencia.qr ? 'Código QR' : 'Comprobante';

    return Card(
      child: ListTile(
        onTap: charla == null ? null : () => context.push('/charla/${charla.id}'),
        leading: Icon(asistencia.metodo == MetodoAsistencia.qr ? Icons.qr_code_2 : Icons.attach_file),
        title: Text(charla?.titulo ?? asistencia.charlaId, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$metodo · ${formatoFechaHora(asistencia.registradoEn)}'
              '${charla != null ? ' · ${formatoHoras(charla.duracionHoras)}' : ''}',
            ),
            if (asistencia.errorSync != null)
              Text(asistencia.errorSync!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ),
        trailing: EstadoAsistenciaChip(asistencia: asistencia, compacto: true),
      ),
    );
  }
}
