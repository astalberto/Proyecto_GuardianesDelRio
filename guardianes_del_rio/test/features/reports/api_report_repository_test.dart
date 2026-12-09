import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/api/api_client.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/reports/data/datasources/cloudinary_upload_datasource.dart';
import 'package:guardianes_del_rio/features/reports/data/datasources/report_api_datasource.dart';
import 'package:guardianes_del_rio/features/reports/data/datasources/report_firestore_datasource.dart';
import 'package:guardianes_del_rio/features/reports/data/repositories/api_report_repository.dart';
import 'package:guardianes_del_rio/features/reports/data/datasources/report_local_source.dart';
import 'package:guardianes_del_rio/features/reports/data/repositories/local_report_repository.dart';
import 'package:guardianes_del_rio/features/reports/domain/entities/report.dart';
import 'package:guardianes_del_rio/features/reports/domain/repositories/report_photo_repository.dart';
import 'package:guardianes_del_rio/features/reports/domain/usecases/report_usecases.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_session.dart';

/// Recuerda qué copias de fotos se borraron.
final class _RecordingPhotos implements ReportPhotoRepository {
  final discarded = <String>[];

  @override
  bool get isAvailable => true;

  @override
  Future<String?> pick(PhotoSource source) async => null;

  @override
  Future<void> discard(String path) async => discarded.add(path);
}

