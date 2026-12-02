import 'package:intl/intl.dart';

final _fecha = DateFormat("EEE d 'de' MMM, y", 'es');
final _fechaCorta = DateFormat('dd/MM/yyyy', 'es');
final _fechaHora = DateFormat('dd/MM/yyyy HH:mm', 'es');

String formatoFecha(DateTime d) => _fecha.format(d);
String formatoFechaCorta(DateTime d) => _fechaCorta.format(d);
String formatoFechaHora(DateTime d) => _fechaHora.format(d.toLocal());

/// Formato ISO yyyy-MM-dd usado en SQLite, CSV y Supabase.
String fechaIso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String formatoHoras(double h) => h == h.roundToDouble() ? '${h.toInt()} h' : '${h.toStringAsFixed(1)} h';
