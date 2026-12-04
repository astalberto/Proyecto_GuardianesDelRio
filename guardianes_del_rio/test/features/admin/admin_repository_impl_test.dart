import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/api/api_client.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/admin/data/datasources/admin_api_datasource.dart';
import 'package:guardianes_del_rio/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:guardianes_del_rio/features/admin/domain/entities/admin_entities.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late List<http.Request> requests;
  late http.Response Function(http.Request request) server;

  http.Response json(Object body, [int status = 200]) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  http.Response error(int status, String code) => json({
    'error': {'code': code, 'message': code, 'requestId': 'r1'},
  }, status);

  AdminRepositoryImpl repository() => AdminRepositoryImpl(
    AdminApiDataSource(
      ApiClient(
        baseUrl: 'http://api.test',
        idToken: ({required refresh}) async => 'token-admin',
        client: MockClient((request) async {
          requests.add(request);
          return server(request);
        }),
      ),
    ),
  );

  setUp(() {
    requests = [];
    server = (_) => json({});
  });

  test('lee los reportes con todos sus campos y filtra por estado', () async {
    server = (_) => json({
      'reports': [
        {
          'id': 'cuenta-2_r1',
          'uid': 'cuenta-2',
          'anonymous': false,
          'category': 'flood',
          'sectorId': 'B2',
          'description': null,
          'photoUrl': null,
          'status': 'approved',
          'createdAt': '2026-11-22T15:00:00Z',
        },
      ],
    });

    final reports = await repository().reports(status: 'approved');

    expect(requests.single.method, 'GET');
    expect(requests.single.url.path, '/admin/reports');
    expect(requests.single.url.queryParameters, {
      'status': 'approved',
      'limit': '500',
    });
    expect(requests.single.headers['Authorization'], 'Bearer token-admin');
    expect(reports.single.uid, 'cuenta-2');
    expect(reports.single.createdAt, DateTime.utc(2026, 11, 22, 15).toLocal());
  });

  test('sin filtro no manda status', () async {
    server = (_) => json({'reports': <Object>[]});

    await repository().reports();

    expect(requests.single.url.queryParameters.containsKey('status'), isFalse);
  });

  test('borrar un reporte que ya no existe es NotFoundFailure', () async {
    server = (_) => error(404, 'report_not_found');

    await expectLater(
      repository().deleteReport('cuenta-2_r1'),
      throwsA(isA<NotFoundFailure>()),
    );
    expect(requests.single.method, 'DELETE');
    expect(requests.single.url.path, '/admin/reports/cuenta-2_r1');
  });

  test('moderar manda PATCH con el estado y devuelve el reporte', () async {
    server = (_) => json({
      'id': 'cuenta-2_r/1',
      'uid': 'cuenta-2',
      'anonymous': false,
      'category': 'trash',
      'sectorId': 'A1',
      'status': 'approved',
      'createdAt': '2026-11-22T15:00:00Z',
      'moderatedBy': 'admin-1',
      'moderatedAt': '2026-12-03T15:00:00Z',
    });

    final report = await repository().moderateReport(
      'cuenta-2_r/1',
      'approved',
    );

    expect(requests.single.method, 'PATCH');
    expect(requests.single.url.path, '/admin/reports/cuenta-2_r%2F1');
    expect(jsonDecode(requests.single.body), {'status': 'approved'});
    expect(report.status, 'approved');
  });

  test('la foto llega solo si es https de Cloudinary (ADR-0023)', () async {
    Map<String, Object?> withPhoto(String url) => {
      'id': 'cuenta-2_r1',
      'uid': 'cuenta-2',
      'anonymous': false,
      'category': 'trash',
      'sectorId': 'A1',
      'status': 'received',
      'createdAt': '2026-11-22T15:00:00Z',
      'photoUrl': url,
    };
    const cloudinary =
        'https://res.cloudinary.com/nube/image/upload/v1/reports/cuenta-2/r1.jpg';
    server = (_) => json(withPhoto(cloudinary));
    final good = await repository().moderateReport('cuenta-2_r1', 'in_review');
    server = (_) => json(withPhoto('http://otro.test/foto.jpg'));
    final other = await repository().moderateReport('cuenta-2_r1', 'in_review');

    expect(good.photoUrl, Uri.parse(cloudinary));
    expect(other.photoUrl, isNull);
  });

  test('moderar un reporte que no existe da NotFoundFailure', () async {
    server = (_) => error(404, 'report_not_found');

    await expectLater(
      repository().moderateReport('cuenta-2_r1', 'rejected'),
      throwsA(isA<NotFoundFailure>()),
    );
  });

  test('si faltan las reglas al aprobar, da ServerFailure', () async {
    server = (_) => error(503, 'rules_unavailable');

    await expectLater(
      repository().moderateReport('cuenta-2_r1', 'approved'),
      throwsA(isA<ServerFailure>()),
    );
  });

  test('una cuenta que no es admin recibe AuthFailure', () async {
    server = (_) => error(403, 'forbidden');

    await expectLater(repository().users(), throwsA(isA<AuthFailure>()));
  });

  test('lee las cuentas sin correo', () async {
    server = (_) => json({
      'users': [
        {
          'uid': 'cuenta-1',
          'alias': 'Nube',
          'role': 'admin',
          'provider': 'password',
          'createdAt': null,
        },
      ],
    });

    final users = await repository().users();

    expect(users.single.isAdmin, isTrue);
    expect(users.single.createdAt, isNull);
  });

  test('edita una pregunta sin mandar los comentarios vacíos', () async {
    server = (request) => json({
      ...jsonDecode(request.body) as Map<String, dynamic>,
      'id': 'q1',
      'type': 'multiple_choice',
    });

    final saved = await repository().updateQuestion(
      'leccion-malacatos-1',
      'q1',
      const QuestionEdit(
        text: '¿Qué río?',
        options: ['Zamora', 'Malacatos'],
        correctIndex: 1,
        feedbackWrong: '¡Casi!',
      ),
    );

    expect(requests.single.method, 'PATCH');
    expect(
      requests.single.url.path,
      '/admin/quizzes/leccion-malacatos-1/questions/q1',
    );
    expect(jsonDecode(requests.single.body), {
      'text': '¿Qué río?',
      'options': ['Zamora', 'Malacatos'],
      'correctIndex': 1,
      'feedbackWrong': '¡Casi!',
    });
    expect((saved.correctIndex, saved.feedbackCorrect), (1, null));
  });

  test('habilita o deshabilita una actividad', () async {
    server = (_) => json({
      'gameId': 'A5',
      'activityId': 'A5-maze',
      'type': 'maze',
      'title': 'Laberinto',
      'enabled': false,
    });

    final activity = await repository().setActivityEnabled('A5-maze', false);

    expect(jsonDecode(requests.single.body), {'enabled': false});
    expect(requests.single.url.path, '/admin/games/activities/A5-maze');
    expect(activity.enabled, isFalse);
  });

  test('una respuesta con otra forma es ServerFailure', () async {
    server = (_) => json({'quizzes': 'no es una lista'});

    await expectLater(repository().quizzes(), throwsA(isA<ServerFailure>()));
  });
}
