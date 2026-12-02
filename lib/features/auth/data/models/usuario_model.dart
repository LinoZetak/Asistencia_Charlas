import '../../domain/entities/usuario.dart';

class UsuarioModel extends Usuario {
  const UsuarioModel({
    required super.id,
    required super.email,
    required super.nombres,
    required super.apellidos,
    required super.rol,
    super.codigo,
  });

  /// Fila de la tabla `profiles` (Supabase) o JSON guardado en caché.
  factory UsuarioModel.fromJson(Map<String, dynamic> json) => UsuarioModel(
        id: json['id'] as String,
        email: json['email'] as String,
        codigo: json['codigo'] as String?,
        nombres: (json['nombres'] as String?) ?? '',
        apellidos: (json['apellidos'] as String?) ?? '',
        rol: json['rol'] == 'admin' ? Rol.admin : Rol.estudiante,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'codigo': codigo,
        'nombres': nombres,
        'apellidos': apellidos,
        'rol': rol.name,
      };
}
