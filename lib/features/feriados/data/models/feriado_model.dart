import '../../domain/entities/feriado.dart';

/// Mapeo del JSON de Nager.Date:
/// `{"date":"2026-12-08","localName":"Inmaculada Concepción","name":"Immaculate Conception","global":true, ...}`
class FeriadoModel extends Feriado {
  const FeriadoModel({required super.fecha, required super.nombre});

  factory FeriadoModel.fromJson(Map<String, dynamic> json) {
    final p = (json['date'] as String).split('-').map(int.parse).toList();
    final local = (json['localName'] as String?)?.trim() ?? '';
    return FeriadoModel(fecha: DateTime(p[0], p[1], p[2]), nombre: local.isNotEmpty ? local : json['name'] as String);
  }

  Map<String, dynamic> toJson() => {
    'date':
        '${fecha.year.toString().padLeft(4, '0')}-'
        '${fecha.month.toString().padLeft(2, '0')}-${fecha.day.toString().padLeft(2, '0')}',
    'localName': nombre,
    'global': true,
  };

  /// Convierte la respuesta completa; descarta los feriados regionales (`global: false`).
  static List<FeriadoModel> listaDesdeJson(List<dynamic> json) => [
    for (final e in json.cast<Map<String, dynamic>>())
      if (e['global'] != false) FeriadoModel.fromJson(e),
  ];
}
