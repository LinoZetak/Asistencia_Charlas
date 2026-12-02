/// Error de negocio con un mensaje apto para mostrar al usuario.
class AppException implements Exception {
  const AppException(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Convierte cualquier error en un texto legible para la interfaz.
String mensajeDeError(Object error) {
  if (error is AppException) return error.mensaje;
  final texto = error.toString();
  if (texto.contains('SocketException') ||
      texto.contains('ClientException') ||
      texto.contains('Failed host lookup')) {
    return 'Sin conexión a Internet. Inténtalo nuevamente.';
  }
  return texto.replaceFirst('Exception: ', '');
}
