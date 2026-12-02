import 'package:csv/csv.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../models/charla_model.dart';

/// Resultado del parsing: filas válidas y errores por fila.
class CsvParseado {
  const CsvParseado(this.charlas, this.errores);
  final List<CharlaModel> charlas;
  final List<String> errores;
}

/// Lectura y parsing de archivos CSV de charlas.
///
/// Columnas requeridas (en cualquier orden, la primera fila es la cabecera):
/// id, titulo, ponente, area, fecha (yyyy-MM-dd), hora_inicio (HH:mm),
/// duracion_horas, lugar. Opcional: descripcion.
class CharlaCsvDataSource {
  const CharlaCsvDataSource();

  static const rutaAsset = 'assets/charlas_cc_unsaac.csv';
  static const columnasRequeridas = [
    'id', 'titulo', 'ponente', 'area', 'fecha', 'hora_inicio', 'duracion_horas', 'lugar',
  ];

  Future<String> leerAsset() => rootBundle.loadString(rutaAsset);

  CsvParseado parsear(String contenido) {
    // Se quita el BOM que agrega Excel al guardar como "CSV UTF-8".
    final texto = contenido.replaceFirst('﻿', '');
    final filas = csv.decode(texto).where((f) => f.any((c) => c.toString().trim().isNotEmpty)).toList();
    if (filas.isEmpty) return const CsvParseado([], ['El archivo no tiene filas']);

    final cabecera = filas.first.map((c) => c.toString().trim().toLowerCase()).toList();
    final faltantes = columnasRequeridas.where((c) => !cabecera.contains(c)).toList();
    if (faltantes.isNotEmpty) {
      return CsvParseado([], ['Faltan columnas en la cabecera: ${faltantes.join(', ')}']);
    }

    final charlas = <CharlaModel>[];
    final errores = <String>[];
    for (var i = 1; i < filas.length; i++) {
      final fila = filas[i];
      try {
        final mapa = <String, dynamic>{
          for (var j = 0; j < cabecera.length && j < fila.length; j++) cabecera[j]: fila[j],
        };
        for (final col in columnasRequeridas) {
          if ((mapa[col]?.toString().trim() ?? '').isEmpty) {
            throw FormatException('columna "$col" vacía');
          }
        }
        charlas.add(CharlaModel.fromMap(mapa));
      } catch (e) {
        final detalle = e is FormatException ? e.message : e.toString();
        errores.add('Fila ${i + 1}: $detalle');
      }
    }
    return CsvParseado(charlas, errores);
  }
}
