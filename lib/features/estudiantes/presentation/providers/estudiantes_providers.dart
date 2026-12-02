import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../asistencia/presentation/providers/asistencia_providers.dart';
import '../../../charlas/presentation/providers/charlas_providers.dart';
import '../../data/datasources/estudiante_remote_datasource.dart';
import '../../data/repositories/estudiante_repository_impl.dart';
import '../../domain/entities/estudiante.dart';
import '../../domain/entities/ficha_estudiante.dart';
import '../../domain/repositories/estudiante_repository.dart';

final estudianteRepositoryProvider = Provider<EstudianteRepository>(
  (ref) => EstudianteRepositoryImpl(EstudianteRemoteDataSource(ref.watch(supabaseProvider))),
);

/// Lista completa de estudiantes; el filtrado se hace en el teléfono para que
/// la búsqueda sea instantánea e ignore tildes.
final estudiantesProvider = FutureProvider.autoDispose<List<Estudiante>>(
  (ref) => ref.watch(estudianteRepositoryProvider).listarEstudiantes(),
);

/// Ficha de un estudiante. Se recalcula sola si cambia alguna asistencia (Realtime).
final fichaEstudianteProvider = FutureProvider.autoDispose.family<FichaEstudiante, String>((ref, id) async {
  ref.watch(cambiosAsistenciasProvider);
  final repo = ref.watch(estudianteRepositoryProvider);
  final catalogo = await ref.watch(charlasProvider.future);
  final (estudiante, asistencias) = await (repo.obtenerEstudiante(id), repo.asistenciasDe(id)).wait;
  if (estudiante == null) throw StateError('Estudiante no encontrado');
  return FichaEstudiante.armar(
    estudiante: estudiante,
    catalogo: catalogo,
    asistencias: asistencias,
    ahora: DateTime.now(),
  );
});
