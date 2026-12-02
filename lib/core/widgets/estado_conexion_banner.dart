import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/sync/sync_controller.dart';
import '../providers.dart';

/// Franja que informa si no hay conexión, si se está sincronizando
/// o cuántas asistencias esperan ser enviadas.
class EstadoConexionBanner extends ConsumerWidget {
  const EstadoConexionBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(conectividadProvider).value ?? true;
    final sync = ref.watch(syncControllerProvider);
    final esquema = Theme.of(context).colorScheme;

    final (IconData icono, String texto, Color fondo, Color frente)? datos = switch (true) {
      _ when !online => (
          Icons.cloud_off,
          sync.pendientes > 0
              ? 'Sin conexión · ${sync.pendientes} asistencia(s) guardada(s) en el dispositivo'
              : 'Sin conexión · trabajando en modo offline',
          esquema.errorContainer,
          esquema.onErrorContainer,
        ),
      _ when sync.sincronizando => (
          Icons.sync,
          'Sincronizando…',
          esquema.secondaryContainer,
          esquema.onSecondaryContainer,
        ),
      _ when sync.pendientes > 0 => (
          Icons.cloud_upload_outlined,
          '${sync.pendientes} asistencia(s) pendiente(s) de sincronizar',
          esquema.tertiaryContainer,
          esquema.onTertiaryContainer,
        ),
      _ => null,
    };

    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      child: datos == null
          ? const SizedBox(width: double.infinity)
          : Material(
              color: datos.$3,
              child: InkWell(
                onTap: online ? () => ref.read(syncControllerProvider.notifier).sincronizar() : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Icon(datos.$1, size: 18, color: datos.$4),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(datos.$2, style: TextStyle(color: datos.$4, fontSize: 13)),
                      ),
                      if (online && !sync.sincronizando)
                        Text('Reintentar', style: TextStyle(color: datos.$4, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

/// Muestra en un SnackBar los avisos que deja cada sincronización.
class AvisosSync extends ConsumerWidget {
  const AvisosSync({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<EstadoSync>(syncControllerProvider, (anterior, actual) {
      final texto = actual.ultimoMensaje;
      if (texto != null && texto != anterior?.ultimoMensaje) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
      }
    });
    return child;
  }
}
