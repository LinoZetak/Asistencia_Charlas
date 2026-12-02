import '../../../../core/utils/formatos.dart';
import '../../domain/entities/charla.dart';

class CharlaModel extends Charla {
  const CharlaModel({
    required super.id,
    required super.titulo,
    required super.ponente,
    required super.area,
    required super.fecha,
    required super.horaInicio,
    required super.duracionHoras,
    required super.lugar,
    super.descripcion,
  });

  factory CharlaModel.desdeEntidad(Charla c) => CharlaModel(
        id: c.id,
        titulo: c.titulo,
        ponente: c.ponente,
        area: c.area,
        fecha: c.fecha,
        horaInicio: c.horaInicio,
        duracionHoras: c.duracionHoras,
        lugar: c.lugar,
        descripcion: c.descripcion,
      );

  /// Sirve para filas de SQLite, JSON de Supabase y filas del CSV,
  /// porque los tres usan las mismas columnas.
  factory CharlaModel.fromMap(Map<String, dynamic> m) => CharlaModel(
        id: m['id'].toString().trim(),
        titulo: m['titulo'].toString().trim(),
        ponente: m['ponente'].toString().trim(),
        area: m['area'].toString().trim(),
        fecha: DateTime.parse(m['fecha'].toString().trim()),
        horaInicio: _normalizarHora(m['hora_inicio'].toString()),
        duracionHoras: double.parse(m['duracion_horas'].toString().trim()),
        lugar: m['lugar'].toString().trim(),
        descripcion: (m['descripcion'] ?? '').toString().trim(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'titulo': titulo,
        'ponente': ponente,
        'area': area,
        'fecha': fechaIso(fecha),
        'hora_inicio': horaInicio,
        'duracion_horas': duracionHoras,
        'lugar': lugar,
        'descripcion': descripcion,
      };

  static String _normalizarHora(String h) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(h.trim());
    if (m == null) throw FormatException('hora inválida "$h"');
    final hh = int.parse(m[1]!), mm = int.parse(m[2]!);
    if (hh > 23 || mm > 59) throw FormatException('hora inválida "$h"');
    return '${hh.toString().padLeft(2, '0')}:${m[2]}';
  }
}