void main() {
  late FakeFirebaseFirestore firestore;
  late LocalReportRepository saved;
  late ApiReportRepository repository;
  late List<Map<String, dynamic>> sent;
  late Future<http.Response> Function(Map<String, dynamic> body) server;
  late Future<http.Response> Function(Map<String, dynamic> body) signer;
  late Future<http.Response> Function(http.Request request) cloudinary;
  late List<String> signed;
  late _RecordingPhotos photos;
  late Directory folder;
  late String photoPath;

  http.Response json(Object body, int status) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  /// Lo que hace el backend: guarda `reports/{uid}_{id}` y lo devuelve.
  Future<http.Response> accept(Map<String, dynamic> body) async {
    final doc = {
      'uid': 'u1',
      'anonymous': true,
      'category': body['category'],
      'sectorId': body['sectorId'],
      'description': body['description'],
      'photoUrl': null,
      'status': 'received',
      'createdAt': Timestamp.fromDate(DateTime.utc(2026, 11, 22, 15, 0, 5)),
      'clientCreatedAt': Timestamp.fromDate(
        DateTime.parse(body['clientCreatedAt'] as String),
      ),
    };
    await firestore.doc('reports/u1_${body['id']}').set(doc);
    return json({
      ...body,
      ...doc,
      'id': 'u1_${body['id']}',
      'createdAt': '2026-11-22T15:00:05Z',
      'clientCreatedAt': body['clientCreatedAt'],
    }, 201);
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    firestore = FakeFirebaseFirestore();
    saved = LocalReportRepository(
      ReportLocalSource(await SharedPreferences.getInstance()),
      const FakeSession(),
    );
    sent = [];
    signed = [];
    server = accept;
    signer = (body) async => json({
      'cloudName': 'nube',
      'apiKey': '123',
      'uploadUrl': 'https://api.cloudinary.test/v1_1/nube/image/upload',
      'folder': 'reports/u1',
      'publicId': 'reports/u1/${body['reportId']}',
      'uploadPreset': 'reportes',
      'timestamp': 1,
      'allowedFormats': 'jpg,png,webp',
      'signature': 'firma',
    }, 200);
    cloudinary = (_) async => json({
      'secure_url':
          'https://res.cloudinary.com/nube/image/upload/v1/reports/u1/x.jpg',
    }, 200);
    photos = _RecordingPhotos();
    folder = await Directory.systemTemp.createTemp('fotos');
    photoPath = '${folder.path}/foto.jpg';
    await File(photoPath).writeAsBytes([1, 2, 3]);
    repository = ApiReportRepository(
      ReportApiDataSource(
        ApiClient(
          baseUrl: 'http://api.test',
          idToken: ({required refresh}) async => 'token',
          client: MockClient((request) async {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            if (request.url.path == '/reports/upload-signature') {
              signed.add(body['reportId'] as String);
              return signer(body);
            }
            expect(request.url.path, '/reports/new');
            sent.add(body);
            return server(body);
          }),
        ),
      ),
      ReportFirestoreDataSource(firestore),
      saved,
      const FakeSession(),
      sectorNames: () async => {'A3': 'La Tebaida', 'B2': 'Sector B2'},
      uploads: CloudinaryUploadDataSource(
        client: MockClient.streaming((request, body) async {
          final bytes = await body.toBytes();
          final response = await cloudinary(
            http.Request(request.method, request.url)
              ..headers.addAll(request.headers)
              ..bodyBytes = bytes,
          );
          return http.StreamedResponse(
            Stream.value(response.bodyBytes),
            response.statusCode,
            headers: response.headers,
          );
        }),
      ),
      photos: photos,
      clock: () => DateTime.utc(2026, 11, 22, 15),
      random: Random(1),
      // Los reintentos los dispara la prueba, no un temporizador.
      retryDelay: (_) => const Duration(days: 1),
    );
  });

  tearDown(() async {
    repository.dispose();
    saved.dispose();
    await folder.delete(recursive: true);
  });

  const draft = NewReport(
    category: ReportCategory.trash,
    sectorId: 'A3',
    sectorName: 'La Tebaida',
    description: '  Bolsas junto al puente.  ',
  );

  /// La lista de "Mis reportes" en cuanto cumple [ready].
  Future<List<Report>> mine(bool Function(List<Report>) ready) => repository
      .watchMyReports('u1')
      .firstWhere(ready)
      .timeout(const Duration(seconds: 2));

  test('con conexión envía lo que escribió el usuario y Mis reportes lo lee '
      'de Firestore', () async {
    final report = await CreateReportUseCase(repository)(draft);

    expect(sent.single, {
      'id': report.id,
      'clientCreatedAt': '2026-11-22T15:00:00.000Z',
      'category': 'trash',
      'sectorId': 'A3',
      'description': 'Bolsas junto al puente.',
    });
    expect(report.id, matches(RegExp(r'^[A-Za-z0-9]{20}$')));
    expect(report.pending, isFalse);

    final list = await mine((reports) => reports.isNotEmpty);
    expect(list.single.id, report.id); // el ID del teléfono, sin `u1_`
    expect(list.single.sectorName, 'La Tebaida');
    expect(list.single.createdAt, DateTime.utc(2026, 11, 22, 15).toLocal());
    await pumpEventQueue();
    expect(
      saved.read('u1'),
      isEmpty,
    ); // la copia se borra al llegar a Firestore
  });

  test('el estado que pone la moderación llega en vivo', () async {
    final report = await repository.createReport(draft);
    final statuses = <ReportStatus>[];
    final sub = repository
        .watchMyReports('u1')
        .listen((list) => statuses.addAll(list.map((r) => r.status)));
    await pumpEventQueue();

    await firestore.doc('reports/u1_${report.id}').update({
      'status': 'rejected',
    });
    await pumpEventQueue();
    await sub.cancel();

    expect(statuses.first, ReportStatus.received);
    expect(statuses.last, ReportStatus.rejected);
  });

  test('el historial llega con sus fechas; sin él, se arma desde la '
      'creación (ADR-0034)', () async {
    final created = DateTime.utc(2026, 12, 1, 15);
    final approved = DateTime.utc(2026, 12, 3, 15);
    await firestore.doc('reports/u1_con-historial').set({
      'uid': 'u1',
      'category': 'trash',
      'sectorId': 'A3',
      'status': 'approved',
      'createdAt': Timestamp.fromDate(created),
      'history': [
        {'status': 'received', 'at': Timestamp.fromDate(created)},
        {'status': 'approved', 'at': Timestamp.fromDate(approved)},
        {'status': 'desconocido', 'at': Timestamp.fromDate(approved)},
      ],
    });
    await firestore.doc('reports/u1_sin-historial').set({
      'uid': 'u1',
      'category': 'smell',
      'sectorId': 'B2',
      'status': 'in_review',
      'createdAt': Timestamp.fromDate(created),
    });

    final reports = {
      for (final report in await mine((list) => list.length == 2))
        report.id: report,
    };

    final withHistory = reports['con-historial']!;
    expect(withHistory.history.map((step) => step.status), [
      ReportStatus.received,
      ReportStatus.approved,
    ]);
    expect(withHistory.updatedAt, approved.toLocal());
    final without = reports['sin-historial']!;
    expect(without.history.single.status, ReportStatus.received);
    expect(without.history.single.at, created.toLocal());
    expect(without.updatedAt, isNull);
  });

  test('solo aparecen los reportes propios', () async {
    await firestore.doc('reports/u2_otro12345').set({
      'uid': 'u2',
      'category': 'smell',
      'sectorId': 'B2',
      'status': 'approved',
      'createdAt': Timestamp.fromDate(DateTime.utc(2026, 11, 20)),
    });

    expect(await mine((_) => true), isEmpty);
  });

  test('sin conexión queda por enviar, se ve en Mis reportes y se envía al '
      'volver con el mismo ID', () async {
    server = (_) async => throw http.ClientException('Sin red');

    final report = await repository.createReport(draft);

    expect(report.pending, isTrue);
    final offline = await mine((reports) => reports.isNotEmpty);
    expect(offline.single.pending, isTrue);

    server = accept;
    final online = await mine(
      (reports) => reports.length == 1 && !reports.single.pending,
    );

    expect(sent.map((body) => body['id']), [report.id, report.id]);
    expect(online.single.id, report.id);
    expect(online.single.status, ReportStatus.received);
  });

  test('un rechazo de la API llega como Failure y no se guarda', () async {
    server = (_) async => json({
      'error': {
        'code': 'unknown_sector',
        'message': 'Ese sector no existe',
        'requestId': 'r1',
      },
    }, 422);

    await expectLater(
      repository.createReport(draft),
      throwsA(isA<ValidationFailure>()),
    );
    expect(saved.read('u1'), isEmpty);
    expect(await mine((_) => true), isEmpty);
  });

  group('con foto (ADR-0023)', () {
    final withPhoto = NewReport(
      category: ReportCategory.trash,
      sectorId: 'A3',
      sectorName: 'La Tebaida',
      photoPath: 'se reemplaza en cada prueba',
    );
    NewReport photoDraft() => NewReport(
      category: withPhoto.category,
      sectorId: withPhoto.sectorId,
      sectorName: withPhoto.sectorName,
      photoPath: photoPath,
    );

    test(
      'sube la foto con el nombre del reporte, la envía y borra la copia',
      () async {
        String? uploadedBody;
        cloudinary = (request) async {
          uploadedBody = latin1.decode(request.bodyBytes);
          return json({
            'secure_url': 'https://res.cloudinary.com/nube/image/upload/v1/reports/u1/x.jpg',
          }, 200);
        };

        final report = await CreateReportUseCase(repository)(photoDraft());

        expect(signed, [report.id]);
        expect(uploadedBody, contains('reports/u1/${report.id}'));
        expect(uploadedBody, contains('reportes')); // el upload preset
        expect(
          sent.single['photoUrl'],
          'https://res.cloudinary.com/nube/image/upload/v1/reports/u1/x.jpg',
        );
        expect(report.pending, isFalse);
        expect(photos.discarded, [photoPath]);
      },
    );

    test(
      'con las fotos apagadas en el servidor, el reporte va sin foto',
      () async {
        signer = (_) async => json({
          'error': {'code': 'photo_uploads_disabled', 'message': 'Apagadas'},
        }, 503);

        final report = await repository.createReport(photoDraft());

        expect(report.pending, isFalse);
        expect(sent.single.containsKey('photoUrl'), isFalse);
      },
    );

    test(
      'sin conexión con Cloudinary queda por enviar y guarda la foto',
      () async {
        cloudinary = (_) async => throw http.ClientException('Sin red');

        final report = await repository.createReport(photoDraft());

        expect(report.pending, isTrue);
        expect(report.photoPath, photoPath);
        expect(sent, isEmpty);
        expect(photos.discarded, isEmpty);
        expect(saved.read('u1').single.photoPath, photoPath);
      },
    );

    test('en "Mal olor" no se envía la foto', () async {
      await CreateReportUseCase(repository)(
        NewReport(
          category: ReportCategory.smell,
          sectorId: 'A3',
          sectorName: 'La Tebaida',
          photoPath: photoPath,
        ),
      );

      expect(signed, isEmpty);
      expect(sent.single.containsKey('photoUrl'), isFalse);
    });
  });
}
