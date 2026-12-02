import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/supabase_config.dart';
import '../../../../core/utils/qr_token.dart';
import '../../domain/entities/asistencia.dart';
import '../models/asistencia_model.dart';

class AsistenciaRemoteDataSource {
  const AsistenciaRemoteDataSource(this._client);
  final SupabaseClient _client;

  StorageFileApi get _bucket => _client.storage.from(SupabaseConfig.bucketComprobantes);

  Future<AsistenciaModel> enviarQr(AsistenciaModel a) async {
    final token = QrToken.decodificar(a.qrPayload ?? '')!;
    final fila = await _client.rpc(
      'registrar_asistencia_qr',
      params: {
        'p_id': a.id,
        'p_charla_id': token.charlaId,
        'p_ventana': token.ventana,
        'p_firma': token.firma,
        'p_registrado_en': a.registradoEn.toUtc().toIso8601String(),
      },
    );
    return AsistenciaModel.fromRemoto(Map<String, dynamic>.from(fila as Map));
  }

  /// Sube el archivo a Storage y registra la asistencia como pendiente de validación.
  Future<AsistenciaModel> enviarComprobante(AsistenciaModel a) async {
    final archivo = File(a.comprobanteLocal!);
    final ext = p.extension(archivo.path).replaceFirst('.', '').toLowerCase();
    final ruta = '${a.estudianteId}/${a.id}.$ext';
    await _bucket.upload(
      ruta,
      archivo,
      fileOptions: FileOptions(upsert: true, contentType: ext == 'pdf' ? 'application/pdf' : 'image/$ext'),
    );
    final fila = await _client.rpc(
      'registrar_asistencia_comprobante',
      params: {
        'p_id': a.id,
        'p_charla_id': a.charlaId,
        'p_comprobante_path': ruta,
        'p_registrado_en': a.registradoEn.toUtc().toIso8601String(),
      },
    );
    return AsistenciaModel.fromRemoto(Map<String, dynamic>.from(fila as Map));
  }

  Future<List<AsistenciaModel>> deEstudiante(String estudianteId) async {
    final filas = await _client.from('asistencias').select().eq('estudiante_id', estudianteId);
    return filas.map(AsistenciaModel.fromRemoto).toList();
  }

  static const _conPerfil = '*, profiles(codigo, nombres, apellidos, email)';

  Future<List<AsistenteCharla>> deCharla(String charlaId) async {
    final filas = await _client
        .from('asistencias')
        .select(_conPerfil)
        .eq('charla_id', charlaId)
        .order('registrado_en');
    return filas.map(_asistente).toList();
  }

  /// Comprobantes de todas las charlas que el admin aún no valida ni rechaza.
  Future<List<AsistenteCharla>> comprobantesPorRevisar() async {
    final filas = await _client
        .from('asistencias')
        .select(_conPerfil)
        .eq('metodo', MetodoAsistencia.comprobante.name)
        .eq('estado', EstadoAsistencia.pendiente.name)
        .order('registrado_en');
    return filas.map(_asistente).toList();
  }

  /// Emite un evento cada vez que cambia la tabla `asistencias` (Supabase Realtime).
  /// Requiere que la tabla esté en la publicación `supabase_realtime` (ver schema.sql).
  Stream<void> cambios() {
    RealtimeChannel? canal;
    late final StreamController<void> controller;
    controller = StreamController<void>(
      onListen: () {
        canal = _client
            .channel('asistencias-admin')
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'asistencias',
              callback: (_) => controller.add(null),
            )
            .subscribe((estado, error) {
              // Visible en la consola de `flutter run` / DevTools del navegador.
              debugPrint('[Realtime asistencias] $estado${error != null ? ' — $error' : ''}');
            });
      },
      onCancel: () async {
        if (canal != null) await _client.removeChannel(canal!);
      },
    );
    return controller.stream;
  }

  AsistenteCharla _asistente(Map<String, dynamic> f) {
    final perfil = (f['profiles'] as Map?) ?? const {};
    final nombre = '${perfil['nombres'] ?? ''} ${perfil['apellidos'] ?? ''}'.trim();
    return AsistenteCharla(
      asistencia: AsistenciaModel.fromRemoto(f),
      nombreEstudiante: nombre.isEmpty ? (perfil['email'] ?? 'Estudiante') as String : nombre,
      codigoEstudiante: perfil['codigo'] as String?,
    );
  }

  Future<void> cambiarEstado(String id, EstadoAsistencia estado, {String? motivo}) => _client
      .from('asistencias')
      .update({
        'estado': estado.name,
        'motivo_rechazo': estado == EstadoAsistencia.rechazado ? motivo : null,
      })
      .eq('id', id);

  Future<String> urlFirmada(String path) => _bucket.createSignedUrl(path, 3600);
}
