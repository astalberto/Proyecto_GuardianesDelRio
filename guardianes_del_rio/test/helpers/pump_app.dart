import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guardianes_del_rio/app.dart';
import 'package:guardianes_del_rio/core/core_providers.dart';
import 'package:guardianes_del_rio/core/data/progress/progress_rules.dart';
import 'package:guardianes_del_rio/core/data/progress/simulated_progress_repository.dart';
import 'package:guardianes_del_rio/core/domain/repositories/account_repository.dart';
import 'package:guardianes_del_rio/core/domain/repositories/progress_event_repository.dart';
import 'package:guardianes_del_rio/core/domain/repositories/river_repository.dart';
import 'package:guardianes_del_rio/core/domain/repositories/session_repository.dart';
import 'package:guardianes_del_rio/core/navigation/app_router.dart';
import 'package:guardianes_del_rio/core/widgets/map/river_map.dart';
import 'package:guardianes_del_rio/core/widgets/map/schematic_river_map.dart';
import 'package:guardianes_del_rio/features/notifications/domain/repositories/incoming_push_repository.dart';
import 'package:guardianes_del_rio/features/notifications/notifications_providers.dart';
import 'package:guardianes_del_rio/features/admin/admin_providers.dart';
import 'package:guardianes_del_rio/features/admin/domain/repositories/admin_repository.dart';
import 'package:guardianes_del_rio/features/games/domain/repositories/game_repository.dart';
import 'package:guardianes_del_rio/features/games/games_providers.dart';
import 'package:guardianes_del_rio/features/learning/domain/repositories/lesson_repository.dart';
import 'package:guardianes_del_rio/features/learning/learning_providers.dart';
import 'package:guardianes_del_rio/features/map/domain/public_report.dart';
import 'package:guardianes_del_rio/features/map/map_providers.dart';
import 'package:guardianes_del_rio/features/reports/data/repositories/report_photo_repository_impl.dart';
import 'package:guardianes_del_rio/features/reports/domain/repositories/report_photo_repository.dart';
import 'package:guardianes_del_rio/features/reports/reports_providers.dart';
import 'package:guardianes_del_rio/features/water_quality/domain/repositories/river_flow_repository.dart';
import 'package:guardianes_del_rio/features/water_quality/water_quality_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_game_repository.dart';
import 'fake_river_flow_repository.dart';
import 'fixtures.dart';
import 'packaged_lessons.dart';

/// Monta la app completa en un Android económico (360 de ancho) con el texto
/// del sistema al 130 %, como pide el checklist (plan §2.1): si algo
/// se desborda, el test falla.
///
/// Cada repositorio usa su fake sin retardo salvo que el test pase el suyo;
/// las lecciones son las reales del contenido empaquetado
/// (`packaged_lessons.dart`). No hay reintentos automáticos, para que los
/// errores se vean al instante.
/// Al agregar una feature con repositorio, se suma aquí su parámetro.
///
/// Sin [location], la app arranca sin sesión, en la Bienvenida. Con
/// [location], el invitado local ya entró: el router no deja ver pantallas
/// sin sesión (ADR-0020). [session] reemplaza la sesión local, [progress] el
/// progreso simulado, [accounts] el perfil de la cuenta (ADR-0026), [admin]
/// la administración (ADR-0029), [rivers] el catálogo de ríos y sectores y
/// [flows] el caudal estimado (ADR-0039), que nunca sale a la red.
Future<ProviderContainer> pumpGuardianesApp(
  WidgetTester tester, {
  String? location,
  SessionRepository? session,
  ProgressEventRepository? progress,
  AccountRepository? accounts,
  AdminRepository? admin,
  LessonRepository? lessons,
  GameRepository? games,
  RiverRepository? rivers,
  RiverFlowRepository? flows,
  ProgressRules? rules,
  RiverMapBuilder? mapBuilder,
  PublicReportRepository? publicReports,
  IncomingPushRepository? incomingPush,
  // Sin cámara por defecto: el test que prueba la foto pasa la suya.
  ReportPhotoRepository photos = const NoReportPhotoRepository(),
}) async {
  _useSmallPhone(tester);

  SharedPreferences.setMockInitialValues(
    location == null ? {} : {'welcome_seen_v1': true},
  );
  final preferences = await SharedPreferences.getInstance();

  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      sharedPreferencesProvider.overrideWithValue(preferences),
      if (session != null) sessionRepositoryProvider.overrideWithValue(session),
      if (accounts != null)
        accountRepositoryProvider.overrideWithValue(accounts),
      if (admin != null) adminRepositoryProvider.overrideWithValue(admin),
      riverRepositoryProvider.overrideWithValue(
        rivers ?? FakeRiverRepository(),
      ),
      riverFlowRepositoryProvider.overrideWithValue(
        flows ?? FakeRiverFlowRepository(),
      ),
      riverMapBuilderProvider.overrideWithValue(
        mapBuilder ?? (props) => SchematicRiverMap(props: props),
      ),
      progressRulesProvider.overrideWith(
        (ref) async => rules ?? testProgressRules(),
      ),
      progressEventRepositoryProvider.overrideWithValue(
        progress ??
            SimulatedProgressRepository(
              loadRules: () async => rules ?? testProgressRules(),
              store: InMemoryProgressStore(),
            ),
      ),
      lessonRepositoryProvider.overrideWithValue(
        lessons ?? packagedLessonRepository(),
      ),
      gameRepositoryProvider.overrideWithValue(games ?? FakeGameRepository()),
      reportPhotoRepositoryProvider.overrideWithValue(photos),
      if (publicReports != null)
        publicReportRepositoryProvider.overrideWithValue(publicReports),
      if (incomingPush != null)
        incomingPushRepositoryProvider.overrideWithValue(incomingPush),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const GuardianesApp(),
    ),
  );
  if (location != null) container.read(appRouterProvider).go(location);
  await tester.pumpAndSettle();
  return container;
}

/// Monta una sola pantalla con [overrides] propios, para los estados que la
/// app completa no produce, como un error al cargar.
Future<ProviderContainer> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  List<Override> overrides = const [],
}) async {
  _useSmallPhone(tester);
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      sharedPreferencesProvider.overrideWithValue(preferences),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: GuardianesApp.locale,
        supportedLocales: GuardianesApp.supportedLocales,
        localizationsDelegates: GuardianesApp.localizationsDelegates,
        home: Scaffold(body: screen),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void _useSmallPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(360 * 3, 760 * 3);
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = 1.3;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

extension AppRouterTester on ProviderContainer {
  GoRouter get router => read(appRouterProvider);

  String get location => router.state.matchedLocation;
}

/// Desplaza la lista vertical de la pantalla hasta que [finder] se construya
/// y se vea: `GdrScreen` es un `ListView`, que no construye lo que queda muy
/// abajo del borde.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    150,
    scrollable: find
        .byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        )
        .first,
  );
  await tester.pumpAndSettle();
}

/// Lleva [finder] a la vista y lo toca (las listas pueden quedar más abajo
/// del borde de la pantalla de 360 × 760).
Future<void> scrollAndTap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
