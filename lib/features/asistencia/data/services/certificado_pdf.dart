import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../charlas/domain/entities/charla.dart';
import '../../domain/entities/asistencia.dart';

/// Genera el certificado de participación (PDF, A4 horizontal) de una
/// asistencia VALIDADA. Funciona sin Internet: todo se arma en el dispositivo.
class CertificadoPdf {
  const CertificadoPdf._();

  static const _guinda = PdfColor.fromInt(0xFF8C1D2F);
  static const _dorado = PdfColor.fromInt(0xFFF2B705);
  static const _gris = PdfColor.fromInt(0xFF555555);

  static const _meses = [
    'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
    'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
  ];

  /// "14 de diciembre de 2026"
  static String fechaLarga(DateTime d) => '${d.day} de ${_meses[d.month - 1]} de ${d.year}';

  /// Código corto y único para identificar el certificado (deriva del id de la asistencia).
  static String codigoVerificacion(Asistencia a) {
    final hex = a.id.replaceAll('-', '').toUpperCase();
    return '${hex.substring(0, 4)}-${hex.substring(4, 8)}-${hex.substring(8, 12)}';
  }

  static String _horas(double h) {
    final n = h == h.roundToDouble() ? '${h.toInt()}' : h.toStringAsFixed(1);
    return h == 1 ? '$n hora académica' : '$n horas académicas';
  }

  /// La fuente estándar del PDF (Helvetica) solo cubre Latin-1: tildes y ñ sí,
  /// pero no otros símbolos (comillas tipográficas, guiones largos, emojis...).
  static String _seguro(String s) => String.fromCharCodes(
        s.runes.map((r) => switch (r) {
              0x2013 || 0x2014 => 0x2D, // – —  →  -
              0x2018 || 0x2019 => 0x27, // ‘ ’  →  '
              0x201C || 0x201D => 0x22, // “ ”  →  "
              _ when r > 0xFF => 0x3F, //   otro →  ?
              _ => r,
            }),
      );

  static Future<Uint8List> generar({
    required Asistencia asistencia,
    required Charla charla,
    required String nombreEstudiante,
    String? codigoEstudiante,
    Uint8List? logoPng,
    DateTime? emitidoEn,
  }) {
    if (asistencia.estado != EstadoAsistencia.validado) {
      throw StateError('Solo se emite certificado para asistencias validadas');
    }
    final logo = logoPng == null ? null : pw.MemoryImage(logoPng);
    final emision = emitidoEn ?? DateTime.now();
    final metodo = asistencia.metodo == MetodoAsistencia.qr ? 'código QR' : 'comprobante validado';

    final doc = pw.Document(
      title: _seguro('Certificado - ${charla.titulo}'),
      author: 'EPIIS - UNSAAC',
      subject: 'Certificado de participación',
    );

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(28),
        build: (_) => pw.Container(
          decoration: pw.BoxDecoration(border: pw.Border.all(color: _guinda, width: 4)),
          padding: const pw.EdgeInsets.all(6),
          child: pw.Container(
            decoration: pw.BoxDecoration(border: pw.Border.all(color: _dorado, width: 1.5)),
            padding: const pw.EdgeInsets.symmetric(horizontal: 48, vertical: 26),
            child: pw.Column(
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.center,
                  children: [
                    if (logo != null) pw.Image(logo, width: 58, height: 58),
                    if (logo != null) pw.SizedBox(width: 14),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('UNIVERSIDAD NACIONAL DE SAN ANTONIO ABAD DEL CUSCO',
                            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: _guinda)),
                        pw.SizedBox(height: 2),
                        pw.Text('Escuela Profesional de Ingeniería Informática y de Sistemas',
                            style: const pw.TextStyle(fontSize: 10.5, color: _gris)),
                      ],
                    ),
                  ],
                ),
                pw.SizedBox(height: 26),
                pw.Text('CERTIFICADO DE PARTICIPACIÓN',
                    style: pw.TextStyle(
                        fontSize: 28, fontWeight: pw.FontWeight.bold, color: _guinda, letterSpacing: 1.5)),
                pw.SizedBox(height: 6),
                pw.Container(width: 120, height: 3, color: _dorado),
                pw.SizedBox(height: 22),
                pw.Text('Se otorga el presente certificado a:', style: const pw.TextStyle(fontSize: 13)),
                pw.SizedBox(height: 10),
                pw.Text(_seguro(nombreEstudiante.toUpperCase()),
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
                if (codigoEstudiante != null && codigoEstudiante.isNotEmpty)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 4),
                    child: pw.Text(_seguro('Código universitario: $codigoEstudiante'),
                        style: const pw.TextStyle(fontSize: 11, color: _gris)),
                  ),
                pw.SizedBox(height: 16),
                pw.Text('por su participación en la charla',
                    style: const pw.TextStyle(fontSize: 13)),
                pw.SizedBox(height: 6),
                pw.Text(_seguro('"${charla.titulo}"'),
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(fontSize: 17, fontWeight: pw.FontWeight.bold, color: _guinda)),
                pw.SizedBox(height: 10),
                pw.Text(
                  _seguro('dictada por ${charla.ponente} (${charla.area}), el ${fechaLarga(charla.fecha)} '
                      'a las ${charla.horaInicio} h en ${charla.lugar}, con una duración de '
                      '${_horas(charla.duracionHoras)}.'),
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontSize: 12, lineSpacing: 3),
                ),
                pw.Spacer(),
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Código de verificación', style: const pw.TextStyle(fontSize: 9, color: _gris)),
                        pw.Text(codigoVerificacion(asistencia),
                            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
                        pw.SizedBox(height: 4),
                        pw.Text(_seguro('Asistencia registrada mediante $metodo.'),
                            style: const pw.TextStyle(fontSize: 9, color: _gris)),
                      ],
                    ),
                    pw.Column(
                      children: [
                        pw.Container(width: 190, height: 0.8, color: PdfColors.black),
                        pw.SizedBox(height: 4),
                        pw.Text('Dirección de Escuela - EPIIS', style: const pw.TextStyle(fontSize: 10)),
                      ],
                    ),
                    pw.Text(_seguro('Cusco, ${fechaLarga(emision)}'),
                        style: const pw.TextStyle(fontSize: 10, color: _gris)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return doc.save();
  }
}
