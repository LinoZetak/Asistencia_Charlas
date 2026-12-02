import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

/// Guarda un archivo generado por la app.
/// - Android / iOS: abre el diálogo del sistema para elegir dónde guardarlo.
/// - Web: lo descarga directamente con el navegador.
///
/// Devuelve `false` si el usuario canceló.
Future<bool> guardarArchivo({
  required String nombre,
  required Uint8List bytes,
  required String mimeType,
}) async {
  final destino = await FilePicker.saveFile(
    fileName: nombre,
    bytes: bytes,
    mimeType: mimeType,
    dialogTitle: 'Guardar $nombre',
  );
  return kIsWeb || destino != null;
}
