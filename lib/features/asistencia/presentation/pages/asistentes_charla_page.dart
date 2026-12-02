import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/descargas.dart';
import '../../../charlas/domain/entities/charla.dart';
import '../../../charlas/presentation/providers/charlas_providers.dart';
import '../../data/services/reporte_asistentes_csv.dart';
import '../../domain/entities/asistencia.dart';
import '../providers/asistencia_providers.dart';
import '../widgets/item_asistente.dart';

/// Reporte del administrador: alumnos asistentes y validación de comprobantes.
class AsistentesCharlaPage extends ConsumerWidget {
  const AsistentesCharlaPage({super.key, required this.charlaId});
  final String charlaId;

  Future<void> _exportar(BuildContext context, Charla? charla, List<AsistenteCharla> lista) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final guardado = await guardarArchivo(
        nombre: ReporteAsistentesCsv.nombreArchivo(charla, charlaId),
        bytes: ReporteAsistentesCsv.bytes(lista),
        mimeType: 'text/csv',
      );
      if (guardado) {
        messenger.showSnackBar(SnackBar(content: Text('Reporte exportado (${lista.length} asistente(s))')));
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('No se pudo exportar: ${mensajeDeError(e)}')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final charla = ref.watch(charlaPorIdProvider(charlaId));
    final asistentes = ref.watch(asistentesDeCharlaProvider(charlaId));
    // Si llega una asistencia nueva en tiempo real, recarga este reporte.
    ref.listen(cambiosAsistenciasProvider, (_, _) => ref.invalidate(asistentesDeCharlaProvider(charlaId)));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Asistentes'),
        actions: [
          IconButton(
            tooltip: 'Exportar reporte CSV',
            icon: const Icon(Icons.file_download_outlined),
            onPressed: switch (asistentes.value) {
              final lista? when lista.isNotEmpty => () => _exportar(context, charla, lista),
              _ => null,
            },
          ),
        ],
        bottom: charla == null
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(24),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(charla.titulo, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(asistentesDeCharlaProvider(charlaId).future),
        child: asistentes.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            children: [
              const SizedBox(height: 80),
              const Icon(Icons.cloud_off, size: 48),
              const SizedBox(height: 12),
              Text('No se pudo cargar el reporte.\n${mensajeDeError(e)}', textAlign: TextAlign.center),
            ],
          ),
          data: (lista) {
            final validados = lista.where((a) => a.asistencia.estado == EstadoAsistencia.validado).length;
            final porRevisar = lista.where((a) => a.asistencia.estado == EstadoAsistencia.pendiente).length;
            return ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    Chip(label: Text('Total: ${lista.length}')),
                    Chip(label: Text('Validados: $validados')),
                    Chip(label: Text('Por revisar: $porRevisar')),
                  ],
                ),
                const SizedBox(height: 8),
                if (lista.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 60),
                    child: Text('Aún no hay asistentes registrados', textAlign: TextAlign.center),
                  ),
                for (final a in lista) ItemAsistente(item: a),
              ],
            );
          },
        ),
      ),
    );
  }
}
