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
        fecha: _parsearFecha(m['fecha'].toString()),
        horaInicio: _normalizarHora(m['hora_inicio'].toString()),
        duracionHoras: _parsearDuracion(m['duracion_horas'].toString()),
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

  /// Acepta `AAAA-MM-DD` (formato del CSV, SQLite y Supabase) y `DD/MM/AAAA`
  /// (el que usa Excel en español al guardar). Rechaza fechas inexistentes
  /// como 2026-02-30, que `DateTime.parse` convertiría en silencio al 2 de marzo.
  static DateTime _parsearFecha(String f) {
    final t = f.trim();
    final iso = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})').firstMatch(t);
    final latina = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$').firstMatch(t);
    final (a, mes, d) = iso != null
        ? (int.parse(iso[1]!), int.parse(iso[2]!), int.parse(iso[3]!))
        : latina != null
            ? (int.parse(latina[3]!), int.parse(latina[2]!), int.parse(latina[1]!))
            : throw FormatException('fecha inválida "$t" (usa AAAA-MM-DD, p. ej. 2026-12-15)');
    final fecha = DateTime(a, mes, d);
    if (fecha.year != a || fecha.month != mes || fecha.day != d) {
      throw FormatException('la fecha "$t" no existe en el calendario');
    }
    return fecha;
  }

  /// Número de horas mayor que 0; acepta coma decimal de Excel en español ("1,5").
  static double _parsearDuracion(String v) {
    final t = v.trim();
    final horas = double.tryParse(t.replaceAll(',', '.'));
    if (horas == null) throw FormatException('duración inválida "$t" (debe ser un número de horas, p. ej. 2 o 1.5)');
    if (horas <= 0) throw FormatException('la duración debe ser mayor que 0 (se indicó "$t")');
    return horas;
  }

  static String _normalizarHora(String h) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(h.trim());
    if (m == null) throw FormatException('hora inválida "${h.trim()}" (usa HH:mm, p. ej. 09:30)');
    final hh = int.parse(m[1]!), mm = int.parse(m[2]!);
    if (hh > 23 || mm > 59) throw FormatException('hora inválida "${h.trim()}" (de 00:00 a 23:59)');
    return '${hh.toString().padLeft(2, '0')}:${m[2]}';
  }
}
