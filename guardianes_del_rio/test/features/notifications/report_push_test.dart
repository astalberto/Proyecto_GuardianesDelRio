import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/api/account_api.dart';
import 'package:guardianes_del_rio/core/data/api/api_client.dart';
import 'package:guardianes_del_rio/features/notifications/data/datasources/fcm_topic_datasource.dart';
import 'package:guardianes_del_rio/features/notifications/data/datasources/push_preferences_source.dart';
import 'package:guardianes_del_rio/features/notifications/data/repositories/fcm_report_push_repository.dart';
import 'package:guardianes_del_rio/features/notifications/domain/repositories/report_push_repository.dart';
import 'package:guardianes_del_rio/features/notifications/domain/usecases/report_push_usecases.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockFcm extends Mock implements FcmTopicDataSource {}

class _MockPush extends Mock implements ReportPushRepository {}

void main() {
  group('FcmReportPushRepository', () {
    late _MockFcm fcm;
    late SharedPreferences preferences;
    late FcmReportPushRepository push;
    late Object? topic;
    late int calls;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
      fcm = _MockFcm();
      topic = 'acct-111';
      calls = 0;
      when(() => fcm.subscribe(any())).thenAnswer((_) async {});
      when(() => fcm.unsubscribe(any())).thenAnswer((_) async {});
      // POST /me: idempotente, devuelve el perfil con el tema de la cuenta.
      final api = AccountApi(
        ApiClient(
          baseUrl: 'http://api.test',
          idToken: ({required refresh}) async => 'token',
          client: MockClient((request) async {
            expect((request.method, request.url.path), ('POST', '/me'));
            calls++;
            return http.Response(
              jsonEncode({'alias': 'Nutria', 'pushTopic': topic}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
      );
      push = FcmReportPushRepository(
        fcm,
        api,
        PushPreferencesSource(preferences),
      );
    });

    test('pide el tema a POST /me una vez y se suscribe', () async {
      await push.follow('u1');
      await push.follow('u1'); // ya lo tenía: no vuelve a pedirlo

      expect(calls, 1);
      verify(() => fcm.subscribe('acct-111')).called(1);
    });

    test('al cambiar de cuenta deja el tema de la anterior', () async {
      await push.follow('u1');
      topic = 'acct-222';

      await push.follow('u2');

      verify(() => fcm.unsubscribe('acct-111')).called(1);
      verify(() => fcm.subscribe('acct-222')).called(1);
    });

    test('al salir se desuscribe y olvida el tema', () async {
      await push.follow('u1');

      await push.unfollow();
      await push.unfollow(); // ya no hay tema: no hace nada

      verify(() => fcm.unsubscribe('acct-111')).called(1);
    });

    test('sin tema en el servidor no se suscribe', () async {
      topic = null;

      await push.follow('u1');

      verifyNever(() => fcm.subscribe(any()));
    });
  });

  group('SyncReportPushUseCase', () {
    late _MockPush push;

    setUp(() {
      push = _MockPush();
      when(() => push.follow(any())).thenAnswer((_) async {});
      when(push.unfollow).thenAnswer((_) async {});
    });

    test('una cuenta recibe el aviso; un invitado o sin sesión, no', () async {
      final sync = SyncReportPushUseCase(push);

      await sync(uid: 'u1', isGuest: false);
      await sync(uid: 'anonimo', isGuest: true);
      await sync(uid: null, isGuest: true);

      verify(() => push.follow('u1')).called(1);
      verify(push.unfollow).called(2);
    });

    test('un fallo no rompe la sesión', () async {
      when(() => push.follow(any())).thenThrow(StateError('sin red'));

      await SyncReportPushUseCase(push)(uid: 'u1', isGuest: false);
    });
  });
}
