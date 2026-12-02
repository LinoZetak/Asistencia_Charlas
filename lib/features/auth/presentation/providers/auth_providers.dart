import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../data/datasources/auth_local_datasource.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/usuario.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/auth_usecases.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepositoryImpl(
    AuthRemoteDataSource(ref.watch(supabaseProvider)),
    AuthLocalDataSource(ref.watch(databaseProvider)),
  ),
);

/// Estado de la sesión: `null` = sin sesión.
final authControllerProvider = AsyncNotifierProvider<AuthController, Usuario?>(AuthController.new);

class AuthController extends AsyncNotifier<Usuario?> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  Future<Usuario?> build() => _repo.usuarioActual();

  Future<void> iniciarSesion(String identificador, String password) async {
    final usuario = await IniciarSesion(_repo)(identificador, password);
    state = AsyncData(usuario);
  }

  Future<void> registrar({
    required String codigo,
    required String nombres,
    required String apellidos,
    required String password,
  }) async {
    final usuario = await RegistrarEstudiante(_repo)(
      codigo: codigo,
      nombres: nombres,
      apellidos: apellidos,
      password: password,
    );
    state = AsyncData(usuario);
  }

  Future<void> cerrarSesion() async {
    await _repo.cerrarSesion();
    state = const AsyncData(null);
  }
}

/// Atajo al usuario logueado (lanza si no hay sesión; usar en pantallas protegidas).
final usuarioActualProvider = Provider<Usuario>(
  (ref) => ref.watch(authControllerProvider).value!,
);
