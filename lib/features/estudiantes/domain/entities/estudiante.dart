/// Estudiante registrado (perfil), visto por el administrador.
class Estudiante {
  const Estudiante({
    required this.id,
    required this.email,
    required this.nombres,
    required this.apellidos,
    this.codigo,
  });

  final String id;
  final String email;
  final String? codigo;
  final String nombres;
  final String apellidos;

  String get nombreCompleto {
    final n = '$nombres $apellidos'.trim();
    return n.isEmpty ? email : n;
  }

  /// `true` si [consulta] coincide con el código o con el nombre.
  /// No distingue mayúsculas ni tildes, y acepta varias palabras en cualquier
  /// orden: "quispe jose" encuentra a "José Quispe Mamani".
  bool coincideCon(String consulta) {
    final palabras = normalizarBusqueda(consulta).split(' ').where((p) => p.isNotEmpty);
    if (palabras.isEmpty) return true;
    final texto = normalizarBusqueda('${codigo ?? ''} $nombres $apellidos $email');
    return palabras.every(texto.contains);
  }
}

const _conTilde = 'áàäâéèëêíìïîóòöôúùüûñ';
const _sinTilde = 'aaaaeeeeiiiioooouuuun';

/// Minúsculas, sin tildes y con espacios simples.
String normalizarBusqueda(String texto) {
  final b = StringBuffer();
  for (final c in texto.toLowerCase().trim().split('')) {
    final i = _conTilde.indexOf(c);
    b.write(i >= 0 ? _sinTilde[i] : c);
  }
  return b.toString().replaceAll(RegExp(r'\s+'), ' ');
}
