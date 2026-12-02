import 'dart:convert';

import 'package:asistencia_charlas/features/feriados/data/datasources/feriado_local_datasource.dart';
import 'package:asistencia_charlas/features/feriados/data/datasources/feriado_remote_datasource.dart';
import 'package:asistencia_charlas/features/feriados/data/models/feriado_model.dart';
import 'package:asistencia_charlas/features/feriados/data/repositories/feriado_repository_impl.dart';
import 'package:asistencia_charlas/features/feriados/domain/repositories/feriado_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Extracto real de `GET https://date.nager.at/api/v3/PublicHolidays/2026/PE`.
const _jsonNager = '''
[
  {"date":"2026-12-08","localName":"Inmaculada Concepción","name":"Immaculate Conception","countryCode":"PE","fixed":false,"global":true,"counties":null,"launchYear":null,"types":["Public"]},
  {"date":"2026-12-09","localName":"Batalla de Ayacucho","name":"Battle of Ayacucho","countryCode":"PE","fixed":false,"global":true,"counties":null,"launchYear":null,"types":["Public"]},
  {"date":"2026-12-25","localName":"Navidad","name":"Christmas Day","countryCode":"PE","fixed":false,"global":true,"counties":null,"launchYear":null,"types":["Public"]},
  {"date":"2026-06-24","localName":"Inti Raymi","name":"Inti Raymi","countryCode":"PE","fixed":false,"global":false,"counties":["PE-CUS"],"launchYear":null,"types":["Public"]}
]
''';

class _CacheEnMemoria implements FeriadoLocalDataSource {
  final datos = <int, List<FeriadoModel>>{};

  @override
  Future<List<FeriadoModel>?> leer(int anio) async => datos[anio];

  @override
  Future<void> guardar(int anio, List<FeriadoModel> feriados) async => datos[anio] = feriados;
}

void main() {
  group('API REST Nager.Date', () {
    test('hace GET a /PublicHolidays/{año}/PE y parsea el JSON (con tildes)', () async {
      late Uri pedido;
      final cliente = MockClient((req) async {
        pedido = req.url;
        return http.Response.bytes(utf8.encode(_jsonNager), 200, headers: {'content-type': 'application/json'});
      });

      final feriados = await FeriadoRemoteDataSource(cliente).feriados(2026);

      expect(pedido.toString(), 'https://date.nager.at/api/v3/PublicHolidays/2026/PE');
      expect(feriados.map((f) => f.nombre), ['Inmaculada Concepción', 'Batalla de Ayacucho', 'Navidad']);
      expect(feriados.first.fecha, DateTime(2026, 12, 8));
    });

    test('descarta los feriados regionales (global: false)', () {
      final lista = FeriadoModel.listaDesdeJson(jsonDecode(_jsonNager) as List<dynamic>);
      expect(lista.any((f) => f.nombre == 'Inti Raymi'), isFalse);
    });

    test('un código distinto de 200 es un error', () {
      final cliente = MockClient((_) async => http.Response('Not found', 404));
      expect(FeriadoRemoteDataSource(cliente).feriados(2026), throwsA(isA<http.ClientException>()));
    });
  });

  group('Repositorio (caché offline)', () {
    test('descarga una sola vez y luego usa la caché local', () async {
      var llamadas = 0;
      final cliente = MockClient((_) async {
        llamadas++;
        return http.Response.bytes(utf8.encode(_jsonNager), 200);
      });
      final repo = FeriadoRepositoryImpl(_CacheEnMemoria(), FeriadoRemoteDataSource(cliente));

      await repo.feriadosDelAnio(2026);
      final segunda = await repo.feriadosDelAnio(2026);

      expect(llamadas, 1);
      expect(feriadoEn(segunda, DateTime(2026, 12, 25))?.nombre, 'Navidad');
      expect(feriadoEn(segunda, DateTime(2026, 12, 14)), isNull);
    });

    test('sin Internet devuelve lista vacía en vez de fallar', () async {
      final cliente = MockClient((_) async => throw http.ClientException('Sin conexión'));
      final repo = FeriadoRepositoryImpl(_CacheEnMemoria(), FeriadoRemoteDataSource(cliente));
      expect(await repo.feriadosDelAnio(2026), isEmpty);
    });

    test('la caché conserva los nombres al serializar a JSON', () {
      final original = FeriadoModel(fecha: DateTime(2026, 12, 8), nombre: 'Inmaculada Concepción');
      final vuelta = FeriadoModel.listaDesdeJson(jsonDecode(jsonEncode([original.toJson()])) as List<dynamic>);
      expect(vuelta.single.nombre, original.nombre);
      expect(vuelta.single.fecha, original.fecha);
    });
  });
}
