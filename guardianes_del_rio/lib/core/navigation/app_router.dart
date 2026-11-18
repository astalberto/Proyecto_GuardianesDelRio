import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/screens/welcome_screen.dart';
import '../../features/games/presentation/screens/games_hub_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/learning/presentation/screens/explore_screen.dart';
import '../../features/map/presentation/screens/map_screen.dart';
import '../../features/missions/presentation/screens/missions_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/rivers/presentation/screens/river_detail_screen.dart';
import '../../features/rivers/presentation/screens/sector_detail_screen.dart';
import '../core_providers.dart';
import '../widgets/coming_soon_screen.dart';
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
const _mapRoot = (label: 'Mapa de cuencas', location: AppRoutes.map);
const _playRoot = (label: 'Zona de juegos', location: AppRoutes.play);
const _profileRoot = (label: 'Perfil y progreso', location: AppRoutes.profile);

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
    _soon(
      'calidad-agua',
      overline: 'Eco-Datos',
      title: 'Sensores y calidad del agua',
      message:
          'Aún no hay sensores conectados. Mientras tanto, cada sector del '
          'mapa muestra los datos del periódico.',
      parent: _home,
    ),
    GoRoute(
      path: 'explora',
      builder: (context, state) => const ExploreScreen(),
      routes: [
        _soon(
          'lecciones/:lessonId',
          overline: 'Explora',
          title: 'Lección',
          message: 'Muy pronto podrás recorrer esta lección paso a paso.',
          parent: (label: 'Explora', location: AppRoutes.explore),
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
    _soon(
      'reportes',
      overline: 'Reportes',
      title: 'Seguimiento de reportes',
      message: 'Muy pronto podrás seguir aquí tus reportes.',
      parent: _mapRoot,
    ),
    // `nuevo` y `confirmacion` van antes de `:reportId` para que no los capture.
    _soon(
      'reportes/nuevo',
      overline: 'Reportes',
      title: 'Nuevo reporte',
      message:
          'Muy pronto podrás avisar de un problema en el río, siempre desde '
          'un lugar seguro y con una persona adulta.',
      parent: _mapRoot,
    ),
    _soon(
      'reportes/confirmacion',
      overline: 'Reportes',
      title: 'Confirmación',
      message: 'Aquí verás la confirmación de tu reporte.',
      parent: _mapRoot,
    ),
    _soon(
      'reportes/:reportId',
      overline: 'Reportes',
      title: 'Detalle de reporte',
      message: 'Aquí verás el estado de tu reporte.',
      parent: _mapRoot,
    ),
  ],
);

GoRoute _playRoutes() => GoRoute(
  path: AppRoutes.play,
  builder: (context, state) => const GamesHubScreen(),
  routes: [
    _soon(
      'trivia/:quizId',
      overline: 'Jugar',
      title: 'Trivia en progreso',
      message: 'Esta trivia todavía no está disponible. ¡Ya casi llega!',
      parent: _playRoot,
    ),
    _soon(
      'resultado/:quizId',
      overline: 'Jugar',
      title: 'Resultado de trivia',
      message: 'Aquí verás tu resultado cuando las trivias estén listas.',
      parent: _playRoot,
    ),
    _soon(
      'minijuego/:gameId',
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
    _soon(
      'insignias',
      overline: 'Tu colección',
      title: 'Premios e insignias',
      message: 'Tu álbum ya está en tu perfil. Pronto tendrá su propia vista.',
      parent: _profileRoot,
    ),
    _soon(
      'ranking',
      overline: 'Tu colección',
      title: 'Ranking',
      message: 'El ranking llegará con las cuentas escolares.',
      parent: _profileRoot,
    ),
  ],
);
