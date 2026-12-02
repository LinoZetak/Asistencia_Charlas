import 'dart:convert';

import '../../../../core/database/app_database.dart';
import '../models/feriado_model.dart';

/// Caché en SQLite (tabla `meta`): los feriados de un año se descargan una sola vez.
class FeriadoLocalDataSource {
  FeriadoLocalDataSource(this._db);

  final AppDatabase _db;

  String _clave(int anio) => 'feriados_PE_$anio';

  Future<List<FeriadoModel>?> leer(int anio) async {
    final texto = await _db.leerMeta(_clave(anio));
    if (texto == null) return null;
    return FeriadoModel.listaDesdeJson(jsonDecode(texto) as List<dynamic>);
  }

  Future<void> guardar(int anio, List<FeriadoModel> feriados) =>
      _db.guardarMeta(_clave(anio), jsonEncode([for (final f in feriados) f.toJson()]));
}
