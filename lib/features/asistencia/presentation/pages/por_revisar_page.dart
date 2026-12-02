import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../providers/asistencia_providers.dart';
import '../widgets/item_asistente.dart';

/// Bandeja del admin: todos los comprobantes pendientes de validar, de todas
/// las charlas, en una sola lista. Al validar/rechazar, el elemento desaparece.
class PorRevisarPage extends ConsumerWidget {
  const PorRevisarPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendientes = ref.watch(comprobantesPorRevisarProvider);
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Por revisar')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(comprobantesPorRevisarProvider.future),
        child: pendientes.when(
          // Mantiene la lista visible mientras se recarga tras validar/rechazar.
          skipLoadingOnRefresh: true,
          skipLoadingOnReload: true,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            children: [
              const SizedBox(height: 80),
              const Icon(Icons.cloud_off, size: 48),
              const SizedBox(height: 12),
              Text('No se pudo cargar la bandeja.\n${mensajeDeError(e)}', textAlign: TextAlign.center),
            ],
          ),
          data: (lista) => lista.isEmpty
              ? ListView(
                  children: [
                    const SizedBox(height: 100),
                    Icon(Icons.task_alt, size: 64, color: tema.colorScheme.primary),
                    const SizedBox(height: 12),
                    Text('¡Todo al día!', textAlign: TextAlign.center, style: tema.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    const Text('No hay comprobantes pendientes de revisión.', textAlign: TextAlign.center),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                      child: Text(
                        '${lista.length} comprobante(s) esperando validación',
                        style: tema.textTheme.bodyMedium,
                      ),
                    ),
                    for (final a in lista)
                      ItemAsistente(key: ValueKey(a.asistencia.id), item: a, mostrarCharla: true),
                  ],
                ),
        ),
      ),
    );
  }
}
