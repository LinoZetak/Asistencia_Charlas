import 'dart:typed_data';

import '../entities/asistencia.dart';

abstract interface class AsistenciaRepository {
  // ----- Estudiante (offline-first) -----

  /// Guarda localmente la asistencia escaneada; se valida en el servidor al sincronizar.
  Future<Asistencia> registrarPorQr({
    required String estudianteId,
    required String charlaId,
    required String qrPayload,
  });

  /// Guarda localmente el comprobante (foto/PDF); se sube al sincronizar.
  Future<Asistencia> registrarPorComprobante({
    required String estudianteId,
    required String charlaId,
    required Uint8List bytes,
    required String extension,
  });

  Future<Asistencia?> asistenciaDe(String estudianteId, String charlaId);

  Future<List<Asistencia>> misAsistencias(String estudianteId);

  Future<int> contarPendientesDeSync(String estudianteId);

  /// Envía la cola pendiente y descarga el estado de validación actualizado.
  Future<ResultadoSync> sincronizar(String estudianteId);

  // ----- Administrador (requiere conexión) -----

  Future<List<AsistenteCharla>> asistentesDeCharla(String charlaId);

  /// Comprobantes (de todas las charlas) pendientes de validación.
  Future<List<AsistenteCharla>> comprobantesPorRevisar();

  /// Avisa en tiempo real cuando se registra o cambia alguna asistencia.
  Stream<void> cambiosEnAsistencias();

  /// [motivo] solo se guarda al rechazar; al validar se borra.
  Future<void> cambiarEstado(String asistenciaId, EstadoAsistencia estado, {String? motivo});

  /// URL temporal (1 h) para ver un comprobante privado.
  Future<String> urlComprobante(String path);
}
