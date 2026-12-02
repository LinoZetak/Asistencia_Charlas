enum MetodoAsistencia { qr, comprobante }

/// Estado de validación académica.
enum EstadoAsistencia { pendiente, validado, rechazado }

/// Estado de sincronización con el servidor (offline-first).
enum SyncStatus { pendiente, sincronizado, error }

class Asistencia {
  const Asistencia({
    required this.id,
    required this.charlaId,
    required this.estudianteId,
    required this.metodo,
    required this.estado,
    required this.registradoEn,
    required this.syncStatus,
    this.qrPayload,
    this.comprobanteLocal,
    this.comprobantePath,
    this.errorSync,
    this.motivoRechazo,
  });

  final String id;
  final String charlaId;
  final String estudianteId;
  final MetodoAsistencia metodo;
  final EstadoAsistencia estado;
  final DateTime registradoEn;
  final SyncStatus syncStatus;

  /// Contenido crudo del QR escaneado (se envía al servidor para validar la firma).
  final String? qrPayload;

  /// Ruta del comprobante en el dispositivo (antes de subirlo).
  final String? comprobanteLocal;

  /// Ruta del comprobante en Supabase Storage.
  final String? comprobantePath;

  final String? errorSync;

  /// Explicación del administrador cuando rechaza un comprobante.
  final String? motivoRechazo;

  Asistencia copyWith({
    EstadoAsistencia? estado,
    SyncStatus? syncStatus,
    String? comprobantePath,
    String? Function()? errorSync,
  }) => Asistencia(
    id: id,
    charlaId: charlaId,
    estudianteId: estudianteId,
    metodo: metodo,
    estado: estado ?? this.estado,
    registradoEn: registradoEn,
    syncStatus: syncStatus ?? this.syncStatus,
    qrPayload: qrPayload,
    comprobanteLocal: comprobanteLocal,
    comprobantePath: comprobantePath ?? this.comprobantePath,
    errorSync: errorSync != null ? errorSync() : this.errorSync,
    motivoRechazo: motivoRechazo,
  );
}

/// Fila del reporte del administrador: asistencia + datos del estudiante.
class AsistenteCharla {
  const AsistenteCharla({
    required this.asistencia,
    required this.nombreEstudiante,
    required this.codigoEstudiante,
  });

  final Asistencia asistencia;
  final String nombreEstudiante;
  final String? codigoEstudiante;
}

/// Resultado de una pasada de sincronización.
class ResultadoSync {
  const ResultadoSync({this.enviadas = 0, this.fallidas = 0, this.mensajes = const []});

  final int enviadas;
  final int fallidas;
  final List<String> mensajes;
}
