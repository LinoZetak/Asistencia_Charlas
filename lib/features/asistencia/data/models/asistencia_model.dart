import '../../domain/entities/asistencia.dart';

class AsistenciaModel extends Asistencia {
  const AsistenciaModel({
    required super.id,
    required super.charlaId,
    required super.estudianteId,
    required super.metodo,
    required super.estado,
    required super.registradoEn,
    required super.syncStatus,
    super.qrPayload,
    super.comprobanteLocal,
    super.comprobantePath,
    super.errorSync,
    super.motivoRechazo,
  });

  factory AsistenciaModel.desdeEntidad(Asistencia a) => AsistenciaModel(
    id: a.id,
    charlaId: a.charlaId,
    estudianteId: a.estudianteId,
    metodo: a.metodo,
    estado: a.estado,
    registradoEn: a.registradoEn,
    syncStatus: a.syncStatus,
    qrPayload: a.qrPayload,
    comprobanteLocal: a.comprobanteLocal,
    comprobantePath: a.comprobantePath,
    errorSync: a.errorSync,
    motivoRechazo: a.motivoRechazo,
  );

  /// Fila de SQLite.
  factory AsistenciaModel.fromLocal(Map<String, dynamic> m) => AsistenciaModel(
    id: m['id'] as String,
    charlaId: m['charla_id'] as String,
    estudianteId: m['estudiante_id'] as String,
    metodo: MetodoAsistencia.values.byName(m['metodo'] as String),
    estado: EstadoAsistencia.values.byName(m['estado'] as String),
    registradoEn: DateTime.parse(m['registrado_en'] as String),
    syncStatus: SyncStatus.values.byName(m['sync_status'] as String),
    qrPayload: m['qr_payload'] as String?,
    comprobanteLocal: m['comprobante_local'] as String?,
    comprobantePath: m['comprobante_path'] as String?,
    errorSync: m['error_sync'] as String?,
    motivoRechazo: m['motivo_rechazo'] as String?,
  );

  /// Fila de Supabase (ya sincronizada).
  factory AsistenciaModel.fromRemoto(Map<String, dynamic> m) => AsistenciaModel(
    id: m['id'] as String,
    charlaId: m['charla_id'] as String,
    estudianteId: m['estudiante_id'] as String,
    metodo: MetodoAsistencia.values.byName(m['metodo'] as String),
    estado: EstadoAsistencia.values.byName(m['estado'] as String),
    registradoEn: DateTime.parse(m['registrado_en'] as String),
    syncStatus: SyncStatus.sincronizado,
    comprobantePath: m['comprobante_path'] as String?,
    motivoRechazo: m['motivo_rechazo'] as String?,
  );

  Map<String, dynamic> toLocal() => {
    'id': id,
    'charla_id': charlaId,
    'estudiante_id': estudianteId,
    'metodo': metodo.name,
    'estado': estado.name,
    'registrado_en': registradoEn.toUtc().toIso8601String(),
    'sync_status': syncStatus.name,
    'qr_payload': qrPayload,
    'comprobante_local': comprobanteLocal,
    'comprobante_path': comprobantePath,
    'error_sync': errorSync,
    'motivo_rechazo': motivoRechazo,
  };
}
