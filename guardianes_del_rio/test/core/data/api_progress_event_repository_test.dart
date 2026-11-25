import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/api/api_client.dart';
import 'package:guardianes_del_rio/core/data/api/progress_api.dart';
import 'package:guardianes_del_rio/core/data/firebase/firestore_progress_source.dart';
import 'package:guardianes_del_rio/core/data/local/event_queue.dart';
import 'package:guardianes_del_rio/core/data/progress/api_progress_event_repository.dart';
import 'package:guardianes_del_rio/core/data/progress/progress_rules.dart';
import 'package:guardianes_del_rio/core/domain/entities/player_progress.dart';
import 'package:guardianes_del_rio/core/domain/events/event_result.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lo que responde la API de prueba a `POST /events`.
typedef _Answer = Future<http.Response> Function(Map<String, dynamic> event);

void main() {
  final rules = ProgressRules.fromJson(
    (jsonDecode(
          File('../firebase/seeds/app/progress_cases.json').readAsStringSync(),
        ) as Map<String, dynamic>)['rules']
        as Map<String, dynamic>,
  );
  final now = DateTime(2026, 11, 18, 10);

  late FakeFirebaseFirestore firestore;
  late EventQueue queue;
  late List<String> calls;
  late _Answer answer;
  late String? signedIn;
  late bool guest;
  late ApiProgressEventRepository repository;

  http.Response processed(Map<String, dynamic> event, {int total = 35}) =>
      http.Response(
        jsonEncode({
          'status': 'processed',
          'pointsAwarded': 20,
          'totalPoints': total,
          'level': 1,
          'newBadges': ['primera-trivia'],
          'completedMissions': <String>[],
        }),
        200,
      );

  Future<http.Response> offline(Map<String, dynamic> _) =>
      throw http.ClientException('sin red');

  ProgressEvent quiz(String uid, {String lesson = 'leccion-a'}) =>
      ProgressEvent.create(
        uid: uid,
        type: ProgressEventType.quizCompleted,
        refId: lesson,
        clientCreatedAt: now,
      );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    firestore = FakeFirebaseFirestore();
    queue = EventQueue(await SharedPreferences.getInstance());
    calls = [];
    answer = (event) async => processed(event);
    signedIn = 'u1';
    guest = false;
    final client = ApiClient(
      baseUrl: 'http://api.test',
      idToken: ({required refresh}) async => 'token-$signedIn',
      client: MockClient((request) async {
        calls.add(request.url.path);
        if (request.url.path == '/progress/refresh') {
          return http.Response('{}', 200);
        }
        return answer(jsonDecode(request.body) as Map<String, dynamic>);
      }),
    );
    repository = ApiProgressEventRepository(
      api: ProgressApi(client),
      progress: FirestoreProgressSource(firestore),
      queue: queue,
      loadRules: () async => rules,
      signedInUid: () => signedIn,
      isGuest: () => guest,
      clock: () => now,
      retryDelay: (_) => const Duration(milliseconds: 5),
    );
    addTearDown(repository.dispose);
  });

  test('un evento nuevo llega procesado y sale de la cola', () async {
    final result = await repository.submit(quiz('u1'));

    expect(result.status, EventStatus.processed);
    expect(result.totalPoints, 35);
    expect(result.newBadgeIds, ['primera-trivia']);
    expect(calls, ['/events']);
    expect(repository.pendingCount('u1'), 0);
  });

  test('uno repetido llega como duplicate', () async {
    answer = (event) async => http.Response(
      jsonEncode({
        'status': 'duplicate',
        'pointsAwarded': 0,
        'totalPoints': 35,
        'level': 1,
        'newBadges': <String>[],
        'completedMissions': <String>[],
      }),
      200,
    );

    final result = await repository.submit(quiz('u1'));

    expect((result.status, result.pointsAwarded), (EventStatus.duplicate, 0));
  });

  test(
    'sin conexión queda pendiente con el último saldo y se envía al volver',
    () async {
      await firestore.doc('progress/u1').set(_summary(totalPoints: 120));
      await repository.watchProgress('u1').first;
      answer = offline;

      final result = await repository.submit(quiz('u1'));

      expect(result.status, EventStatus.pending);
      expect((result.pointsAwarded, result.totalPoints), (0, 120));
      expect(repository.pendingCount('u1'), 1);

      answer = (event) async => processed(event, total: 140);
      await repository.sendPending('u1');

      expect(repository.pendingCount('u1'), 0);
      expect(calls.where((path) => path == '/events'), hasLength(2));
    },
  );

  test('tras un error de red se reintenta solo, con espera', () async {
    answer = offline;
    await repository.submit(quiz('u1'));
    answer = (event) async => processed(event);

    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(repository.pendingCount('u1'), 0);
  });

  test('un evento que la API rechaza (422) se descarta y avisa', () async {
    answer = (event) async => http.Response(
      jsonEncode({
        'error': {
          'code': 'invalid_event',
          'message': 'fecha',
          'requestId': 'r1',
        },
      }),
      422,
    );

    await expectLater(
      repository.submit(quiz('u1')),
      throwsA(isA<ValidationFailure>()),
    );
    expect(repository.pendingCount('u1'), 0);
  });

  test(
    'los eventos de otra cuenta esperan a que esa cuenta entre (D6)',
    () async {
      answer = offline;
      await repository.submit(quiz('u1'));
      signedIn = 'u2';
      answer = (event) async => processed(event);

      await repository.sendPending('u1');
      expect(repository.pendingCount('u1'), 1);
      await repository.submit(quiz('u2'));

      final sentIds = <String>[];
      answer = (event) async {
        sentIds.add(event['id'] as String);
        return processed(event);
      };
      signedIn = 'u1';
      await repository.sendPending('u1');
      expect(sentIds, ['u1_leccion-a_quiz_completed_20261118']);
      expect(repository.pendingCount('u1'), 0);
    },
  );

  test('sin progress/{uid} muestra el progreso inicial y luego el del servidor (D11)', () async {
    final updates = repository.watchProgress('u1');
    final seen = <PlayerProgress>[];
    final subscription = updates.listen(seen.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();

    expect(seen.single.totalPoints, 0);
    expect(seen.single.level.number, 1);
    expect(seen.single.badges.every((badge) => !badge.isUnlocked), isTrue);
    expect(calls, ['/progress/refresh']);

    await firestore.doc('progress/u1').set(_summary(totalPoints: 35));
    await pumpEventQueue();

    expect(seen.last.totalPoints, 35);
  });

  test(
    'pide el resumen una sola vez aunque varias pantallas escuchen',
    () async {
      final home = repository.watchProgress('u1').listen((_) {});
      final missions = repository.watchProgress('u1').listen((_) {});
      addTearDown(home.cancel);
      addTearDown(missions.cancel);
      await pumpEventQueue();

      final later = repository.watchProgress('u1').listen((_) {});
      addTearDown(later.cancel);
      await pumpEventQueue();

      expect(calls.where((path) => path == '/progress/refresh'), hasLength(1));
    },
  );

  test(
    'un invitado no suma: no se guarda ni se envía nada (ADR-0026)',
    () async {
      guest = true;

      final result = await repository.submit(quiz('u1'));

      expect(result.status, EventStatus.notCounted);
      expect(result.pointsAwarded, 0);
      expect(calls, isEmpty);
      expect(repository.pendingCount('u1'), 0);
    },
  );

  test('a un invitado no se le pide el resumen', () async {
    guest = true;

    final progress = repository.watchProgress('u1').listen((_) {});
    addTearDown(progress.cancel);
    await pumpEventQueue();

    expect(calls, isEmpty);
  });
}

/// `progress/{uid}` como lo escribe el backend (el ejemplo compartido), con
/// otro saldo y el `computedAt` que agrega Firestore.
Map<String, dynamic> _summary({required int totalPoints}) {
  final example = jsonDecode(
    File('../firebase/seeds/app/progress_summary_example.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;
  return {
    ...example,
    'totalPoints': totalPoints,
    'computedAt': Timestamp.fromDate(DateTime.utc(2026, 11, 18, 15)),
  };
}
