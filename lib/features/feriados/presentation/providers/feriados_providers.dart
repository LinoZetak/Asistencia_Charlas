import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../../core/providers.dart';
import '../../data/datasources/feriado_local_datasource.dart';
import '../../data/datasources/feriado_remote_datasource.dart';
import '../../data/repositories/feriado_repository_impl.dart';
import '../../domain/entities/feriado.dart';
import '../../domain/repositories/feriado_repository.dart';

final httpClientProvider = Provider<http.Client>((ref) {
  final cliente = http.Client();
  ref.onDispose(cliente.close);
  return cliente;
});

final feriadoRepositoryProvider = Provider<FeriadoRepository>(
  (ref) => FeriadoRepositoryImpl(
    FeriadoLocalDataSource(ref.watch(databaseProvider)),
    FeriadoRemoteDataSource(ref.watch(httpClientProvider)),
  ),
);

/// Feriados del año. Si al abrir no había Internet, se reintenta solo cuando vuelve la red
/// (lo ya descargado sale de la caché SQLite, así que no repite la petición).
final feriadosDelAnioProvider = FutureProvider.family<List<Feriado>, int>((ref, anio) {
  ref.watch(conectividadProvider);
  return ref.watch(feriadoRepositoryProvider).feriadosDelAnio(anio);
});

/// Feriado que cae en ese día, o `null` (también mientras carga o sin red).
final feriadoDelDiaProvider = Provider.family<Feriado?, DateTime>((ref, dia) {
  final lista = ref.watch(feriadosDelAnioProvider(dia.year)).value ?? const [];
  return feriadoEn(lista, dia);
});
