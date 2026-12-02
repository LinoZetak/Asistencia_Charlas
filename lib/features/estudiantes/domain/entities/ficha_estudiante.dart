import '../../../asistencia/domain/entities/asistencia.dart';
import '../../../charlas/domain/entities/charla.dart';
import 'estudiante.dart';

/// Situación de un estudiante respecto a una charla del ciclo.
enum EstadoEnCharla { asistio, enRevision, rechazado, noAsistio, proxima }

class CharlaDelEstudiante {
  const CharlaDelEstudiante({required this.charla, required this.estado, this.asistencia});

  final Charla charla;
  final EstadoEnCharla estado;

  /// `null` si no tiene registro en esta charla.
  final Asistencia? asistencia;
}

/// Ficha del estudiante: todas las charlas del ciclo con su estado y un resumen.
class FichaEstudiante {
  const FichaEstudiante({required this.estudiante, required this.charlas});

  final Estudiante estudiante;

  /// Ordenadas de la más reciente a la más antigua.
  final List<CharlaDelEstudiante> charlas;

  /// Cruza el catálogo con las asistencias del estudiante.
  /// Una charla sin registro cuenta como "No asistió" solo si ya terminó;
  /// si aún no termina es "Próxima".
  factory FichaEstudiante.armar({
    required Estudiante estudiante,
    required List<Charla> catalogo,
    required List<Asistencia> asistencias,
    required DateTime ahora,
  }) {
    final porCharla = {for (final a in asistencias) a.charlaId: a};
    final items = [for (final c in catalogo) _item(c, porCharla[c.id], ahora)]
      ..sort((a, b) => b.charla.inicio.compareTo(a.charla.inicio));
    return FichaEstudiante(estudiante: estudiante, charlas: items);
  }

  static CharlaDelEstudiante _item(Charla c, Asistencia? a, DateTime ahora) {
    final estado = switch (a?.estado) {
      EstadoAsistencia.validado => EstadoEnCharla.asistio,
      EstadoAsistencia.pendiente => EstadoEnCharla.enRevision,
      EstadoAsistencia.rechazado => EstadoEnCharla.rechazado,
      null => c.fin.isBefore(ahora) ? EstadoEnCharla.noAsistio : EstadoEnCharla.proxima,
    };
    return CharlaDelEstudiante(charla: c, estado: estado, asistencia: a);
  }

  int cuantas(EstadoEnCharla estado) => charlas.where((c) => c.estado == estado).length;

  /// Horas de las charlas con asistencia validada.
  double get horasValidadas =>
      charlas.where((c) => c.estado == EstadoEnCharla.asistio).fold(0, (total, c) => total + c.charla.duracionHoras);
}
