import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guardianes_del_rio/app.dart';
import 'package:guardianes_del_rio/core/core_providers.dart';
import 'package:guardianes_del_rio/core/data/progress/simulated_progress_repository.dart';
import 'package:guardianes_del_rio/core/navigation/app_router.dart';
import 'package:guardianes_del_rio/core/widgets/map/schematic_river_map.dart';
import 'package:guardianes_del_rio/features/games/data/repositories/fake_game_repository.dart';
import 'package:guardianes_del_rio/features/games/domain/repositories/game_repository.dart';
import 'package:guardianes_del_rio/features/games/games_providers.dart';
import 'package:guardianes_del_rio/features/learning/data/repositories/fake_lesson_repository.dart';
import 'package:guardianes_del_rio/features/learning/data/repositories/fake_quiz_repository.dart';
import 'package:guardianes_del_rio/features/learning/domain/repositories/lesson_repository.dart';
import 'package:guardianes_del_rio/features/learning/learning_providers.dart';
import 'package:guardianes_del_rio/features/missions/data/repositories/fake_mission_repository.dart';
import 'package:guardianes_del_rio/features/missions/domain/repositories/mission_repository.dart';
import 'package:guardianes_del_rio/features/missions/missions_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

/// Monta la app completa en un Android económico (360 de ancho) con el texto
/// del sistema al 130 %, como pide el checklist infantil (plan §2.1): si algo
/// se desborda, el test falla.
///
/// Cada repositorio usa su fake sin retardo salvo que el test pase el suyo,
/// y no hay reintentos automáticos, para que los errores se vean al instante.
/// Al agregar una feature con repositorio, se suma aquí su parámetro.
Future<ProviderContainer> pumpGuardianesApp(
  WidgetTester tester, {
  String? location,
  LessonRepository? lessons,
  GameRepository? games,
  MissionRepository? missions,
}) async {
  tester.view.physicalSize = const Size(360 * 3, 760 * 3);
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = 1.3;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();

  const instant = Duration.zero;
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      sharedPreferencesProvider.overrideWithValue(preferences),
      riverRepositoryProvider.overrideWithValue(FakeRiverRepository()),
      riverMapBuilderProvider.overrideWithValue(
        (props) => SchematicRiverMap(props: props),
      ),
      progressEventRepositoryProvider.overrideWithValue(
        SimulatedProgressRepository(
          loadRules: () async => testProgressRules(),
          store: InMemoryProgressStore(),
        ),
      ),
      lessonRepositoryProvider.overrideWithValue(
        lessons ?? FakeLessonRepository(latency: instant),
      ),
      quizRepositoryProvider.overrideWithValue(
        FakeQuizRepository(latency: instant),
      ),
      gameRepositoryProvider.overrideWithValue(
        games ?? FakeGameRepository(latency: instant),
      ),
      missionRepositoryProvider.overrideWithValue(
        missions ?? FakeMissionRepository(latency: instant),
      ),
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

extension AppRouterTester on ProviderContainer {
  GoRouter get router => read(appRouterProvider);

  String get location => router.state.matchedLocation;
}

/// Lleva [finder] a la vista y lo toca (las listas pueden quedar más abajo
/// del borde de la pantalla de 360 × 760).
Future<void> scrollAndTap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
