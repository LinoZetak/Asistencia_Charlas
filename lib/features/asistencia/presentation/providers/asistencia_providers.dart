import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../charlas/presentation/providers/charlas_providers.dart';
import '../../../sync/sync_controller.dart';
import '../../data/datasources/asistencia_local_datasource.dart';
import '../../data/datasources/asistencia_remote_datasource.dart';
import '../../data/repositories/asistencia_repository_impl.dart';
import '../../domain/entities/asistencia.dart';
import '../../domain/repositories/asistencia_repository.dart';
import '../../domain/usecases/asistencia_usecases.dart';

final asistenciaRepositoryProvider = Provider<AsistenciaRepository>(
  (ref) => AsistenciaRepositoryImpl(
    AsistenciaLocalDataSource(ref.watch(databaseProvider)),
    AsistenciaRemoteDataSource(ref.watch(supabaseProvider)),
  ),
);

/// Historial del estudiante (desde SQLite).
final misAsistenciasProvider = FutureProvider<List<Asistencia>>((ref) {
  final usuario = ref.watch(usuarioActualProvider);
  return ref.watch(asistenciaRepositoryProvider).misAsistencias(usuario.id);
});

/// Asistencia del estudiante actual para una charla (o `null`).
final miAsistenciaEnCharlaProvider = Provider.family<Asistencia?, String>((ref, charlaId) {
  final lista = ref.watch(misAsistenciasProvider).value ?? const [];
  for (final a in lista) {
    if (a.charlaId == charlaId) return a;
  }
  return null;
});

/// Resumen para la pantalla de historial.
class ResumenAsistencias {
  const ResumenAsistencias({
    required this.horasValidadas,
    required this.charlasValidadas,
    required this.pendientes,
    required this.rechazadas,
  });

  final double horasValidadas;
  final int charlasValidadas;
  final int pendientes;
  final int rechazadas;
}

final resumenAsistenciasProvider = Provider<ResumenAsistencias>((ref) {
  final asistencias = ref.watch(misAsistenciasProvider).value ?? const [];
  var horas = 0.0;
  var validadas = 0, pendientes = 0, rechazadas = 0;
  for (final a in asistencias) {
    switch (a.estado) {
      case EstadoAsistencia.validado:
        validadas++;
        horas += ref.watch(charlaPorIdProvider(a.charlaId))?.duracionHoras ?? 0;
      case EstadoAsistencia.pendiente:
        pendientes++;
      case EstadoAsistencia.rechazado:
        rechazadas++;
    }
  }
  return ResumenAsistencias(
    horasValidadas: horas,
    charlasValidadas: validadas,
    pendientes: pendientes,
    rechazadas: rechazadas,
  );
});

/// Acciones del estudiante: registran en local y disparan la sincronización.
final marcarAsistenciaProvider = Provider<MarcarAsistenciaController>(MarcarAsistenciaController.new);

class MarcarAsistenciaController {
  MarcarAsistenciaController(this._ref);
  final Ref _ref;

  AsistenciaRepository get _repo => _ref.read(asistenciaRepositoryProvider);

  Future<Asistencia> porQr(String contenidoQr) async {
    final usuario = _ref.read(usuarioActualProvider);
    final a = await MarcarAsistenciaQr(_repo, _ref.read(charlaRepositoryProvider))(
      estudianteId: usuario.id,
      contenidoQr: contenidoQr,
    );
    return _despuesDeRegistrar(a);
  }

  Future<Asistencia> porComprobante({
    required String charlaId,
    required Uint8List bytes,
    required String extension,
  }) async {
    final usuario = _ref.read(usuarioActualProvider);
    final a = await SubirComprobante(_repo)(
      estudianteId: usuario.id,
      charlaId: charlaId,
      bytes: bytes,
      extension: extension,
    );
    return _despuesDeRegistrar(a);
  }

  /// Intenta sincronizar de inmediato; si no hay red queda en la cola.
  Future<Asistencia> _despuesDeRegistrar(Asistencia a) async {
    _ref.invalidate(misAsistenciasProvider);
    await _ref.read(syncControllerProvider.notifier).sincronizar();
    return (await _repo.asistenciaDe(a.estudianteId, a.charlaId)) ?? a;
  }
}

// ----- Administrador -----

final asistentesDeCharlaProvider = FutureProvider.family<List<AsistenteCharla>, String>(
  (ref, charlaId) => ref.watch(asistenciaRepositoryProvider).asistentesDeCharla(charlaId),
);

/// Bandeja "Por revisar": comprobantes pendientes de todas las charlas.
/// Su longitud es el número que se muestra en la campana del inicio del admin.
/// Al observar [cambiosAsistenciasProvider], se vuelve a consultar sola cada vez
/// que llega un evento de Realtime (p. ej. un estudiante envía un comprobante).
final comprobantesPorRevisarProvider = FutureProvider.autoDispose<List<AsistenteCharla>>((ref) {
  ref.watch(usuarioActualProvider);
  ref.watch(cambiosAsistenciasProvider);
  return ref.watch(asistenciaRepositoryProvider).comprobantesPorRevisar();
});

/// Contador de cambios en la tabla `asistencias` (Supabase Realtime): emite
/// 1, 2, 3... con cada inserción o actualización. Los providers y pantallas
/// que lo observan se refrescan al instante, sin notificaciones push.
final cambiosAsistenciasProvider = StreamProvider.autoDispose<int>((ref) {
  var n = 0;
  return ref.watch(asistenciaRepositoryProvider).cambiosEnAsistencias().map((_) => ++n);
});

/// Valida o rechaza una asistencia y refresca las vistas del admin.
Future<void> cambiarEstadoAsistencia(
  WidgetRef ref,
  Asistencia a,
  EstadoAsistencia estado, {
  String? motivo,
}) async {
  await ref.read(asistenciaRepositoryProvider).cambiarEstado(a.id, estado, motivo: motivo);
  ref.invalidate(asistentesDeCharlaProvider(a.charlaId));
  ref.invalidate(comprobantesPorRevisarProvider);
}
