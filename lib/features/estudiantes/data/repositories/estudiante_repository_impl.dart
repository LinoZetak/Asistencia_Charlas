import '../../../asistencia/domain/entities/asistencia.dart';
import '../../domain/entities/estudiante.dart';
import '../../domain/repositories/estudiante_repository.dart';
import '../datasources/estudiante_remote_datasource.dart';

class EstudianteRepositoryImpl implements EstudianteRepository {
  const EstudianteRepositoryImpl(this._remoto);
  final EstudianteRemoteDataSource _remoto;

  @override
  Future<List<Estudiante>> listarEstudiantes() => _remoto.listar();

  @override
  Future<Estudiante?> obtenerEstudiante(String id) => _remoto.porId(id);

  @override
  Future<List<Asistencia>> asistenciasDe(String estudianteId) => _remoto.asistenciasDe(estudianteId);
}
