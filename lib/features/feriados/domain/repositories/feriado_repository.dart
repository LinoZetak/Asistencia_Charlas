import '../entities/feriado.dart';

abstract interface class FeriadoRepository {
  /// Feriados nacionales del año. Usa la caché local si existe; si no hay
  /// Internet ni caché devuelve una lista vacía (la app sigue funcionando).
  Future<List<Feriado>> feriadosDelAnio(int anio);
}

/// Busca el feriado que cae en [dia], o `null`.
Feriado? feriadoEn(List<Feriado> feriados, DateTime dia) {
  for (final f in feriados) {
    if (f.esEl(dia)) return f;
  }
  return null;
}
