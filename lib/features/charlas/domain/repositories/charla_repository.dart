import '../entities/charla.dart';

/// Resultado de importar un CSV.
class ResultadoImportacion {
  const ResultadoImportacion({
    required this.importadas,
    required this.errores,
    required this.enServidor,
    this.charlas = const [],
  });

  final int importadas;

  /// Charlas importadas correctamente.
  final List<Charla> charlas;

  /// Mensajes de filas que no se pudieron leer (p. ej. "Fila 4: fecha inválida").
  final List<String> errores;

  /// `false` si solo se guardó localmente (sin conexión o sin permisos).
  final bool enServidor;
}

abstract interface class CharlaRepository {
  /// Catálogo desde la caché local (disponible sin Internet).
  Future<List<Charla>> obtenerCharlas();

  Future<Charla?> obtenerCharla(String id);

  /// Si la caché está vacía, la precarga desde `assets/charlas_cc_unsaac.csv`.
  Future<void> precargarCatalogoSiVacio();

  /// Descarga el catálogo del servidor y actualiza la caché local.
  Future<void> sincronizarCatalogo();

  /// Importa charlas desde el contenido de un CSV (admin).
  Future<ResultadoImportacion> importarCsv(String contenido);

  /// Contenido de `assets/charlas_cc_unsaac.csv` incluido en la app.
  Future<String> leerCsvIncluido();

  /// Crea o actualiza una charla (admin, requiere conexión).
  Future<void> guardarCharla(Charla charla);

  /// Secreto para firmar el QR (admin). Se guarda en caché para uso offline.
  Future<String> obtenerSecretoQr(String charlaId);
}
