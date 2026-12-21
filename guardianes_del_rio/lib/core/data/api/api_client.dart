import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../error/failure.dart';

/// Lo que lanza [ApiClient]. El repositorio lo convierte en un [Failure]
/// (CLAUDE.md, regla 10).
final class ApiException implements Exception {
  const ApiException(this.statusCode, this.code, this.message);

  /// `null` si no hubo respuesta: sin conexión o tiempo agotado.
  final int? statusCode;

  /// `error.code` del cuerpo de error de la API (API_CONTRACTS.md §4).
  final String code;
  final String message;

  /// Vale la pena reintentar más tarde: sin respuesta, error del servidor (el
  /// arranque en frío de Render incluido), demasiadas peticiones o una sesión
  /// que no se pudo renovar. Un 403 o un 422 no cambian al reintentar.
  bool get isTemporary => switch (statusCode) {
    null => true,
    final status => status >= 500 || status == 429 || status == 401,
  };

  Failure toFailure() => switch ((statusCode, code)) {
    (null, _) => NetworkFailure(message),
    (403, 'account_required') => AccountRequiredFailure(message),
    (403, 'email_not_verified') => AccountRequiredFailure(message, true),
    (final status, _) => switch (status) {
      401 || 403 => AuthFailure(message),
      404 => NotFoundFailure(message),
      400 || 422 => ValidationFailure(message),
      _ => ServerFailure(message),
    },
  };

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}

/// ID token de Firebase del usuario actual; con [refresh], uno nuevo.
typedef IdTokenProvider = Future<String?> Function({required bool refresh});

/// Cliente de la API FastAPI (API_CONTRACTS.md §4): URL base, ID token,
/// tiempo de espera y cuerpo de error. No conoce Firebase: recibe el token.
final class ApiClient {
  ApiClient({
    required String baseUrl,
    required this._idToken,
    http.Client? client,
    this.timeout = const Duration(seconds: 20),
  }) : _client = client ?? http.Client(),
       _baseUrl = baseUrl.endsWith('/')
           ? baseUrl.substring(0, baseUrl.length - 1)
           : baseUrl;

  final http.Client _client;
  final String _baseUrl;
  final IdTokenProvider _idToken;
  final Duration timeout;

  void close() => _client.close();

  /// Despierta la API con `GET /healthz`, sin token. En el plan gratuito de
  /// Render se duerme tras 15 minutos sin uso y tarda cerca de un minuto en
  /// volver (ADR-0043). Nunca lanza: si no hay conexión, lo dirá la primera
  /// petición de verdad.
  Future<void> wakeUp({Duration limit = const Duration(seconds: 90)}) async {
    try {
      await _client.get(Uri.parse('$_baseUrl/healthz')).timeout(limit);
    } on Object catch (error) {
      debugPrint('La API no despertó: $error');
    }
  }

  /// `GET` sin cuerpo. [query] se agrega a la URL, codificado; los valores
  /// `null` se omiten.
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String?> query = const {},
  }) {
    final params = {
      for (final MapEntry(:key, :value) in query.entries) key: ?value,
    };
    final withQuery = params.isEmpty
        ? path
        : '$path?${Uri(queryParameters: params).query}';
    return _request('GET', withQuery, null);
  }

  /// `POST` con un cuerpo JSON. Devuelve el cuerpo de la respuesta o lanza
  /// [ApiException].
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, Object?> body = const {},
  }) => _request('POST', path, body);

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, Object?> body = const {},
  }) => _request('PATCH', path, body);

  /// Un `204` sin cuerpo devuelve un mapa vacío.
  Future<Map<String, dynamic>> delete(String path) =>
      _request('DELETE', path, null);

  Future<Map<String, dynamic>> _request(
    String method,
    String path,
    Map<String, Object?>? body,
  ) async {
    var response = await _send(method, path, body, refresh: false);
    if (response.statusCode == 401) {
      // El token pudo vencer: se pide uno nuevo una sola vez (decisión D6).
      response = await _send(method, path, body, refresh: true);
    }
    final json = _decode(response.body);
    final status = response.statusCode;
    if (status >= 200 && status < 300) {
      if (json is Map<String, dynamic>) return json;
      if (json == null && status == 204) return {};
      throw ApiException(status, 'bad_response', 'Respuesta inesperada');
    }
    final error = json is Map<String, dynamic> ? json['error'] : null;
    throw ApiException(
      status,
      (error is Map<String, dynamic> ? error['code'] : null) as String? ??
          'http_$status',
      (error is Map<String, dynamic> ? error['message'] : null) as String? ??
          'HTTP $status',
    );
  }

  Future<http.Response> _send(
    String method,
    String path,
    Map<String, Object?>? body, {
    required bool refresh,
  }) async {
    final String? token;
    try {
      token = await _idToken(refresh: refresh);
    } on Object catch (error) {
      // Renovar el token necesita internet.
      throw ApiException(null, 'token_unavailable', '$error');
    }
    if (token == null) {
      throw const ApiException(401, 'missing_token', 'Sin sesión');
    }
    try {
      final request = http.Request(method, Uri.parse('$_baseUrl$path'))
        ..headers['Authorization'] = 'Bearer $token';
      if (body != null) {
        request
          ..headers['Content-Type'] = 'application/json'
          ..body = jsonEncode(body);
      }
      final streamed = await _client.send(request).timeout(timeout);
      return await http.Response.fromStream(streamed).timeout(timeout);
    } on TimeoutException {
      throw const ApiException(null, 'timeout', 'La API no respondió a tiempo');
    } on http.ClientException catch (error) {
      throw ApiException(null, 'network', error.message);
    }
  }

  static Object? _decode(String body) {
    if (body.isEmpty) return null;
    try {
      return jsonDecode(body);
    } on FormatException {
      return null; // por ejemplo, la página HTML de un 502
    }
  }
}
