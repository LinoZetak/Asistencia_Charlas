import '../../../../core/errors/app_exception.dart';
import '../entities/charla.dart';
import '../repositories/charla_repository.dart';

class GuardarCharla {
  const GuardarCharla(this._repo);
  final CharlaRepository _repo;

  Future<void> call(Charla c) {
    if (c.titulo.trim().isEmpty || c.ponente.trim().isEmpty || c.area.trim().isEmpty) {
      throw const AppException('Título, ponente y área son obligatorios');
    }
    if (c.duracionHoras <= 0 || c.duracionHoras > 12) {
      throw const AppException('La duración debe estar entre 0.5 y 12 horas');
    }
    return _repo.guardarCharla(c);
  }
}

class ImportarCharlasCsv {
  const ImportarCharlasCsv(this._repo);
  final CharlaRepository _repo;

  Future<ResultadoImportacion> call(String contenido) {
    if (contenido.trim().isEmpty) throw const AppException('El archivo CSV está vacío');
    return _repo.importarCsv(contenido);
  }
}
