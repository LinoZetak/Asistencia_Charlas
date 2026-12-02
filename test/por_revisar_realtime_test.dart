import 'dart:async';

import 'package:asistencia_charlas/features/asistencia/domain/entities/asistencia.dart';
import 'package:asistencia_charlas/features/asistencia/domain/repositories/asistencia_repository.dart';
import 'package:asistencia_charlas/features/asistencia/presentation/providers/asistencia_providers.dart';
import 'package:asistencia_charlas/features/auth/domain/entities/usuario.dart';
import 'package:asistencia_charlas/features/auth/presentation/providers/auth_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Repositorio falso: simula el servidor y los eventos de Supabase Realtime.
class _RepoFalso implements AsistenciaRepository {
  final pendientes = <AsistenteCharla>[];
  final eventos = StreamController<void>.broadcast();

  @override
  Future<List<AsistenteCharla>> comprobantesPorRevisar() async => List.of(pendientes);

  @override
  Stream<void> cambiosEnAsistencias() => eventos.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

AsistenteCharla _comprobante(String id) => AsistenteCharla(
      asistencia: Asistencia(
        id: id,
        charlaId: 'CC-1',
        estudianteId: 'e-$id',
        metodo: MetodoAsistencia.comprobante,
        estado: EstadoAsistencia.pendiente,
        registradoEn: DateTime(2026, 12, 1),
        syncStatus: SyncStatus.sincronizado,
      ),
      nombreEstudiante: 'Estudiante $id',
      codigoEstudiante: null,
    );

void main() {
  test('la bandeja "Por revisar" se actualiza sola al llegar un evento de Realtime', () async {
    final repo = _RepoFalso();
    final container = ProviderContainer(overrides: [
      asistenciaRepositoryProvider.overrideWithValue(repo),
      usuarioActualProvider.overrideWithValue(
        const Usuario(id: 'admin', email: 'a@unsaac.edu.pe', nombres: 'A', apellidos: 'B', rol: Rol.admin),
      ),
    ]);
    addTearDown(container.dispose);

    // Como la campana del inicio: mantiene el provider escuchado.
    final sub = container.listen(comprobantesPorRevisarProvider, (_, _) {});
    expect(await container.read(comprobantesPorRevisarProvider.future), isEmpty);

    // Un estudiante envía un comprobante → el servidor emite un evento.
    repo.pendientes.add(_comprobante('1'));
    repo.eventos.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(await container.read(comprobantesPorRevisarProvider.future), hasLength(1));

    // Llega otro.
    repo.pendientes.add(_comprobante('2'));
    repo.eventos.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(await container.read(comprobantesPorRevisarProvider.future), hasLength(2));

    sub.close();
  });
}
