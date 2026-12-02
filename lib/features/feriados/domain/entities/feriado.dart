/// Feriado nacional del Perú (fuente: API pública Nager.Date).
class Feriado {
  const Feriado({required this.fecha, required this.nombre});

  /// Solo fecha (sin hora).
  final DateTime fecha;

  /// Nombre en español, p. ej. "Inmaculada Concepción".
  final String nombre;

  bool esEl(DateTime dia) => fecha.year == dia.year && fecha.month == dia.month && fecha.day == dia.day;
}
