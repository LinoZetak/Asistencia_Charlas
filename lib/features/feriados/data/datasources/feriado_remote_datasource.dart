import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/feriado_model.dart';

/// Consumo de la API REST pública **Nager.Date** (sin clave):
/// `GET https://date.nager.at/api/v3/PublicHolidays/{año}/PE` → JSON.
class FeriadoRemoteDataSource {
  FeriadoRemoteDataSource(this._cliente);

  final http.Client _cliente;

  static const _base = 'https://date.nager.at/api/v3/PublicHolidays';
  static const pais = 'PE';

  Future<List<FeriadoModel>> feriados(int anio) async {
    final respuesta = await _cliente
        .get(Uri.parse('$_base/$anio/$pais'), headers: {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 8));
    if (respuesta.statusCode != 200) {
      throw http.ClientException('Nager.Date respondió ${respuesta.statusCode}');
    }
    final json = jsonDecode(utf8.decode(respuesta.bodyBytes)) as List<dynamic>;
    return FeriadoModel.listaDesdeJson(json);
  }
}
