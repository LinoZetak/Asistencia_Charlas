import 'dart:io';

import 'package:asistencia_charlas/features/charlas/data/datasources/charla_csv_datasource.dart';
import 'package:asistencia_charlas/features/charlas/domain/entities/charla.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const csv = CharlaCsvDataSource();

  test('parsea el archivo assets/charlas_cc_unsaac.csv sin errores', () {
    final contenido = File('assets/charlas_cc_unsaac.csv').readAsStringSync();
    final r = csv.parsear(contenido);

    expect(r.errores, isEmpty);
    expect(r.charlas, hasLength(18));
    final primera = r.charlas.first;
    expect(primera.id, 'CC-001');
    expect(primera.fecha, DateTime(2026, 11, 20));
    expect(primera.horaInicio, '10:00');
    expect(primera.duracionHoras, 2);
  });

  test('acepta columnas en otro orden, separador ; y BOM de Excel', () {
    const contenido = '﻿titulo;id;ponente;area;fecha;hora_inicio;duracion_horas;lugar\n'
        'Charla X;CC-900;Dr. Prueba;IA;2027-03-01;9:30;1.5;Aula 1\n';
    final r = csv.parsear(contenido);

    expect(r.errores, isEmpty);
    expect(r.charlas.single.id, 'CC-900');
    expect(r.charlas.single.horaInicio, '09:30');
    expect(r.charlas.single.duracionHoras, 1.5);
  });

  test('reporta filas inválidas sin descartar las válidas', () {
    const contenido = 'id,titulo,ponente,area,fecha,hora_inicio,duracion_horas,lugar\n'
        'CC-1,Ok,P,A,2027-01-01,10:00,2,L\n'
        'CC-2,Mala fecha,P,A,no-es-fecha,10:00,2,L\n'
        'CC-3,,P,A,2027-01-01,10:00,2,L\n';
    final r = csv.parsear(contenido);

    expect(r.charlas.map((c) => c.id), ['CC-1']);
    expect(r.errores, hasLength(2));
    expect(r.errores.first, startsWith('Fila 3'));
  });

  test('detecta columnas faltantes en la cabecera', () {
    final r = csv.parsear('id,titulo\nCC-1,X\n');
    expect(r.charlas, isEmpty);
    expect(r.errores.single, contains('Faltan columnas'));
  });

  test('FiltroCharlas filtra por texto, área, ponente y fecha', () {
    final c = Charla(
      id: 'CC-1',
      titulo: 'Visión por Computadora',
      ponente: 'Dra. Rosa',
      area: 'Inteligencia Artificial',
      fecha: DateTime(2027, 1, 10),
      horaInicio: '10:00',
      duracionHoras: 2,
      lugar: 'Paraninfo',
    );
    expect(const FiltroCharlas(texto: 'visión').coincide(c), isTrue);
    expect(const FiltroCharlas(area: 'Ciberseguridad').coincide(c), isFalse);
    expect(const FiltroCharlas(ponente: 'Dra. Rosa').coincide(c), isTrue);
    expect(FiltroCharlas(fecha: DateTime(2027, 1, 10)).coincide(c), isTrue);
    expect(FiltroCharlas(fecha: DateTime(2027, 1, 11)).coincide(c), isFalse);
  });
}
