import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../models/charla_model.dart';

class CharlaLocalDataSource {
  const CharlaLocalDataSource(this._db);
  final AppDatabase _db;

  static const _tabla = AppDatabase.tablaCharlas;

  Future<List<CharlaModel>> listar() async {
    final filas = await _db.db.query(_tabla, orderBy: 'fecha, hora_inicio');
    return filas.map(CharlaModel.fromMap).toList();
  }

  Future<CharlaModel?> obtener(String id) async {
    final filas = await _db.db.query(_tabla, where: 'id = ?', whereArgs: [id]);
    return filas.isEmpty ? null : CharlaModel.fromMap(filas.first);
  }

  Future<int> contar() async =>
      Sqflite.firstIntValue(await _db.db.rawQuery('SELECT COUNT(*) FROM $_tabla')) ?? 0;

  /// Inserta o actualiza sin perder el `qr_secret` ya guardado.
  ///
  /// No se usa `INSERT ... ON CONFLICT DO UPDATE` porque requiere SQLite 3.24+
  /// y Android 10 o anteriores traen versiones más antiguas. En su lugar:
  /// INSERT OR IGNORE (crea si no existe) + UPDATE (actualiza si ya existía).
  Future<void> guardarTodas(List<CharlaModel> charlas) async {
    final batch = _db.db.batch();
    for (final c in charlas) {
      final datos = c.toMap();
      batch.insert(_tabla, datos, conflictAlgorithm: ConflictAlgorithm.ignore);
      batch.update(_tabla, datos, where: 'id = ?', whereArgs: [c.id]);
    }
    await batch.commit(noResult: true);
  }

  Future<String?> secretoQr(String id) async {
    final filas = await _db.db.query(_tabla, columns: ['qr_secret'], where: 'id = ?', whereArgs: [id]);
    return filas.isEmpty ? null : filas.first['qr_secret'] as String?;
  }

  Future<void> guardarSecretoQr(String id, String secreto) =>
      _db.db.update(_tabla, {'qr_secret': secreto}, where: 'id = ?', whereArgs: [id]);
}
