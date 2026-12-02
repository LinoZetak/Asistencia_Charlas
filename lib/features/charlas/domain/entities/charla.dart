class Charla {
  const Charla({
    required this.id,
    required this.titulo,
    required this.ponente,
    required this.area,
    required this.fecha,
    required this.horaInicio,
    required this.duracionHoras,
    required this.lugar,
    this.descripcion = '',
  });

  final String id;
  final String titulo;
  final String ponente;
  final String area;

  /// Solo la fecha (sin hora).
  final DateTime fecha;

  /// Formato "HH:mm".
  final String horaInicio;
  final double duracionHoras;
  final String lugar;
  final String descripcion;

  DateTime get inicio {
    final partes = horaInicio.split(':');
    return DateTime(fecha.year, fecha.month, fecha.day, int.parse(partes[0]), int.parse(partes[1]));
  }

  DateTime get fin => inicio.add(Duration(minutes: (duracionHoras * 60).round()));

  bool get yaPaso => DateTime.now().isAfter(fin);
}

/// Criterios de filtrado del catálogo.
class FiltroCharlas {
  const FiltroCharlas({this.texto = '', this.area, this.ponente, this.fecha});

  final String texto;
  final String? area;
  final String? ponente;
  final DateTime? fecha;

  bool get activo => texto.isNotEmpty || area != null || ponente != null || fecha != null;

  FiltroCharlas copyWith({
    String? texto,
    String? Function()? area,
    String? Function()? ponente,
    DateTime? Function()? fecha,
  }) =>
      FiltroCharlas(
        texto: texto ?? this.texto,
        area: area != null ? area() : this.area,
        ponente: ponente != null ? ponente() : this.ponente,
        fecha: fecha != null ? fecha() : this.fecha,
      );

  bool coincide(Charla c) {
    final t = texto.toLowerCase();
    if (t.isNotEmpty &&
        !c.titulo.toLowerCase().contains(t) &&
        !c.ponente.toLowerCase().contains(t) &&
        !c.descripcion.toLowerCase().contains(t)) {
      return false;
    }
    if (area != null && c.area != area) return false;
    if (ponente != null && c.ponente != ponente) return false;
    if (fecha != null &&
        (c.fecha.year != fecha!.year || c.fecha.month != fecha!.month || c.fecha.day != fecha!.day)) {
      return false;
    }
    return true;
  }
}
