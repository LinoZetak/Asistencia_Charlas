import '../../../asistencia/domain/entities/asistencia.dart';
import '../entities/estudiante.dart';

/// Consultas del administrador sobre los estudiantes (requiere conexión).
abstract interface class EstudianteRepository {
  /// Todos los estudiantes registrados, ordenados por apellido.
  Future<List<Estudiante>> listarEstudiantes();

  Future<Estudiante?> obtenerEstudiante(String id);

  /// Asistencias del estudiante en todas las charlas.
  Future<List<Asistencia>> asistenciasDe(String estudianteId);
}
