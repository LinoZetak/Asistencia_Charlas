import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/asistencia.dart';
import '../models/asistencia_model.dart';

/// Cola offline de asistencias en SQLite + archivos de comprobantes en disco.
class AsistenciaLocalDataSource {
  const AsistenciaLocalDataSource(this._db);
  final AppDatabase _db;

  static const _tabla = AppDatabase.tablaAsistencias;

  /// Inserta o reemplaza (el UNIQUE charla/estudiante sustituye un registro rechazado).
  Future<void> guardar(AsistenciaModel a) =>
      _db.db.insert(_tabla, a.toLocal(), conflictAlgorithm: ConflictAlgorithm.replace);

  Future<AsistenciaModel?> deCharla(String estudianteId, String charlaId) async {
    final filas = await _db.db.query(
      _tabla,
      where: 'estudiante_id = ? AND charla_id = ?',
      whereArgs: [estudianteId, charlaId],
    );
    return filas.isEmpty ? null : AsistenciaModel.fromLocal(filas.first);
  }

  Future<List<AsistenciaModel>> deEstudiante(String estudianteId) async {
    final filas = await _db.db.query(
      _tabla,
      where: 'estudiante_id = ?',
      whereArgs: [estudianteId],
      orderBy: 'registrado_en DESC',
    );
    return filas.map(AsistenciaModel.fromLocal).toList();
  }

  /// Cola offline: registros que aún no se enviaron al servidor.
  Future<List<AsistenciaModel>> pendientesDeEnvio(String estudianteId) async {
    final filas = await _db.db.query(
      _tabla,
      where: 'estudiante_id = ? AND sync_status = ?',
      whereArgs: [estudianteId, SyncStatus.pendiente.name],
      orderBy: 'registrado_en',
    );
    return filas.map(AsistenciaModel.fromLocal).toList();
  }

  Future<int> contarNoSincronizadas(String estudianteId) async =>
      Sqflite.firstIntValue(
        await _db.db.rawQuery('SELECT COUNT(*) FROM $_tabla WHERE estudiante_id = ? AND sync_status = ?', [
          estudianteId,
          SyncStatus.pendiente.name,
        ]),
      ) ??
      0;

  /// Sustituye los registros ya sincronizados por la versión del servidor,
  /// sin tocar los que siguen en la cola offline.
  Future<void> reemplazarSincronizadas(String estudianteId, List<AsistenciaModel> remotas) async {
    await _db.db.transaction((txn) async {
      final pendientes = (await txn.query(
        _tabla,
        columns: ['charla_id'],
        where: 'estudiante_id = ? AND sync_status = ?',
        whereArgs: [estudianteId, SyncStatus.pendiente.name],
      )).map((f) => f['charla_id'] as String).toSet();

      await txn.delete(
        _tabla,
        where: 'estudiante_id = ? AND sync_status = ?',
        whereArgs: [estudianteId, SyncStatus.sincronizado.name],
      );
      for (final r in remotas) {
        if (pendientes.contains(r.charlaId)) continue;
        await txn.insert(_tabla, r.toLocal(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  /// Copia el comprobante a la carpeta privada de la app para que sobreviva
  /// hasta que se pueda subir.
  Future<String> guardarArchivo(String asistenciaId, Uint8List bytes, String extension) async {
    final dir = Directory(p.join((await getApplicationDocumentsDirectory()).path, 'comprobantes'));
    await dir.create(recursive: true);
    final archivo = File(p.join(dir.path, '$asistenciaId.$extension'));
    await archivo.writeAsBytes(bytes, flush: true);
    return archivo.path;
  }
}
