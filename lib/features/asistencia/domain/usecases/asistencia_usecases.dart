import 'dart:typed_data';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/qr_token.dart';
import '../../../charlas/domain/repositories/charla_repository.dart';
import '../entities/asistencia.dart';
import '../repositories/asistencia_repository.dart';

/// Marca asistencia escaneando el QR del ponente.
///
/// Validaciones locales (funcionan sin Internet): el QR pertenece a la app,
/// la charla existe en el catálogo, el QR no está vencido y no hay registro previo.
/// La firma criptográfica se valida en el servidor al sincronizar.
class MarcarAsistenciaQr {
  const MarcarAsistenciaQr(this._asistencias, this._charlas);

  final AsistenciaRepository _asistencias;
  final CharlaRepository _charlas;

  Future<Asistencia> call({required String estudianteId, required String contenidoQr}) async {
    final token = QrToken.decodificar(contenidoQr);
    if (token == null) {
      throw const AppException('Este código QR no corresponde a una charla de la UNSAAC');
    }
    final charla = await _charlas.obtenerCharla(token.charlaId);
    if (charla == null) {
      throw const AppException('La charla de este QR no está en tu catálogo. Sincroniza e intenta de nuevo.');
    }
    if (!token.vigenteEn(DateTime.now())) {
      throw const AppException('El código QR expiró. Escanea el código que se muestra ahora.');
    }
    final previa = await _asistencias.asistenciaDe(estudianteId, charla.id);
    if (previa != null && previa.estado != EstadoAsistencia.rechazado) {
      throw AppException('Ya registraste tu asistencia a "${charla.titulo}"');
    }
    return _asistencias.registrarPorQr(
      estudianteId: estudianteId,
      charlaId: charla.id,
      qrPayload: contenidoQr,
    );
  }
}

class SubirComprobante {
  const SubirComprobante(this._repo);
  final AsistenciaRepository _repo;

  static const extensionesPermitidas = ['jpg', 'jpeg', 'png', 'pdf'];
  static const tamanoMaximo = 5 * 1024 * 1024;

  Future<Asistencia> call({
    required String estudianteId,
    required String charlaId,
    required Uint8List bytes,
    required String extension,
  }) async {
    final ext = extension.toLowerCase();
    if (!extensionesPermitidas.contains(ext)) {
      throw const AppException('Formato no permitido. Usa JPG, PNG o PDF.');
    }
    if (bytes.length > tamanoMaximo) {
      throw const AppException('El archivo supera los 5 MB');
    }
    final previa = await _repo.asistenciaDe(estudianteId, charlaId);
    if (previa != null && previa.estado != EstadoAsistencia.rechazado) {
      throw const AppException('Ya tienes una asistencia registrada para esta charla');
    }
    return _repo.registrarPorComprobante(
      estudianteId: estudianteId,
      charlaId: charlaId,
      bytes: bytes,
      extension: ext,
    );
  }
}
