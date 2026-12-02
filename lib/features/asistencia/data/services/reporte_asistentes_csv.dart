import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';

import '../../../charlas/domain/entities/charla.dart';
import '../../domain/entities/asistencia.dart';

/// Exporta la lista de asistentes de una charla a CSV (se abre en Excel).
class ReporteAsistentesCsv {
  const ReporteAsistentesCsv._();

  static const cabecera = [
    'codigo', 'estudiante', 'metodo', 'estado', 'registrado_en', 'motivo_rechazo',
  ];

  static String _fechaHora(DateTime d) {
    final l = d.toLocal();
    String dos(int n) => n.toString().padLeft(2, '0');
    return '${l.year}-${dos(l.month)}-${dos(l.day)} ${dos(l.hour)}:${dos(l.minute)}';
  }

  static String texto(List<AsistenteCharla> asistentes) => csv.encode([
        cabecera,
        for (final a in asistentes)
          [
            a.codigoEstudiante ?? '',
            a.nombreEstudiante,
            a.asistencia.metodo == MetodoAsistencia.qr ? 'QR' : 'Comprobante',
            switch (a.asistencia.estado) {
              EstadoAsistencia.validado => 'Validado',
              EstadoAsistencia.pendiente => 'En revisión',
              EstadoAsistencia.rechazado => 'Rechazado',
            },
            _fechaHora(a.asistencia.registradoEn),
            a.asistencia.motivoRechazo ?? '',
          ],
      ]);

  /// Bytes UTF-8 con BOM: así Excel muestra bien las tildes al abrirlo con doble clic.
  static Uint8List bytes(List<AsistenteCharla> asistentes) =>
      Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(texto(asistentes))]);

  /// p. ej. asistentes_CC-301_2026-12-14.csv
  static String nombreArchivo(Charla? charla, String charlaId) {
    final fecha = charla == null
        ? ''
        : '_${charla.fecha.year}-${charla.fecha.month.toString().padLeft(2, '0')}-'
            '${charla.fecha.day.toString().padLeft(2, '0')}';
    return 'asistentes_${charlaId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}$fecha.csv';
  }
}
