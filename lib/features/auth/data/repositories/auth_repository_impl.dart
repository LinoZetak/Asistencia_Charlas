import '../../domain/entities/usuario.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_datasource.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._remoto, this._local);

  final AuthRemoteDataSource _remoto;
  final AuthLocalDataSource _local;

  @override
  Future<Usuario?> usuarioActual() async {
    final uid = _remoto.uidSesion;
    if (uid == null) return null;
    try {
      final perfil = await _remoto.obtenerPerfil(uid);
      await _local.guardarPerfil(perfil);
      return perfil;
    } catch (_) {
      // Sin red: se usa el perfil guardado (modo offline).
      final cache = await _local.leerPerfil();
      return cache?.id == uid ? cache : null;
    }
  }

  @override
  Future<Usuario> iniciarSesion({required String identificador, required String password}) async {
    final uid = await _remoto.iniciarSesion(identificador, password);
    return _cargarYGuardar(uid);
  }

  @override
  Future<Usuario> registrarEstudiante({
    required String codigo,
    required String nombres,
    required String apellidos,
    required String password,
  }) async {
    final uid = await _remoto.registrar(
      codigo: codigo,
      nombres: nombres,
      apellidos: apellidos,
      password: password,
    );
    return _cargarYGuardar(uid);
  }

  Future<Usuario> _cargarYGuardar(String uid) async {
    final perfil = await _remoto.obtenerPerfil(uid);
    await _local.guardarPerfil(perfil);
    return perfil;
  }

  @override
  Future<void> cerrarSesion() async {
    await _local.borrarPerfil();
    try {
      await _remoto.cerrarSesion();
    } catch (_) {
      // Si no hay red, la sesión local de Supabase igualmente se elimina.
    }
  }
}
