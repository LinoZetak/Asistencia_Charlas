enum Rol { admin, estudiante }

class Usuario {
  const Usuario({
    required this.id,
    required this.email,
    required this.nombres,
    required this.apellidos,
    required this.rol,
    this.codigo,
  });

  final String id;
  final String email;
  final String? codigo;
  final String nombres;
  final String apellidos;
  final Rol rol;

  bool get esAdmin => rol == Rol.admin;

  String get nombreCompleto {
    final n = '$nombres $apellidos'.trim();
    return n.isEmpty ? email : n;
  }
}
