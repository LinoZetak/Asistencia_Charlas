import '../../domain/entities/estudiante.dart';

/// Fila de la tabla `profiles` de Supabase.
class EstudianteModel extends Estudiante {
  const EstudianteModel({
    required super.id,
    required super.email,
    required super.nombres,
    required super.apellidos,
    super.codigo,
  });

  factory EstudianteModel.fromJson(Map<String, dynamic> json) => EstudianteModel(
    id: json['id'] as String,
    email: (json['email'] as String?) ?? '',
    codigo: json['codigo'] as String?,
    nombres: (json['nombres'] as String?) ?? '',
    apellidos: (json['apellidos'] as String?) ?? '',
  );
}
