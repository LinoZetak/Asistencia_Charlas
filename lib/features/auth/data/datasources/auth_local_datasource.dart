import 'dart:convert';

import '../../../../core/database/app_database.dart';
import '../models/usuario_model.dart';

/// Guarda el perfil en SQLite para poder abrir la app sin Internet.
class AuthLocalDataSource {
  const AuthLocalDataSource(this._db);
  final AppDatabase _db;

  static const _clave = 'perfil_usuario';

  Future<UsuarioModel?> leerPerfil() async {
    final json = await _db.leerMeta(_clave);
    return json == null ? null : UsuarioModel.fromJson(jsonDecode(json) as Map<String, dynamic>);
  }

  Future<void> guardarPerfil(UsuarioModel u) => _db.guardarMeta(_clave, jsonEncode(u.toJson()));

  Future<void> borrarPerfil() => _db.borrarMeta(_clave);
}
