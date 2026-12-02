import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/asistencia.dart';
import '../../domain/repositories/asistencia_repository.dart';
import '../datasources/asistencia_local_datasource.dart';
import '../datasources/asistencia_remote_datasource.dart';
import '../models/asistencia_model.dart';

class AsistenciaRepositoryImpl implements AsistenciaRepository {
  AsistenciaRepositoryImpl(this._local, this._remoto);

  final AsistenciaLocalDataSource _local;
  final AsistenciaRemoteDataSource _remoto;
  static const _uuid = Uuid();

  @override
  Future<Asistencia> registrarPorQr({
    required String estudianteId,
    required String charlaId,
    required String qrPayload,
  }) async {
    final a = AsistenciaModel(
      id: _uuid.v4(),
      charlaId: charlaId,
      estudianteId: estudianteId,
      metodo: MetodoAsistencia.qr,
      estado: EstadoAsistencia.pendiente,
      registradoEn: DateTime.now(),
      syncStatus: SyncStatus.pendiente,
      qrPayload: qrPayload,
    );
    await _local.guardar(a);
    return a;
  }

  @override
  Future<Asistencia> registrarPorComprobante({
    required String estudianteId,
    required String charlaId,
    required Uint8List bytes,
    required String extension,
  }) async {
    final id = _uuid.v4();
    final ruta = await _local.guardarArchivo(id, bytes, extension);
    final a = AsistenciaModel(
      id: id,
      charlaId: charlaId,
      estudianteId: estudianteId,
      metodo: MetodoAsistencia.comprobante,
      estado: EstadoAsistencia.pendiente,
      registradoEn: DateTime.now(),
      syncStatus: SyncStatus.pendiente,
      comprobanteLocal: ruta,
    );
    await _local.guardar(a);
    return a;
  }

  @override
  Future<Asistencia?> asistenciaDe(String estudianteId, String charlaId) =>
      _local.deCharla(estudianteId, charlaId);

  @override
  Future<List<Asistencia>> misAsistencias(String estudianteId) => _local.deEstudiante(estudianteId);

  @override
  Future<int> contarPendientesDeSync(String estudianteId) => _local.contarNoSincronizadas(estudianteId);

  @override
  Future<ResultadoSync> sincronizar(String estudianteId) async {
    var enviadas = 0, fallidas = 0;
    final mensajes = <String>[];

    for (final a in await _local.pendientesDeEnvio(estudianteId)) {
      try {
        final remota = a.metodo == MetodoAsistencia.qr
            ? await _remoto.enviarQr(a)
            : await _remoto.enviarComprobante(a);
        await _local.guardar(remota);
        enviadas++;
      } on PostgrestException catch (e) {
        await _marcarRechazada(a, e.message);
        fallidas++;
        mensajes.add(e.message);
      } on StorageException catch (e) {
        await _marcarRechazada(a, 'No se pudo subir el comprobante: ${e.message}');
        fallidas++;
        mensajes.add(e.message);
      }
      // Otros errores (sin red, timeout) se propagan: el registro sigue pendiente
      // y se reintentará en la próxima sincronización.
    }

    final remotas = await _remoto.deEstudiante(estudianteId);
    await _local.reemplazarSincronizadas(estudianteId, remotas);

    return ResultadoSync(enviadas: enviadas, fallidas: fallidas, mensajes: mensajes);
  }

  /// El servidor rechazó el registro (QR inválido/expirado, duplicado...):
  /// no se reintenta, y el estudiante puede volver a registrarse.
  Future<void> _marcarRechazada(AsistenciaModel a, String motivo) => _local.guardar(
    AsistenciaModel.desdeEntidad(
      a.copyWith(syncStatus: SyncStatus.error, estado: EstadoAsistencia.rechazado, errorSync: () => motivo),
    ),
  );

  @override
  Future<List<AsistenteCharla>> asistentesDeCharla(String charlaId) => _remoto.deCharla(charlaId);

  @override
  Future<List<AsistenteCharla>> comprobantesPorRevisar() => _remoto.comprobantesPorRevisar();

  @override
  Stream<void> cambiosEnAsistencias() => _remoto.cambios();

  @override
  Future<void> cambiarEstado(String asistenciaId, EstadoAsistencia estado, {String? motivo}) =>
      _remoto.cambiarEstado(asistenciaId, estado, motivo: motivo);

  @override
  Future<String> urlComprobante(String path) => _remoto.urlFirmada(path);
}
