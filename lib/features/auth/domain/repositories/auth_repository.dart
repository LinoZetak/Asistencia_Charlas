import '../entities/usuario.dart';

abstract interface class AuthRepository {
  /// Usuario con sesión activa (funciona sin Internet usando el perfil en caché).
  Future<Usuario?> usuarioActual();

  /// [identificador] puede ser el código universitario o un correo.
  Future<Usuario> iniciarSesion({required String identificador, required String password});

  Future<Usuario> registrarEstudiante({
    required String codigo,
    required String nombres,
    required String apellidos,
    required String password,
  });

  Future<void> cerrarSesion();
}
