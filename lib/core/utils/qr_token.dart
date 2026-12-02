import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Token contenido en el QR dinámico de una charla.
///
/// Formato: `{"app":"asis-unsaac","c":<charlaId>,"t":<ventana>,"h":<hmac>}`
/// - `t`: ventana de tiempo de 30 s (epoch / 30). El QR cambia en cada ventana,
///   por lo que una foto del QR deja de servir en ~1 minuto.
/// - `h`: HMAC-SHA256(secret, "charlaId|ventana") en hexadecimal.
///
/// El secreto solo lo conoce el administrador; la firma se verifica en el
/// servidor (función `registrar_asistencia_qr`), lo que permite que el
/// estudiante escanee sin Internet y se valide al sincronizar.
class QrToken {
  const QrToken({required this.charlaId, required this.ventana, required this.firma});

  final String charlaId;
  final int ventana;
  final String firma;

  static const String app = 'asis-unsaac';
  static const int segundosPorVentana = 30;

  /// Ventanas de tolerancia (antes o después) aceptadas al validar.
  static const int tolerancia = 2;

  static int _segundos(DateTime instante) => instante.millisecondsSinceEpoch ~/ 1000;

  static int ventanaDe(DateTime instante, {int desfase = 0}) =>
      (_segundos(instante) - desfase) ~/ segundosPorVentana;

  /// Desfase (0–29 s) que hace que las ventanas empiecen exactamente en [inicio].
  /// Así el contador arranca en 30 s cada vez que se abre el QR de una charla.
  /// Como es < 30 s, la ventana difiere a lo sumo en 1 de la del servidor
  /// (que tolera ±[tolerancia]), por lo que la validación no cambia.
  static int desfaseDesde(DateTime inicio) => _segundos(inicio) % segundosPorVentana;

  static String firmar(String secret, String charlaId, int ventana) =>
      Hmac(sha256, utf8.encode(secret)).convert(utf8.encode('$charlaId|$ventana')).toString();

  factory QrToken.generar({
    required String secret,
    required String charlaId,
    DateTime? ahora,
    int desfase = 0,
  }) {
    final ventana = ventanaDe(ahora ?? DateTime.now(), desfase: desfase);
    return QrToken(charlaId: charlaId, ventana: ventana, firma: firmar(secret, charlaId, ventana));
  }

  /// Segundos que faltan para que el QR actual cambie.
  static int segundosRestantes([DateTime? ahora, int desfase = 0]) {
    final s = _segundos(ahora ?? DateTime.now()) - desfase;
    return segundosPorVentana - (s % segundosPorVentana);
  }

  String codificar() => jsonEncode({'app': app, 'c': charlaId, 't': ventana, 'h': firma});

  /// Devuelve `null` si el texto escaneado no es un QR de esta aplicación.
  static QrToken? decodificar(String crudo) {
    try {
      final json = jsonDecode(crudo);
      if (json is! Map || json['app'] != app) return null;
      final c = json['c'], t = json['t'], h = json['h'];
      if (c is! String || t is! int || h is! String) return null;
      return QrToken(charlaId: c, ventana: t, firma: h);
    } on FormatException {
      return null;
    }
  }

  /// Comprobación local (sin secreto) de que el QR no está vencido.
  bool vigenteEn(DateTime instante) => (ventanaDe(instante) - ventana).abs() <= tolerancia;
}
