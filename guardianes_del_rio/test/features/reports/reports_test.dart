import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/features/reports/data/datasources/report_local_source.dart';
import 'package:guardianes_del_rio/features/reports/data/repositories/local_report_repository.dart';
import 'package:guardianes_del_rio/features/reports/domain/entities/report.dart';
import 'package:guardianes_del_rio/features/reports/domain/repositories/report_photo_repository.dart';
import 'package:guardianes_del_rio/features/reports/domain/usecases/report_usecases.dart';
import 'package:guardianes_del_rio/features/reports/presentation/widgets/report_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_session.dart';
import '../../helpers/pump_app.dart';

/// Una cámara de mentira: cada foto es una ruta nueva.
final class _FakePhotos implements ReportPhotoRepository {
  final picked = <PhotoSource>[];
  final discarded = <String>[];

  @override
  bool get isAvailable => true;

  @override
  Future<String?> pick(PhotoSource source) async {
    picked.add(source);
    return '/fotos/${picked.length}.jpg';
  }

  @override
  Future<void> discard(String path) async => discarded.add(path);
}

void main() {
  testWidgets('el historial muestra cada estado con su fecha, lo último '
      'arriba (ADR-0034)', (tester) async {
    await pumpScreen(
      tester,
      ReportHistoryList([
        ReportStatusChange(
          status: ReportStatus.received,
          at: DateTime(2026, 12, 1, 10),
        ),
        ReportStatusChange(
          status: ReportStatus.approved,
          at: DateTime(2026, 12, 3, 10),
        ),
      ]),
    );

    expect(find.text('Historial'), findsOneWidget);
    final approved = find.text('Aprobado · 3 de diciembre de 2026');
    final received = find.text('Recibido · 1 de diciembre de 2026');
    expect(approved, findsOneWidget);
    expect(received, findsOneWidget);
    expect(
      tester.getTopLeft(approved).dy,
      lessThan(tester.getTopLeft(received).dy),
    );
  });

  late LocalReportRepository repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    repository = LocalReportRepository(
      ReportLocalSource(await SharedPreferences.getInstance()),
      const FakeSession(),
      clock: () => DateTime(2026, 11, 18, 9),
    );
  });

  tearDown(() => repository.dispose());

  NewReport draft({String? description}) => NewReport(
    category: ReportCategory.trash,
    sectorId: 'A3',
    sectorName: 'La Tebaida',
    description: description,
  );

  test('el reporte queda Recibido y aparece en mis reportes', () async {
    final report = await CreateReportUseCase(repository)(
      draft(description: '  Bolsas junto al puente.  '),
    );

    expect(report.status, ReportStatus.received);
    expect(report.description, 'Bolsas junto al puente.');
    final mine = await repository.watchMyReports('u1').first;
    expect(mine.map((item) => item.id), [report.id]);
  });

  test('un reporte hecho con la lista en pausa llega al reanudarla', () async {
    // Riverpod pausa la lista del centro "Reportar" mientras el formulario
    // está encima (ADR-0037).
    final lists = <List<Report>>[];
    final subscription = repository.watchMyReports('u1').listen(lists.add);
    addTearDown(subscription.cancel);
    await Future<void>.delayed(Duration.zero);
    subscription.pause();

    final report = await CreateReportUseCase(repository)(draft());
    subscription.resume();
    await Future<void>.delayed(Duration.zero);

    expect(lists.first, isEmpty);
    expect(lists.last.map((item) => item.id), [report.id]);
  });

  test('una descripción vacía cuenta como sin descripción', () async {
    final report = await CreateReportUseCase(repository)(
      draft(description: '   '),
    );

    expect(report.description, isNull);
  });

  test('más de 500 caracteres lanza ValidationFailure', () async {
    await expectLater(
      CreateReportUseCase(repository)(draft(description: 'a' * 501)),
      throwsA(isA<ValidationFailure>()),
    );
  });

  testWidgets(
    'se reporta desde un sector, con la seguridad confirmada, y se sigue',
    (tester) async {
      final app = await pumpGuardianesApp(
        tester,
        location: AppRoutes.newReportAt('A3'),
      );
      expect(find.text('Primero, tu seguridad'), findsOneWidget);

      await scrollAndTap(tester, find.text('Basura'));
      await scrollTo(tester, find.text('Enviar reporte'));
      expect(
        find.textContaining('confirma que estás seguro'),
        findsOneWidget,
        reason: 'Sin la casilla no se puede enviar',
      );

      await scrollAndTap(tester, find.text('Estoy en un lugar seguro.'));
      await scrollAndTap(tester, find.text('Enviar reporte'));

      expect(app.location, AppRoutes.reportConfirmation);
      expect(find.text('¡Gracias por cuidar el río!'), findsOneWidget);
      expect(find.text('Basura en La Tebaida'), findsOneWidget);

      await scrollAndTap(tester, find.text('Ver mis reportes →'));
      expect(find.text('1 reporte'), findsOneWidget);

      await scrollAndTap(tester, find.text('Basura'));
      expect(find.text('Detalle de reporte'), findsOneWidget);
      expect(find.text('Recibido · Ahora'), findsOneWidget);
    },
  );

  testWidgets('con cámara, la foto es obligatoria salvo en "Mal olor" y se '
      'puede cambiar (ADR-0023)', (tester) async {
    final photos = _FakePhotos();
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.newReportAt('A3'),
      photos: photos,
    );

    await scrollAndTap(tester, find.text('Basura'));
    await scrollAndTap(tester, find.text('Estoy en un lugar seguro.'));
    await scrollTo(tester, find.text('Enviar reporte'));
    expect(find.text('Para enviar, agrega una foto.'), findsOneWidget);

    await scrollAndTap(tester, find.text('Elegir de la galería'));
    expect(photos.picked, [PhotoSource.gallery]);
    expect(find.text('Quitar foto'), findsOneWidget);
    expect(find.textContaining('agrega una foto'), findsNothing);

    // Cambiarla borra la copia de la anterior.
    await scrollAndTap(tester, find.text('Cambiar foto'));
    expect(photos.discarded, ['/fotos/1.jpg']);

    await scrollAndTap(tester, find.text('Enviar reporte'));
    expect(app.location, AppRoutes.reportConfirmation);
    expect(photos.discarded, ['/fotos/1.jpg'], reason: 'la enviada se queda');
  });

  testWidgets('"Mal olor" se envía sin foto', (tester) async {
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.newReportAt('A3'),
      photos: _FakePhotos(),
    );

    await scrollAndTap(tester, find.text('Mal olor'));
    await scrollTo(tester, find.textContaining('no se fotografía'));
    await scrollAndTap(tester, find.text('Estoy en un lugar seguro.'));
    await scrollAndTap(tester, find.text('Enviar reporte'));

    expect(app.location, AppRoutes.reportConfirmation);
  });
}
