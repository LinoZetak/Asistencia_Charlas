import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/charla_model.dart';

/// Acceso a la API REST (PostgREST) de Supabase para la tabla `charlas`.
class CharlaRemoteDataSource {
  const CharlaRemoteDataSource(this._client);
  final SupabaseClient _client;

  Future<List<CharlaModel>> listar() async {
    final filas = await _client.from('charlas').select().order('fecha').order('hora_inicio');
    return filas.map(CharlaModel.fromMap).toList();
  }

  Future<void> guardar(List<CharlaModel> charlas) =>
      _client.from('charlas').upsert(charlas.map((c) => c.toMap()).toList());

  Future<String> secretoQr(String charlaId) async {
    final fila = await _client
        .from('charla_secretos')
        .select('secret')
        .eq('charla_id', charlaId)
        .single();
    return fila['secret'] as String;
  }
}
