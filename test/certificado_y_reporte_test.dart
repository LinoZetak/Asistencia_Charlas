import 'dart:convert';
import 'dart:io';

import 'package:asistencia_charlas/features/asistencia/data/models/asistencia_model.dart';
import 'package:asistencia_charlas/features/asistencia/data/services/certificado_pdf.dart';
import 'package:asistencia_charlas/features/asistencia/data/services/reporte_asistentes_csv.dart';
import 'package:asistencia_charlas/features/asistencia/domain/entities/asistencia.dart';
import 'package:asistencia_charlas/features/charlas/domain/entities/charla.dart';
import 'package:csv/csv.dart';
import 'package:flutter_test/flutter_test.dart';

final _charla = Charla(
  id: 'CC-301',
  titulo: 'Modelos de Lenguaje en Quechua: Retos y Oportunidades',
  ponente: 'Dra. Ana Ccori Huamán',
  area: 'Inteligencia Artificial',
  fecha: DateTime(2026, 12, 14),
  horaInicio: '09:00',
  duracionHoras: 2,
  lugar: 'Paraninfo Universitario',
);

Asistencia _asistencia(EstadoAsistencia estado, {String? motivo}) => Asistencia(
      id: '3f2a9c1e-7b4d-4e8a-9c2b-1a2b3c4d5e6f',
      charlaId: 'CC-301',
      estudianteId: 'e1',
      metodo: MetodoAsistencia.comprobante,
      estado: estado,
      registradoEn: DateTime(2026, 12, 14, 9, 5),
      syncStatus: SyncStatus.sincronizado,
      motivoRechazo: motivo,
    );

void main() {
  group('Certificado PDF', () {
    test('genera un PDF válido para una asistencia validada (con tildes, ñ y logo)', () async {
      final bytes = await CertificadoPdf.generar(
        asistencia: _asistencia(EstadoAsistencia.validado),
        charla: _charla,
        nombreEstudiante: 'José Peña Quispe',
        codigoEstudiante: '215678',
        logoPng: File('assets/branding/logo.png').readAsBytesSync(),
        emitidoEn: DateTime(2026, 12, 15),
      );
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
      expect(bytes.length, greaterThan(5000));
    });

    test('no emite certificado si la asistencia no está validada', () {
      for (final estado in [EstadoAsistencia.pendiente, EstadoAsistencia.rechazado]) {
        expect(
          () => CertificadoPdf.generar(asistencia: _asistencia(estado), charla: _charla, nombreEstudiante: 'X'),
          throwsStateError,
        );
      }
    });

    test('código de verificación y fecha en español', () {
      expect(CertificadoPdf.codigoVerificacion(_asistencia(EstadoAsistencia.validado)), '3F2A-9C1E-7B4D');
      expect(CertificadoPdf.fechaLarga(DateTime(2026, 12, 14)), '14 de diciembre de 2026');
    });
  });

  group('Reporte CSV de asistentes', () {
    final lista = [
      AsistenteCharla(
        asistencia: _asistencia(EstadoAsistencia.validado),
        nombreEstudiante: 'José Peña Quispe',
        codigoEstudiante: '215678',
      ),
      AsistenteCharla(
        asistencia: _asistencia(EstadoAsistencia.rechazado, motivo: 'La imagen no es legible, reenviar'),
        nombreEstudiante: 'Ana Ttito',
        codigoEstudiante: null,
      ),
    ];

    test('incluye cabecera, estados en español y motivo (con comas bien escapadas)', () {
      final filas = csv.decode(ReporteAsistentesCsv.texto(lista));
      expect(filas.first, ReporteAsistentesCsv.cabecera);
      expect(filas[1].sublist(0, 4), ['215678', 'José Peña Quispe', 'Comprobante', 'Validado']);
      expect(filas[2][3], 'Rechazado');
      expect(filas[2][5], 'La imagen no es legible, reenviar');
    });

    test('empieza con BOM para que Excel muestre bien las tildes', () {
      expect(ReporteAsistentesCsv.bytes(lista).sublist(0, 3), [0xEF, 0xBB, 0xBF]);
    });

    test('nombre de archivo con id y fecha de la charla', () {
      expect(ReporteAsistentesCsv.nombreArchivo(_charla, 'CC-301'), 'asistentes_CC-301_2026-12-14.csv');
    });
  });

  test('el motivo de rechazo se guarda y lee en SQLite y llega desde Supabase', () {
    final a = AsistenciaModel.desdeEntidad(_asistencia(EstadoAsistencia.rechazado, motivo: 'Foto borrosa'));
    expect(AsistenciaModel.fromLocal(a.toLocal()).motivoRechazo, 'Foto borrosa');
    expect(
      AsistenciaModel.fromRemoto({
        'id': a.id,
        'charla_id': 'CC-301',
        'estudiante_id': 'e1',
        'metodo': 'comprobante',
        'estado': 'rechazado',
        'registrado_en': '2026-12-14T14:05:00Z',
        'motivo_rechazo': 'Foto borrosa',
      }).motivoRechazo,
      'Foto borrosa',
    );
  });
}
