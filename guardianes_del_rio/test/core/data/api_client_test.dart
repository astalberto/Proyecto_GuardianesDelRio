import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/api/api_client.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final requests = <http.Request>[];
  final tokenCalls = <bool>[];

  ApiClient clientFor(
    Future<http.Response> Function(http.Request request) handler, {
    IdTokenProvider? idToken,
  }) => ApiClient(
    baseUrl: 'http://api.test/',
    client: MockClient((request) {
      requests.add(request);
      return handler(request);
    }),
    idToken:
        idToken ??
        ({required refresh}) async {
          tokenCalls.add(refresh);
          return refresh ? 'token-nuevo' : 'token-1';
        },
    timeout: const Duration(milliseconds: 50),
  );

  http.Response json(Object body, int status) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  http.Response error(int status, String code) => json({
    'error': {'code': code, 'message': 'Mensaje $code', 'requestId': 'r1'},
  }, status);

  setUp(() {
    requests.clear();
    tokenCalls.clear();
  });

  test('envía el token y el cuerpo en JSON, y devuelve la respuesta', () async {
    final client = clientFor((_) async => json({'status': 'processed'}, 200));

    final body = await client.post('/events', body: {'id': 'e1'});

    expect(body, {'status': 'processed'});
    final request = requests.single;
    expect(request.url.toString(), 'http://api.test/events');
    expect(request.headers['Authorization'], 'Bearer token-1');
    expect(jsonDecode(request.body), {'id': 'e1'});
  });

  test(
    'PATCH envía el cuerpo y DELETE con 204 devuelve un mapa vacío',
    () async {
      final client = clientFor(
        (request) async => request.method == 'DELETE'
            ? http.Response('', 204)
            : json({'alias': 'Nube'}, 200),
      );

      final patched = await client.patch('/me', body: {'alias': 'Nube'});
      final deleted = await client.delete('/me');

      expect(patched, {'alias': 'Nube'});
      expect(deleted, isEmpty);
      expect(requests.map((request) => request.method), ['PATCH', 'DELETE']);
      expect(jsonDecode(requests.first.body), {'alias': 'Nube'});
      expect(requests.last.body, isEmpty);
      expect(requests.last.headers['Authorization'], 'Bearer token-1');
    },
  );

  test('un 403 de cuenta llega como AccountRequiredFailure (ADR-0026)', () {
    expect(
      const ApiException(403, 'account_required', 'm').toFailure(),
      isA<AccountRequiredFailure>().having(
        (failure) => failure.emailNotVerified,
        'emailNotVerified',
        isFalse,
      ),
    );
    expect(
      const ApiException(403, 'email_not_verified', 'm').toFailure(),
      isA<AccountRequiredFailure>().having(
        (failure) => failure.emailNotVerified,
        'emailNotVerified',
        isTrue,
      ),
    );
    expect(
      const ApiException(403, 'forbidden', 'm').toFailure(),
      isA<AuthFailure>(),
    );
  });

  test('con 401 pide un token nuevo y reintenta una sola vez', () async {
    final client = clientFor(
      (request) async => request.headers['Authorization'] == 'Bearer token-1'
          ? error(401, 'invalid_token')
          : json({'ok': true}, 200),
    );

    expect(await client.post('/events'), {'ok': true});
    expect(tokenCalls, [false, true]);
  });

  test('si el token nuevo tampoco sirve, es un 401 temporal', () async {
    final client = clientFor((_) async => error(401, 'invalid_token'));

    final failure = await _apiError(client.post('/events'));

    expect(requests, hasLength(2));
    expect((failure.statusCode, failure.code), (401, 'invalid_token'));
    expect(failure.isTemporary, isTrue);
    expect(failure.toFailure(), isA<AuthFailure>());
  });

  test('un 422 trae el código de la API y no se reintenta', () async {
    final client = clientFor((_) async => error(422, 'invalid_event'));

    final failure = await _apiError(client.post('/events'));

    expect((failure.statusCode, failure.code), (422, 'invalid_event'));
    expect(failure.message, 'Mensaje invalid_event');
    expect(failure.isTemporary, isFalse);
    expect(failure.toFailure(), isA<ValidationFailure>());
  });

  test(
    'un 502 con una página HTML es un error temporal del servidor',
    () async {
      final client = clientFor((_) async => http.Response('<html>', 502));

      final failure = await _apiError(client.post('/events'));

      expect((failure.statusCode, failure.code), (502, 'http_502'));
      expect(failure.isTemporary, isTrue);
      expect(failure.toFailure(), isA<ServerFailure>());
    },
  );

  test('sin conexión es un error de red', () async {
    final client = clientFor((_) => throw http.ClientException('sin red'));

    final failure = await _apiError(client.post('/events'));

    expect(failure.statusCode, isNull);
    expect(failure.isTemporary, isTrue);
    expect(failure.toFailure(), isA<NetworkFailure>());
  });

  test('si la API no responde a tiempo, es un error de red', () async {
    final client = clientFor((_) => Completer<http.Response>().future);

    final failure = await _apiError(client.post('/events'));

    expect((failure.statusCode, failure.code), (null, 'timeout'));
  });

  test('sin sesión no llama a la API', () async {
    final client = clientFor(
      (_) async => json({}, 200),
      idToken: ({required refresh}) async => null,
    );

    final failure = await _apiError(client.post('/events'));

    expect((failure.statusCode, failure.code), (401, 'missing_token'));
    expect(requests, isEmpty);
  });

  test('si el token no se puede renovar, es un error temporal', () async {
    final client = clientFor(
      (_) async => json({}, 200),
      idToken: ({required refresh}) => Future.error(StateError('sin red')),
    );

    final failure = await _apiError(client.post('/events'));

    expect((failure.statusCode, failure.code), (null, 'token_unavailable'));
    expect(requests, isEmpty);
  });

  group('wakeUp (ADR-0043)', () {
    test('llama a /healthz sin token', () async {
      final client = clientFor((_) async => json({'status': 'ok'}, 200));

      await client.wakeUp();

      final request = requests.single;
      expect(request.method, 'GET');
      expect(request.url.toString(), 'http://api.test/healthz');
      expect(request.headers.containsKey('Authorization'), isFalse);
      expect(tokenCalls, isEmpty);
    });

    test('sin conexión, con error o sin respuesta no lanza', () async {
      final offline = clientFor((_) => throw http.ClientException('sin red'));
      final broken = clientFor((_) async => http.Response('', 502));
      final silent = clientFor((_) => Completer<http.Response>().future);

      await offline.wakeUp();
      await broken.wakeUp();
      await silent.wakeUp(limit: const Duration(milliseconds: 20));

      expect(requests, hasLength(3));
    });
  });
}

Future<ApiException> _apiError(Future<Object?> call) async {
  try {
    await call;
  } on ApiException catch (error) {
    return error;
  }
  fail('Se esperaba un ApiException');
}
