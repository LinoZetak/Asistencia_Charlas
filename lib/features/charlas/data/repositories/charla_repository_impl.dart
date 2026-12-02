import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/charla.dart';
import '../../domain/repositories/charla_repository.dart';
import '../datasources/charla_csv_datasource.dart';
import '../datasources/charla_local_datasource.dart';
import '../datasources/charla_remote_datasource.dart';
import '../models/charla_model.dart';

class CharlaRepositoryImpl implements CharlaRepository {
  const CharlaRepositoryImpl(this._local, this._remoto, this._csv);

  final CharlaLocalDataSource _local;
  final CharlaRemoteDataSource _remoto;
  final CharlaCsvDataSource _csv;

  @override
  Future<List<Charla>> obtenerCharlas() => _local.listar();

  @override
  Future<Charla?> obtenerCharla(String id) => _local.obtener(id);

  @override
  Future<void> precargarCatalogoSiVacio() async {
    if (await _local.contar() > 0) return;
    final parseado = _csv.parsear(await _csv.leerAsset());
    await _local.guardarTodas(parseado.charlas);
  }

  @override
  Future<void> sincronizarCatalogo() async {
    final remotas = await _remoto.listar();
    // Si el servidor aún no tiene charlas se conserva la precarga del CSV.
    if (remotas.isNotEmpty) await _local.guardarTodas(remotas);
  }

  @override
  Future<ResultadoImportacion> importarCsv(String contenido) async {
    final parseado = _csv.parsear(contenido);
    if (parseado.charlas.isEmpty) {
      return ResultadoImportacion(importadas: 0, errores: parseado.errores, enServidor: false);
    }
    var enServidor = true;
    try {
      await _remoto.guardar(parseado.charlas);
    } catch (_) {
      enServidor = false;
    }
    await _local.guardarTodas(parseado.charlas);
    return ResultadoImportacion(
      importadas: parseado.charlas.length,
      errores: parseado.errores,
      enServidor: enServidor,
      charlas: parseado.charlas,
    );
  }

  @override
  Future<String> leerCsvIncluido() => _csv.leerAsset();

  @override
  Future<void> guardarCharla(Charla charla) async {
    final modelo = CharlaModel.desdeEntidad(charla);
    await _remoto.guardar([modelo]);
    await _local.guardarTodas([modelo]);
  }

  @override
  Future<String> obtenerSecretoQr(String charlaId) async {
    try {
      final secreto = await _remoto.secretoQr(charlaId);
      await _local.guardarSecretoQr(charlaId, secreto);
      return secreto;
    } catch (_) {
      final cache = await _local.secretoQr(charlaId);
      if (cache != null) return cache;
      throw const AppException(
        'No se pudo obtener la clave del QR. Verifica tu conexión y que la charla '
        'exista en el servidor (impórtala desde el CSV).',
      );
    }
  }
}
