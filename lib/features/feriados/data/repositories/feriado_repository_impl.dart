import 'package:flutter/foundation.dart';

import '../../domain/entities/feriado.dart';
import '../../domain/repositories/feriado_repository.dart';
import '../datasources/feriado_local_datasource.dart';
import '../datasources/feriado_remote_datasource.dart';

class FeriadoRepositoryImpl implements FeriadoRepository {
  FeriadoRepositoryImpl(this._local, this._remoto);

  final FeriadoLocalDataSource _local;
  final FeriadoRemoteDataSource _remoto;

  @override
  Future<List<Feriado>> feriadosDelAnio(int anio) async {
    final cache = await _local.leer(anio);
    if (cache != null) return cache;
    try {
      final remotos = await _remoto.feriados(anio);
      await _local.guardar(anio, remotos);
      return remotos;
    } catch (e) {
      // Sin Internet o API caída: no se bloquea nada, solo no aparece el aviso.
      debugPrint('[Feriados] no disponible para $anio: $e');
      return const [];
    }
  }
}
