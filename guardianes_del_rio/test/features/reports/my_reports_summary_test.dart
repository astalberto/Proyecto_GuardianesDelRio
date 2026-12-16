import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/features/reports/domain/entities/my_reports_summary.dart';
import 'package:guardianes_del_rio/features/reports/domain/entities/report.dart';

import '../../helpers/pump_app.dart';

Report _report(
  String id,
  ReportStatus status, {
  bool pending = false,
  DateTime? createdAt,
}) => Report(
  id: id,
  category: ReportCategory.trash,
  sectorId: 'A3',
  sectorName: 'La Tebaida',
  createdAt: createdAt ?? DateTime(2026, 12, 3),
  status: status,
  pending: pending,
);

void main() {
  test('cuenta los que esperan respuesta y los aprobados', () {
    final summary = MyReportsSummary.of([
      _report('nuevo', ReportStatus.received, pending: true),
      _report('revisión', ReportStatus.inReview),
      _report('aprobado', ReportStatus.approved),
      _report('atendido', ReportStatus.resolved),
      _report('rechazado', ReportStatus.rejected),
    ]);

    expect(summary.total, 5);
    expect(summary.waiting, 2);
    expect(summary.approved, 2);
    expect(summary.latest?.id, 'nuevo');
    expect(summary.isEmpty, isFalse);
  });

  test('sin reportes está vacío y no hay último', () {
    final summary = MyReportsSummary.of(const []);

    expect(summary.isEmpty, isTrue);
    expect(summary.latest, isNull);
  });

  testWidgets(
    'con un reporte, Inicio muestra el último y Perfil lleva a la lista',
    (tester) async {
      final app = await pumpGuardianesApp(
        tester,
        location: AppRoutes.newReportAt('A3'),
      );
      await scrollAndTap(tester, find.text('Basura'));
      await scrollTo(tester, find.text('Enviar reporte'));
      await scrollAndTap(tester, find.text('Estoy en un lugar seguro.'));
      await scrollAndTap(tester, find.text('Enviar reporte'));

      app.router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      // Va después de "Los ríos hoy" (ADR-0041).
      await scrollTo(tester, find.text('1 espera respuesta'));
      expect(find.text('Tu último reporte'), findsOneWidget);
      expect(find.text('Basura en La Tebaida'), findsOneWidget);
      expect(find.text('1 espera respuesta'), findsOneWidget);
      await scrollAndTap(tester, find.text('Basura en La Tebaida'));
      expect(app.location, AppRoutes.reports);

      app.router.go(AppRoutes.profile);
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('Ver mis reportes'));
      expect(find.bySemanticsLabel('1, enviado'), findsOneWidget);
      await scrollAndTap(tester, find.text('Ver mis reportes'));
      expect(app.location, AppRoutes.reports);
    },
  );
}
