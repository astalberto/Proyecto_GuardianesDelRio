import 'dart:convert';

import 'package:http/http.dart' as http;

/// Un punto del pronóstico: cuándo y cuántos m³/s.
typedef GeoglowsPoint = ({DateTime at, double flow});

/// Pronóstico de caudal de GEOGLOWS pedido desde el teléfono (ADR-0039). Solo
/// lo usa el modo local, que no tiene un backend que lo guarde. Es público, no
/// pide clave y no recibe ningún dato de la persona.
///
/// La respuesta es entrada no confiable (SECURITY.md §8): se validan fechas,
/// números y unidades igual que en `backend/app/services/hydrology.py`.
final class GeoglowsDataSource {
  GeoglowsDataSource({
    http.Client? client,
    this.timeout = const Duration(seconds: 15),
  }) : _client = client ?? http.Client();

  static const _base = 'https://geoglows.ecmwf.int/api/v2';

  /// Un caudal mayor que esto en los ríos de Loja es un dato roto.
  static const _maxFlow = 100000.0;

  final http.Client _client;
  final Duration timeout;

  void close() => _client.close();

  /// El caudal mediano de [riverId] cada 3 horas, en orden. Lanza
  /// `http.ClientException` o `TimeoutException` si no hubo respuesta, y
  /// [FormatException] si respondió algo que no se puede usar.
  Future<List<GeoglowsPoint>> forecast(int riverId) async {
    final response = await _client
        .get(Uri.parse('$_base/forecast/$riverId?format=json'))
        .timeout(timeout);
    if (response.statusCode != 200) {
      throw FormatException('GEOGLOWS respondió ${response.statusCode}');
    }
    return parse(jsonDecode(response.body));
  }

  static List<GeoglowsPoint> parse(Object? json) {
    if (json
        case {
          'datetime': final List<Object?> times,
          'flow_median': final List<Object?> flows,
          'metadata': {'units': {'short': 'cms'}},
        }
        when times.length == flows.length) {
      final points = <GeoglowsPoint>[
        for (final (index, flow) in flows.indexed)
          // El relleno llega como "" o null.
          if (flow != null && flow != '')
            (at: _instant(times[index]), flow: _flow(flow)),
      ]..sort((a, b) => a.at.compareTo(b.at));
      if (points.isNotEmpty) return points;
    }
    throw const FormatException('Pronóstico de GEOGLOWS incompleto');
  }

  static DateTime _instant(Object? value) {
    final at = value is String ? DateTime.tryParse(value) : null;
    // Con desfase, Dart la devuelve en UTC; sin él no se sabe qué hora es.
    if (at == null || !at.isUtc) {
      throw FormatException('Fecha del pronóstico inválida: $value');
    }
    return at;
  }

  static double _flow(Object? value) {
    if (value is! num || !value.isFinite || value < 0 || value > _maxFlow) {
      throw FormatException('Caudal inválido: $value');
    }
    return value.toDouble();
  }
}
