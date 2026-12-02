import 'package:asistencia_charlas/core/utils/qr_token.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final ahora = DateTime.utc(2026, 12, 3, 14, 0, 10);

  test('codifica y decodifica el token', () {
    final t = QrToken.generar(secret: 'abc', charlaId: 'CC-001', ahora: ahora);
    final d = QrToken.decodificar(t.codificar())!;

    expect(d.charlaId, 'CC-001');
    expect(d.ventana, t.ventana);
    expect(d.firma, t.firma);
  });

  test('la firma es HMAC-SHA256 hex (mismo cálculo que pgcrypto en el servidor)', () {
    // Valor de referencia: encode(hmac('CC-001|100', 'secreto', 'sha256'), 'hex')
    expect(
      QrToken.firmar('secreto', 'CC-001', 100),
      '4d3c0bf75a15ab1a6815397c7d8c28ff2bac86400d2815d9315fc434d681f67d',
    );
    expect(QrToken.firmar('secreto', 'CC-001', 100), isNot(QrToken.firmar('otro', 'CC-001', 100)));
  });

  test('el QR cambia cada 30 segundos', () {
    final a = QrToken.generar(secret: 's', charlaId: 'CC-1', ahora: ahora);
    final b = QrToken.generar(secret: 's', charlaId: 'CC-1', ahora: ahora.add(const Duration(seconds: 30)));
    expect(a.ventana + 1, b.ventana);
    expect(a.firma, isNot(b.firma));
  });

  test('vigencia: acepta ±2 ventanas y rechaza QR antiguos', () {
    final t = QrToken.generar(secret: 's', charlaId: 'CC-1', ahora: ahora);
    expect(t.vigenteEn(ahora.add(const Duration(seconds: 45))), isTrue);
    expect(t.vigenteEn(ahora.add(const Duration(minutes: 5))), isFalse);
  });

  test('el contador empieza en 30 s al abrir el QR, sin importar la hora', () {
    for (final segundo in [0, 7, 17, 29, 45, 59]) {
      final apertura = DateTime.utc(2026, 12, 3, 14, 0, segundo);
      final desfase = QrToken.desfaseDesde(apertura);

      expect(QrToken.segundosRestantes(apertura, desfase), 30);
      expect(QrToken.segundosRestantes(apertura.add(const Duration(seconds: 29)), desfase), 1);

      // Cambia de QR exactamente 30 s después de abrir.
      final a = QrToken.generar(secret: 's', charlaId: 'CC-1', ahora: apertura, desfase: desfase);
      final b = QrToken.generar(
          secret: 's', charlaId: 'CC-1', ahora: apertura.add(const Duration(seconds: 30)), desfase: desfase);
      expect(a.ventana + 1, b.ventana);

      // Sigue siendo válido para el servidor (ventana a ±1 de epoch/30).
      expect(a.vigenteEn(apertura), isTrue);
    }
  });

  test('rechaza QR que no son de la aplicación', () {
    expect(QrToken.decodificar('https://unsaac.edu.pe'), isNull);
    expect(QrToken.decodificar('{"app":"otra","c":"x","t":1,"h":"y"}'), isNull);
  });
}
