import '../../../../core/errors/app_exception.dart';
import '../entities/usuario.dart';
import '../repositories/auth_repository.dart';

class IniciarSesion {
  const IniciarSesion(this._repo);
  final AuthRepository _repo;

  Future<Usuario> call(String identificador, String password) {
    if (identificador.trim().isEmpty || password.isEmpty) {
      throw const AppException('Ingresa tu código/correo y contraseña');
    }
    return _repo.iniciarSesion(identificador: identificador.trim(), password: password);
  }
}

class RegistrarEstudiante {
  const RegistrarEstudiante(this._repo);
  final AuthRepository _repo;

  static final _codigoValido = RegExp(r'^\d{6}$');

  Future<Usuario> call({
    required String codigo,
    required String nombres,
    required String apellidos,
    required String password,
  }) {
    if (!_codigoValido.hasMatch(codigo.trim())) {
      throw const AppException('El código universitario debe tener 6 dígitos');
    }
    if (password.length < 6) {
      throw const AppException('La contraseña debe tener al menos 6 caracteres');
    }
    return _repo.registrarEstudiante(
      codigo: codigo.trim(),
      nombres: nombres.trim(),
      apellidos: apellidos.trim(),
      password: password,
    );
  }
}
