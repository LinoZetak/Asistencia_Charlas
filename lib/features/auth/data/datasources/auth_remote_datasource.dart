import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/supabase_config.dart';
import '../../../../core/errors/app_exception.dart';
import '../models/usuario_model.dart';

class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._client);
  final SupabaseClient _client;

  String? get uidSesion => _client.auth.currentUser?.id;

  /// El código universitario se traduce a `<codigo>@unsaac.edu.pe`.
  static String aCorreo(String identificador) => identificador.contains('@')
      ? identificador.toLowerCase()
      : '$identificador@${SupabaseConfig.dominioInstitucional}';

  Future<String> iniciarSesion(String identificador, String password) async {
    try {
      final r = await _client.auth.signInWithPassword(
        email: aCorreo(identificador),
        password: password,
      );
      return r.user!.id;
    } on AuthException catch (e) {
      if (e.message.toLowerCase().contains('invalid login')) {
        throw const AppException('Código/correo o contraseña incorrectos');
      }
      throw AppException(e.message);
    }
  }

  Future<String> registrar({
    required String codigo,
    required String nombres,
    required String apellidos,
    required String password,
  }) async {
    try {
      final r = await _client.auth.signUp(
        email: aCorreo(codigo),
        password: password,
        data: {'codigo': codigo, 'nombres': nombres, 'apellidos': apellidos},
      );
      if (r.session == null) {
        throw const AppException(
          'Cuenta creada, pero Supabase exige confirmar el correo. '
          'Desactiva "Confirm email" en Authentication > Providers > Email.',
        );
      }
      return r.user!.id;
    } on AuthException catch (e) {
      if (e.message.toLowerCase().contains('already registered')) {
        throw const AppException('Ese código universitario ya está registrado');
      }
      throw AppException(e.message);
    }
  }

  Future<UsuarioModel> obtenerPerfil(String uid) async {
    final fila = await _client.from('profiles').select().eq('id', uid).single();
    return UsuarioModel.fromJson(fila);
  }

  Future<void> cerrarSesion() => _client.auth.signOut();
}
