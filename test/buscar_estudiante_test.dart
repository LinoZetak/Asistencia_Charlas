import 'package:asistencia_charlas/features/asistencia/domain/entities/asistencia.dart';
import 'package:asistencia_charlas/features/charlas/domain/entities/charla.dart';
import 'package:asistencia_charlas/features/estudiantes/data/models/estudiante_model.dart';
import 'package:asistencia_charlas/features/estudiantes/domain/entities/estudiante.dart';
import 'package:asistencia_charlas/features/estudiantes/domain/entities/ficha_estudiante.dart';
import 'package:flutter_test/flutter_test.dart';

const _jose = Estudiante(
  id: 'e1',
  email: '215678@unsaac.edu.pe',
  codigo: '215678',
  nombres: 'José Luis',
  apellidos: 'Peña Quispe',
);

Charla _charla(String id, DateTime fecha, {double horas = 2}) => Charla(
  id: id,
  titulo: 'Charla $id',
  ponente: 'Ponente',
  area: 'IA',
  fecha: fecha,
  horaInicio: '09:00',
  duracionHoras: horas,
  lugar: 'Paraninfo',
);

Asistencia _asistencia(String charlaId, EstadoAsistencia estado) => Asistencia(
  id: 'a-$charlaId',
  charlaId: charlaId,
  estudianteId: 'e1',
  metodo: MetodoAsistencia.qr,
  estado: estado,
  registradoEn: DateTime(2026, 12, 1),
  syncStatus: SyncStatus.sincronizado,
);

void main() {
  group('Búsqueda de estudiantes', () {
    test('por código completo o parcial', () {
      expect(_jose.coincideCon('215678'), isTrue);
      expect(_jose.coincideCon('2156'), isTrue);
      expect(_jose.coincideCon('999'), isFalse);
    });

    test('por nombre sin importar mayúsculas ni tildes', () {
      expect(_jose.coincideCon('jose'), isTrue);
      expect(_jose.coincideCon('PENA'), isTrue);
      expect(_jose.coincideCon('Peña'), isTrue);
    });

    test('varias palabras en cualquier orden', () {
      expect(_jose.coincideCon('quispe jose'), isTrue);
      expect(_jose.coincideCon('  jose   mamani '), isFalse);
    });

    test('consulta vacía muestra a todos', () => expect(_jose.coincideCon('  '), isTrue));

    test('el perfil de Supabase se convierte en Estudiante', () {
      final e = EstudianteModel.fromJson({
        'id': 'e1',
        'email': '215678@unsaac.edu.pe',
        'codigo': '215678',
        'nombres': 'José Luis',
        'apellidos': null,
      });
      expect(e.nombreCompleto, 'José Luis');
      expect(e.codigo, '215678');
    });
  });

  group('Ficha del estudiante', () {
    final ahora = DateTime(2026, 12, 10, 12);
    final catalogo = [
      _charla('CC-1', DateTime(2026, 12, 1)), // pasada, validada
      _charla('CC-2', DateTime(2026, 12, 2), horas: 1.5), // pasada, en revisión
      _charla('CC-3', DateTime(2026, 12, 3)), // pasada, rechazada
      _charla('CC-4', DateTime(2026, 12, 4)), // pasada, sin registro → no asistió
      _charla('CC-5', DateTime(2026, 12, 20)), // futura → próxima
      _charla('CC-6', DateTime(2026, 12, 5), horas: 3), // pasada, validada
    ];
    final ficha = FichaEstudiante.armar(
      estudiante: _jose,
      catalogo: catalogo,
      asistencias: [
        _asistencia('CC-1', EstadoAsistencia.validado),
        _asistencia('CC-2', EstadoAsistencia.pendiente),
        _asistencia('CC-3', EstadoAsistencia.rechazado),
        _asistencia('CC-6', EstadoAsistencia.validado),
      ],
      ahora: ahora,
    );

    EstadoEnCharla estadoDe(String id) => ficha.charlas.firstWhere((c) => c.charla.id == id).estado;

    test('clasifica cada charla del ciclo', () {
      expect(estadoDe('CC-1'), EstadoEnCharla.asistio);
      expect(estadoDe('CC-2'), EstadoEnCharla.enRevision);
      expect(estadoDe('CC-3'), EstadoEnCharla.rechazado);
      expect(estadoDe('CC-4'), EstadoEnCharla.noAsistio);
      expect(estadoDe('CC-5'), EstadoEnCharla.proxima);
    });

    test('solo suma horas de asistencias validadas', () {
      expect(ficha.horasValidadas, 5); // CC-1 (2 h) + CC-6 (3 h); CC-2 en revisión no cuenta
      expect(ficha.cuantas(EstadoEnCharla.asistio), 2);
      expect(ficha.cuantas(EstadoEnCharla.noAsistio), 1);
    });

    test('una charla que está ocurriendo ahora todavía no es "No asistió"', () {
      final enCurso = FichaEstudiante.armar(
        estudiante: _jose,
        catalogo: [_charla('CC-7', DateTime(2026, 12, 10))], // 09:00–11:00
        asistencias: const [],
        ahora: DateTime(2026, 12, 10, 10),
      );
      expect(enCurso.charlas.single.estado, EstadoEnCharla.proxima);
    });

    test('ordena de la charla más reciente a la más antigua', () {
      expect(ficha.charlas.first.charla.id, 'CC-5');
      expect(ficha.charlas.last.charla.id, 'CC-1');
    });
  });
}
