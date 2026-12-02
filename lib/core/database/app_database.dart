import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Base de datos local SQLite: caché del catálogo y cola offline de asistencias.
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;

  static const _nombre = 'asistencia_charlas.db';
  static const _version = 2;

  static const tablaCharlas = 'charlas';
  static const tablaAsistencias = 'asistencias';
  static const tablaMeta = 'meta';

  static Future<AppDatabase> abrir() async {
    final String ruta;
    if (kIsWeb) {
      // En el navegador SQLite corre como WebAssembly y guarda en IndexedDB.
      databaseFactory = databaseFactoryFfiWeb;
      ruta = _nombre;
    } else {
      ruta = p.join(await getDatabasesPath(), _nombre);
    }
    final db = await openDatabase(ruta, version: _version, onCreate: _crear, onUpgrade: _migrar);
    return AppDatabase._(db);
  }

  static Future<void> _crear(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tablaCharlas (
        id TEXT PRIMARY KEY,
        titulo TEXT NOT NULL,
        ponente TEXT NOT NULL,
        area TEXT NOT NULL,
        fecha TEXT NOT NULL,
        hora_inicio TEXT NOT NULL,
        duracion_horas REAL NOT NULL,
        lugar TEXT NOT NULL,
        descripcion TEXT NOT NULL DEFAULT '',
        qr_secret TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE $tablaAsistencias (
        id TEXT PRIMARY KEY,
        charla_id TEXT NOT NULL,
        estudiante_id TEXT NOT NULL,
        metodo TEXT NOT NULL,
        estado TEXT NOT NULL,
        qr_payload TEXT,
        comprobante_local TEXT,
        comprobante_path TEXT,
        registrado_en TEXT NOT NULL,
        sync_status TEXT NOT NULL,
        error_sync TEXT,
        motivo_rechazo TEXT,
        UNIQUE (charla_id, estudiante_id)
      )
    ''');
    await db.execute(
      'CREATE TABLE $tablaMeta (clave TEXT PRIMARY KEY, valor TEXT NOT NULL)',
    );
  }

  /// Migraciones para dispositivos que ya tenían una versión anterior de la base.
  static Future<void> _migrar(Database db, int anterior, int nueva) async {
    if (anterior < 2) {
      await db.execute('ALTER TABLE $tablaAsistencias ADD COLUMN motivo_rechazo TEXT');
    }
  }

  Future<String?> leerMeta(String clave) async {
    final filas = await db.query(tablaMeta, where: 'clave = ?', whereArgs: [clave]);
    return filas.isEmpty ? null : filas.first['valor'] as String;
  }

  Future<void> guardarMeta(String clave, String valor) => db.insert(
        tablaMeta,
        {'clave': clave, 'valor': valor},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  Future<void> borrarMeta(String clave) =>
      db.delete(tablaMeta, where: 'clave = ?', whereArgs: [clave]);
}
