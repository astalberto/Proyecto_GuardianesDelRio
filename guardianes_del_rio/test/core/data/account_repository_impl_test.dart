import 'dart:convert';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/account/account_repository_impl.dart';
import 'package:guardianes_del_rio/core/data/api/account_api.dart';
import 'package:guardianes_del_rio/core/data/api/api_client.dart';
import 'package:guardianes_del_rio/core/data/firebase/firestore_account_source.dart';
import 'package:guardianes_del_rio/core/data/local/pending_alias_source.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late List<String> calls;
  late http.Response Function(http.Request request) answer;
  late PendingAliasSource pendingAlias;
  late String? signedInUid;
  late AccountRepositoryImpl repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    pendingAlias = PendingAliasSource(await SharedPreferences.getInstance());
    signedInUid = 'c1';
    firestore = FakeFirebaseFirestore();
    calls = [];
    answer = (_) => http.Response(
      jsonEncode({
        'alias': 'Colibrí 4821',
        'role': 'user',
        'provider': 'password',
      }),
      201,
    );
    final client = ApiClient(
      baseUrl: 'http://api.test',
      idToken: ({required refresh}) async => 'token-1',
      client: MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        return answer(request);
      }),
    );
    repository = AccountRepositoryImpl(
      AccountApi(client),
      FirestoreAccountSource(firestore),
      pendingAlias,
      signedInUid: () => signedInUid,
    );
  });

  test('lee el perfil de users/{uid}, sin pedirlo a la API', () async {
    await firestore.doc('users/c1').set({
      'alias': 'Nube Azul',
      'role': 'user',
      'provider': 'google.com',
    });

    final account = await repository.watchAccount('c1').first;

    expect(account?.alias, 'Nube Azul');
    expect(account?.provider, 'google.com');
    expect(calls, isEmpty);
  });

  test('si el perfil no existe, lo pide con POST /me una sola vez', () async {
    final first = repository.watchAccount('c1').listen((_) {});
    final second = repository.watchAccount('c1').listen((_) {});
    addTearDown(first.cancel);
    addTearDown(second.cancel);
    await pumpEventQueue();

    expect(calls, ['POST /me']);
  });

  test('si el perfil desaparece después de existir (cuenta eliminada), no lo vuelve a crear', () async {
    await firestore.doc('users/c1').set({
      'alias': 'Nube Azul',
      'role': 'user',
      'provider': 'password',
    });
    final accounts = <Object?>[];
    final subscription = repository.watchAccount('c1').listen(accounts.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();

    // DELETE /me borra users/{uid} antes de que la app cierre la sesión.
    await firestore.doc('users/c1').delete();
    await pumpEventQueue();

    expect(accounts.last, isNull);
    expect(calls, isEmpty);
  });

  test('si POST /me falla, avisa con el error y lo vuelve a intentar la próxima vez', () async {
    answer = (_) => http.Response('', 503);
    final errors = <Object>[];
    final first = repository
        .watchAccount('c1')
        .listen((_) {}, onError: errors.add);
    await pumpEventQueue();
    await first.cancel();

    expect(errors.single, isA<Failure>());

    final again = repository
        .watchAccount('c1')
        .listen((_) {}, onError: errors.add);
    addTearDown(again.cancel);
    await pumpEventQueue();

    expect(calls, ['POST /me', 'POST /me']);
  });

  test('al registrarse crea el perfil y le pone el apodo elegido', () async {
    answer = (request) => http.Response(
      jsonEncode({
        'alias': request.method == 'PATCH' ? 'Nutria Azul' : 'Colibrí 4821',
        'role': 'user',
        'provider': 'password',
      }),
      request.method == 'PATCH' ? 200 : 201,
    );

    final account = await repository.createProfile('Nutria Azul');

    expect(calls, ['POST /me', 'PATCH /me']);
    expect(account.alias, 'Nutria Azul');
  });

  test('cambia el alias con PATCH /me', () async {
    late Map<String, dynamic> body;
    answer = (request) {
      body = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({
          'alias': 'Nube Azul',
          'role': 'user',
          'provider': 'password',
        }),
        200,
      );
    };

    final account = await repository.updateAlias('Nube Azul');

    expect(calls, ['PATCH /me']);
    expect(body, {'alias': 'Nube Azul'});
    expect(account.alias, 'Nube Azul');
  });

  test('un alias no permitido llega como ValidationFailure', () {
    answer = (_) => http.Response(
      jsonEncode({
        'error': {
          'code': 'invalid_alias',
          'message': 'Ese alias no está permitido',
        },
      }),
      422,
    );

    expect(
      repository.updateAlias('nube@correo.ec'),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('elimina la cuenta con DELETE /me', () async {
    answer = (_) => http.Response('', 204);

    await repository.deleteAccount();

    expect(calls, ['DELETE /me']);
  });

  test('sin conexión, eliminar la cuenta es un NetworkFailure', () {
    final offline = AccountRepositoryImpl(
      AccountApi(
        ApiClient(
          baseUrl: 'http://api.test',
          idToken: ({required refresh}) async => 'token-1',
          client: MockClient((_) => throw http.ClientException('sin red')),
        ),
      ),
      FirestoreAccountSource(firestore),
      pendingAlias,
      signedInUid: () => signedInUid,
    );

    expect(offline.deleteAccount(), throwsA(isA<NetworkFailure>()));
  });

  group('el apodo elegido con la API dormida (ADR-0043)', () {
    http.Response profile(http.Request request, {String? alias}) =>
        http.Response(
          jsonEncode({
            'alias':
                alias ??
                (request.method == 'PATCH'
                    ? (jsonDecode(request.body) as Map)['alias']
                    : 'Colibrí 4821'),
            'role': 'user',
            'provider': 'password',
          }),
          200,
        );

    test('no se pierde: se pone cuando la API crea el perfil', () async {
      answer = (_) => http.Response('', 503);
      await expectLater(
        repository.createProfile('Nutria Azul'),
        throwsA(isA<ServerFailure>()),
      );
      expect(pendingAlias.read('c1'), 'Nutria Azul');

      calls.clear();
      answer = profile;
      final subscription = repository.watchAccount('c1').listen((_) {});
      addTearDown(subscription.cancel);
      await pumpEventQueue();

      expect(calls, ['POST /me', 'PATCH /me']);
      expect(pendingAlias.read('c1'), isNull);
    });

    test('si el perfil ya existía con el alias propuesto, lo cambia', () async {
      // POST /me salió bien y la conexión se cayó antes del PATCH.
      answer = (request) =>
          request.method == 'PATCH' ? http.Response('', 503) : profile(request);
      await expectLater(
        repository.createProfile('Nutria Azul'),
        throwsA(isA<ServerFailure>()),
      );
      await firestore.doc('users/c1').set({
        'alias': 'Colibrí 4821',
        'role': 'user',
        'provider': 'password',
      });

      calls.clear();
      answer = profile;
      final subscription = repository.watchAccount('c1').listen((_) {});
      addTearDown(subscription.cancel);
      await pumpEventQueue();

      expect(calls, ['PATCH /me']);
      expect(pendingAlias.read('c1'), isNull);
    });

    test(
      'si vuelve a fallar, la cuenta se ve igual y el apodo espera',
      () async {
        await pendingAlias.save('c1', 'Nutria Azul');
        await firestore.doc('users/c1').set({
          'alias': 'Colibrí 4821',
          'role': 'user',
          'provider': 'password',
        });
        answer = (_) => http.Response('', 503);

        final account = await repository.watchAccount('c1').first;

        expect(account?.alias, 'Colibrí 4821');
        await pumpEventQueue();
        expect(pendingAlias.read('c1'), 'Nutria Azul');
      },
    );

    test('uno que la API no permite no se vuelve a intentar', () async {
      answer = (request) => request.method == 'PATCH'
          ? http.Response(
              jsonEncode({
                'error': {'code': 'invalid_alias', 'message': 'No permitido'},
              }),
              422,
            )
          : profile(request);

      await expectLater(
        repository.createProfile('Palabra fea'),
        throwsA(isA<ValidationFailure>()),
      );

      expect(pendingAlias.read('c1'), isNull);
    });

    test('es de su cuenta: otra en el mismo teléfono no lo recibe', () async {
      await pendingAlias.save('c1', 'Nutria Azul');
      answer = profile;
      signedInUid = 'c2';

      final subscription = repository.watchAccount('c2').listen((_) {});
      addTearDown(subscription.cancel);
      await pumpEventQueue();

      expect(calls, ['POST /me']);
      expect(pendingAlias.read('c1'), 'Nutria Azul');
    });

    test('cambiarlo en Perfil o eliminar la cuenta lo olvida', () async {
      answer = (request) => request.method == 'DELETE'
          ? http.Response('', 204)
          : profile(request);
      await pendingAlias.save('c1', 'Nutria Azul');
      await repository.updateAlias('Nube Azul');
      expect(pendingAlias.read('c1'), isNull);

      await pendingAlias.save('c1', 'Nutria Azul');
      await repository.deleteAccount();
      expect(pendingAlias.read('c1'), isNull);
    });
  });
}
