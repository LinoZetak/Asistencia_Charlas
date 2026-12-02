import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../asistencia/data/models/asistencia_model.dart';
import '../models/estudiante_model.dart';

/// Lecturas en Supabase (API REST). Las políticas RLS solo permiten al
/// administrador ver los perfiles y asistencias de otros estudiantes.
class EstudianteRemoteDataSource {
  const EstudianteRemoteDataSource(this._client);
  final SupabaseClient _client;

  static const _columnas = 'id, email, codigo, nombres, apellidos';

  Future<List<EstudianteModel>> listar() async {
    final filas = await _client
        .from('profiles')
        .select(_columnas)
        .eq('rol', 'estudiante')
        .order('apellidos')
        .order('nombres');
    return filas.map(EstudianteModel.fromJson).toList();
  }

  Future<EstudianteModel?> porId(String id) async {
    final fila = await _client.from('profiles').select(_columnas).eq('id', id).maybeSingle();
    return fila == null ? null : EstudianteModel.fromJson(fila);
  }

  Future<List<AsistenciaModel>> asistenciasDe(String estudianteId) async {
    final filas = await _client.from('asistencias').select().eq('estudiante_id', estudianteId);
    return filas.map(AsistenciaModel.fromRemoto).toList();
  }
}
