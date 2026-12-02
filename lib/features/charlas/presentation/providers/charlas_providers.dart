import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../data/datasources/charla_csv_datasource.dart';
import '../../data/datasources/charla_local_datasource.dart';
import '../../data/datasources/charla_remote_datasource.dart';
import '../../data/repositories/charla_repository_impl.dart';
import '../../domain/entities/charla.dart';
import '../../domain/repositories/charla_repository.dart';
import '../../domain/usecases/charla_usecases.dart';

final charlaRepositoryProvider = Provider<CharlaRepository>(
  (ref) => CharlaRepositoryImpl(
    CharlaLocalDataSource(ref.watch(databaseProvider)),
    CharlaRemoteDataSource(ref.watch(supabaseProvider)),
    const CharlaCsvDataSource(),
  ),
);

/// Catálogo completo (offline-first: siempre se lee de SQLite).
final charlasProvider = AsyncNotifierProvider<CharlasController, List<Charla>>(CharlasController.new);

class CharlasController extends AsyncNotifier<List<Charla>> {
  CharlaRepository get _repo => ref.read(charlaRepositoryProvider);

  @override
  Future<List<Charla>> build() async {
    await _repo.precargarCatalogoSiVacio();
    return _repo.obtenerCharlas();
  }

  /// Vuelve a leer la caché local (p. ej. tras una sincronización).
  Future<void> recargar() async => state = AsyncData(await _repo.obtenerCharlas());

  /// Descarga desde el servidor; si no hay red, se queda con la caché.
  Future<void> refrescarDesdeServidor() async {
    try {
      await _repo.sincronizarCatalogo();
    } finally {
      await recargar();
    }
  }

  Future<void> guardar(Charla charla) async {
    await GuardarCharla(_repo)(charla);
    await recargar();
  }

  /// Si [contenido] es `null` se importa el CSV incluido en la app.
  Future<ResultadoImportacion> importarCsv(String? contenido) async {
    final r = await ImportarCharlasCsv(_repo)(contenido ?? await _repo.leerCsvIncluido());
    await recargar();
    return r;
  }
}

final charlaPorIdProvider = Provider.family<Charla?, String>((ref, id) {
  final lista = ref.watch(charlasProvider).value ?? const [];
  for (final c in lista) {
    if (c.id == id) return c;
  }
  return null;
});

final filtroCharlasProvider = NotifierProvider<FiltroController, FiltroCharlas>(FiltroController.new);

class FiltroController extends Notifier<FiltroCharlas> {
  @override
  FiltroCharlas build() => const FiltroCharlas();

  void texto(String t) => state = state.copyWith(texto: t);
  void area(String? a) => state = state.copyWith(area: () => a);
  void ponente(String? p) => state = state.copyWith(ponente: () => p);
  void fecha(DateTime? f) => state = state.copyWith(fecha: () => f);
  void limpiar() => state = const FiltroCharlas();
}

final charlasFiltradasProvider = Provider<AsyncValue<List<Charla>>>((ref) {
  final filtro = ref.watch(filtroCharlasProvider);
  return ref.watch(charlasProvider).whenData((l) => l.where(filtro.coincide).toList());
});

final areasProvider = Provider<List<String>>((ref) {
  final l = ref.watch(charlasProvider).value ?? const [];
  return (l.map((c) => c.area).toSet().toList())..sort();
});

final ponentesProvider = Provider<List<String>>((ref) {
  final l = ref.watch(charlasProvider).value ?? const [];
  return (l.map((c) => c.ponente).toSet().toList())..sort();
});
