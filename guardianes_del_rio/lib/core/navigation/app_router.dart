import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/screens/welcome_screen.dart';
import '../../features/gamification/presentation/screens/badges_screen.dart';
import '../../features/gamification/presentation/screens/ranking_screen.dart';
import '../../features/games/presentation/screens/games_hub_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/learning/presentation/screens/explore_screen.dart';
import '../../features/learning/presentation/screens/lesson_screen.dart';
import '../../features/learning/presentation/screens/trivia_result_screen.dart';
import '../../features/learning/presentation/screens/trivia_screen.dart';
import '../../features/map/presentation/screens/map_screen.dart';
import '../../features/missions/presentation/screens/missions_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/reports/presentation/screens/new_report_screen.dart';
import '../../features/reports/presentation/screens/report_screens.dart';
import '../../features/rivers/presentation/screens/river_detail_screen.dart';
import '../../features/rivers/presentation/screens/sector_detail_screen.dart';
import '../../features/water_quality/presentation/screens/eco_data_screen.dart';
import '../core_providers.dart';
import '../widgets/coming_soon_screen.dart';
import '../widgets/design_system_screen.dart';
import '../widgets/gdr_common.dart';
import '../widgets/state_views.dart';
import 'app_routes.dart';
import 'app_shell.dart';

/// Router de la app (go_router). Árbol del estándar §13 con una rama por
/// sección de la barra inferior. Lo que aún no existe abre [ComingSoonScreen]:
/// cada dueño cambia su `_soon(...)` por un `GoRoute` con la pantalla real.
final appRouterProvider = Provider<GoRouter>((ref) {
  final session = ref.read(sessionRepositoryProvider);
  final router = GoRouter(
    initialLocation: session.hasSeenWelcome
        ? AppRoutes.home
        : AppRoutes.welcome,
    routes: [
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      // Herramienta del equipo (F0.2): fuera de la barra inferior.
      GoRoute(
        path: AppRoutes.designSystem,
        builder: (context, state) => const DesignSystemScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [_homeRoutes()]),
          StatefulShellBranch(routes: [_mapRoutes()]),
          StatefulShellBranch(routes: [_playRoutes()]),
          StatefulShellBranch(routes: [_profileRoutes()]),
        ],
      ),
    ],
    errorBuilder: (context, state) => const Scaffold(
      body: SafeArea(
        child: GdrScreen(
          children: [
            EmptyView(
              title: 'No encontramos esta pantalla',
              message: 'Volvamos a un lugar que conoces.',
              actionLabel: 'Ir a Inicio',
              actionLocation: AppRoutes.home,
            ),
          ],
        ),
      ),
    ),
  );
  ref.onDispose(router.dispose);
  return router;
});

const _home = (label: 'Inicio', location: AppRoutes.home);
const _playRoot = (label: 'Zona de juegos', location: AppRoutes.play);

GoRoute _soon(
  String path, {
  required String overline,
  required String title,
  required String message,
  required ({String label, String location}) parent,
}) => GoRoute(
  path: path,
  builder: (context, state) => ComingSoonScreen(
    overline: overline,
    title: title,
    message: message,
    backLabel: parent.label,
    backLocation: parent.location,
    actionLabel: 'Volver a ${parent.label}',
    actionLocation: parent.location,
  ),
);

GoRoute _homeRoutes() => GoRoute(
  path: AppRoutes.home,
  builder: (context, state) => const HomeScreen(),
  routes: [
    GoRoute(
      path: 'calidad-agua',
      builder: (context, state) => const EcoDataScreen(),
    ),
    GoRoute(
      path: 'explora',
      builder: (context, state) => const ExploreScreen(),
      routes: [
        GoRoute(
          path: 'lecciones/:lessonId',
          builder: (context, state) =>
              LessonScreen(lessonId: state.pathParameters['lessonId']!),
        ),
      ],
    ),
    GoRoute(
      path: 'misiones',
      builder: (context, state) => const MissionsScreen(),
      routes: [
        _soon(
          ':missionId/recorrido',
          overline: 'Misiones',
          title: 'Mapa del recorrido',
          message: 'Muy pronto verás aquí el recorrido de tu misión.',
          parent: (label: 'Misiones ambientales', location: AppRoutes.missions),
        ),
      ],
    ),
    _soon(
      'escanear',
      overline: 'Tótems del río',
      title: 'Escáner QR',
      message: 'Muy pronto podrás escanear los tótems del río.',
      parent: _home,
    ),
    _soon(
      'qr-completado',
      overline: 'Tótems del río',
      title: 'Misión QR completada',
      message: 'Esta misión llegará junto con los tótems del río.',
      parent: _home,
    ),
  ],
);

GoRoute _mapRoutes() => GoRoute(
  path: AppRoutes.map,
  builder: (context, state) =>
      MapScreen(initialSectorId: state.uri.queryParameters['sector']),
  routes: [
    GoRoute(
      path: 'cuenca/:riverId',
      builder: (context, state) =>
          RiverDetailScreen(riverId: state.pathParameters['riverId']!),
    ),
    GoRoute(
      path: 'sector/:sectorId',
      builder: (context, state) =>
          SectorDetailScreen(sectorId: state.pathParameters['sectorId']!),
    ),
    // `nuevo` y `confirmacion` van antes de `:reportId` para que no los capture.
    GoRoute(
      path: 'reportes',
      builder: (context, state) => const ReportsScreen(),
    ),
    GoRoute(
      path: 'reportes/nuevo',
      builder: (context, state) =>
          NewReportScreen(initialSectorId: state.uri.queryParameters['sector']),
    ),
    GoRoute(
      path: 'reportes/confirmacion',
      builder: (context, state) => ReportConfirmationScreen(
        reportId: state.uri.queryParameters['reporte'],
      ),
    ),
    GoRoute(
      path: 'reportes/:reportId',
      builder: (context, state) =>
          ReportDetailScreen(reportId: state.pathParameters['reportId']!),
    ),
  ],
);

GoRoute _playRoutes() => GoRoute(
  path: AppRoutes.play,
  builder: (context, state) => const GamesHubScreen(),
  routes: [
    GoRoute(
      path: 'trivia/:quizId',
      builder: (context, state) =>
          TriviaScreen(lessonId: state.pathParameters['quizId']!),
    ),
    GoRoute(
      path: 'resultado/:quizId',
      builder: (context, state) =>
          TriviaResultScreen(lessonId: state.pathParameters['quizId']!),
    ),
    _soon(
      'minijuego/:activityId',
      overline: 'Jugar',
      title: 'Minijuego',
      message: 'Este juego todavía no está disponible. ¡Ya casi llega!',
      parent: _playRoot,
    ),
  ],
);

GoRoute _profileRoutes() => GoRoute(
  path: AppRoutes.profile,
  builder: (context, state) => const ProfileScreen(),
  routes: [
    GoRoute(
      path: 'insignias',
      builder: (context, state) => const BadgesScreen(),
    ),
    GoRoute(
      path: 'ranking',
      builder: (context, state) => const RankingScreen(),
    ),
  ],
);
