import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../core/providers.dart';
import '../asistencia/presentation/providers/asistencia_providers.dart';
import '../auth/presentation/providers/auth_providers.dart';
import '../charlas/presentation/providers/charlas_providers.dart';

class EstadoSync {
  const EstadoSync({
    this.sincronizando = false,
    this.pendientes = 0,
    this.ultimaSync,
    this.ultimoError,
    this.ultimoMensaje,
  });

  final bool sincronizando;

  /// Asistencias guardadas en el dispositivo que aún no llegan al servidor.
  final int pendientes;
  final DateTime? ultimaSync;
  final String? ultimoError;

  /// Aviso de la última sincronización (p. ej. registros rechazados).
  final String? ultimoMensaje;

  EstadoSync copyWith({
    bool? sincronizando,
    int? pendientes,
    DateTime? ultimaSync,
    String? Function()? ultimoError,
    String? Function()? ultimoMensaje,
  }) =>
      EstadoSync(
        sincronizando: sincronizando ?? this.sincronizando,
        pendientes: pendientes ?? this.pendientes,
        ultimaSync: ultimaSync ?? this.ultimaSync,
        ultimoError: ultimoError != null ? ultimoError() : this.ultimoError,
        ultimoMensaje: ultimoMensaje != null ? ultimoMensaje() : this.ultimoMensaje,
      );
}

/// Sincronización offline-first.
///
/// - Se ejecuta al abrir la app, al recuperar la conexión y manualmente.
/// - Estudiante: envía la cola de asistencias y descarga su estado de validación.
/// - Todos: actualizan el catálogo de charlas desde el servidor.
final syncControllerProvider = NotifierProvider<SyncController, EstadoSync>(SyncController.new);

class SyncController extends Notifier<EstadoSync> {
  @override
  EstadoSync build() {
    ref.listen<AsyncValue<bool>>(conectividadProvider, (anterior, actual) {
      if (actual.value == true && anterior?.value != true) sincronizar();
    });
    Future.microtask(_actualizarPendientes);
    return const EstadoSync();
  }

  Future<void> _actualizarPendientes() async {
    final usuario = ref.read(authControllerProvider).value;
    if (usuario == null || usuario.esAdmin) return;
    final n = await ref.read(asistenciaRepositoryProvider).contarPendientesDeSync(usuario.id);
    if (ref.mounted) state = state.copyWith(pendientes: n);
  }

  Future<void> sincronizar() async {
    final usuario = ref.read(authControllerProvider).value;
    if (usuario == null || state.sincronizando) return;
    state = state.copyWith(sincronizando: true, ultimoError: () => null, ultimoMensaje: () => null);
    try {
      await ref.read(charlasProvider.notifier).refrescarDesdeServidor();
      String? mensaje;
      if (!usuario.esAdmin) {
        final r = await ref.read(asistenciaRepositoryProvider).sincronizar(usuario.id);
        if (r.fallidas > 0) {
          mensaje = '${r.fallidas} registro(s) rechazado(s) por el servidor: ${r.mensajes.join('; ')}';
        } else if (r.enviadas > 0) {
          mensaje = '${r.enviadas} asistencia(s) sincronizada(s)';
        }
      }
      if (!ref.mounted) return;
      state = state.copyWith(ultimaSync: DateTime.now(), ultimoMensaje: () => mensaje);
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(ultimoError: () => mensajeDeError(e));
    } finally {
      if (ref.mounted) {
        ref.invalidate(misAsistenciasProvider);
        state = state.copyWith(sincronizando: false);
        await _actualizarPendientes();
      }
    }
  }
}
