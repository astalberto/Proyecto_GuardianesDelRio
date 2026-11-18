import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/games/presentation/screens/games_hub_screen.dart';
import '../../features/learning/presentation/screens/explore_screen.dart';
import '../../features/missions/presentation/screens/missions_screen.dart';
import 'app_routes.dart';
import 'app_shell.dart';
import 'placeholder_screen.dart';

/// Router de la app (go_router). Árbol del estándar §13 con una rama por
/// sección de la barra inferior.
///
/// Las pantallas que aún no existen son [PlaceholderScreen]: cada dueño cambia
/// el `_page(...)` de su pantalla por un `GoRoute` con su screen real, sin
/// tocar las rutas. En el Sprint 2 se agrega el `redirect` según la sesión
/// (F0.3).
final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.welcome,
    routes: [
      _page(
        AppRoutes.welcome,
        section: 'Guardianes del Río',
        title: 'Bienvenida',
        links: const [PlaceholderLink('Empezar aventura', AppRoutes.home)],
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
    errorBuilder: (context, state) => const PlaceholderScreen(
      section: 'Guardianes del Río',
      title: 'No encontramos esta pantalla',
      description: 'Volvamos a un lugar que conoces.',
      links: [PlaceholderLink('Ir a Inicio', AppRoutes.home)],
    ),
  );
  ref.onDispose(router.dispose);
  return router;
});

// IDs de ejemplo para recorrer las rutas de detalle; coinciden con los fakes.
const _sampleLesson = 'leccion-malacatos-1';

const _toHome = PlaceholderLink('Inicio', AppRoutes.home);
const _toMap = PlaceholderLink('Mapa de cuencas', AppRoutes.map);
const _toPlay = PlaceholderLink('Zona de juegos', AppRoutes.play);
const _toProfile = PlaceholderLink('Perfil y progreso', AppRoutes.profile);

GoRoute _homeRoutes() => _page(
  AppRoutes.home,
  section: 'Inicio',
  title: 'Inicio',
  links: const [
    PlaceholderLink('Sensores y calidad del agua', AppRoutes.waterQuality),
    PlaceholderLink('Explora · Historia y Eco-Datos', AppRoutes.explore),
    PlaceholderLink('Misiones ambientales', AppRoutes.missions),
  ],
  routes: [
    _page(
      'calidad-agua',
      section: 'Inicio',
      title: 'Sensores y calidad del agua',
      parent: _toHome,
      links: const [PlaceholderLink('Reportar residuo', AppRoutes.newReport)],
    ),
    GoRoute(
      path: 'explora',
      builder: (context, state) => const ExploreScreen(),
      routes: [
        _page(
          'lecciones/:lessonId',
          section: 'Inicio',
          title: 'Lección',
          parent: const PlaceholderLink('Explora', AppRoutes.explore),
          links: [
            PlaceholderLink('Hacer la trivia', AppRoutes.trivia(_sampleLesson)),
          ],
        ),
      ],
    ),
    GoRoute(
      path: 'misiones',
      builder: (context, state) => const MissionsScreen(),
      routes: [
        _page(
          ':missionId/recorrido',
          section: 'Inicio',
          title: 'Mapa del recorrido',
          parent: const PlaceholderLink(
            'Misiones ambientales',
            AppRoutes.missions,
          ),
        ),
      ],
    ),
    // Mientras no existan los tótems (decisión D1), el escáner solo anuncia
    // que llega pronto (decisión D2).
    _page(
      'escanear',
      section: 'Inicio',
      title: 'Escáner QR',
      description: 'Muy pronto podrás escanear los tótems del río.',
      parent: _toHome,
      links: const [
        PlaceholderLink('Simular tótem encontrado', AppRoutes.scanCompleted),
      ],
    ),
    _page(
      'qr-completado',
      section: 'Inicio',
      title: 'Misión QR completada',
      parent: _toHome,
    ),
  ],
);

GoRoute _mapRoutes() => _page(
  AppRoutes.map,
  section: 'Mapa',
  title: 'Mapa de cuencas',
  links: [
    PlaceholderLink('Río Malacatos', AppRoutes.river('malacatos')),
    PlaceholderLink('Río Zamora', AppRoutes.river('zamora')),
    PlaceholderLink('Sector La Tebaida', AppRoutes.sector('A3')),
    const PlaceholderLink('Nuevo reporte', AppRoutes.newReport),
  ],
  routes: [
    _page(
      'cuenca/:riverId',
      section: 'Mapa',
      title: 'Detalle de cuenca',
      parent: _toMap,
      links: [
        PlaceholderLink('Lección del río', AppRoutes.lesson(_sampleLesson)),
        const PlaceholderLink('Nuevo reporte', AppRoutes.newReport),
      ],
    ),
    _page(
      'sector/:sectorId',
      section: 'Mapa',
      title: 'Ficha de sector',
      parent: _toMap,
    ),
    // `nuevo` y `confirmacion` van antes de `:reportId` para que no los capture.
    _page(
      'reportes/nuevo',
      section: 'Mapa',
      title: 'Nuevo reporte',
      parent: _toMap,
      links: const [
        PlaceholderLink('Enviar reporte', AppRoutes.reportConfirmation),
      ],
    ),
    _page(
      'reportes/confirmacion',
      section: 'Mapa',
      title: 'Confirmación',
      parent: _toMap,
      links: [PlaceholderLink('Ver mi reporte', AppRoutes.report('demo'))],
    ),
    _page(
      'reportes/:reportId',
      section: 'Mapa',
      title: 'Detalle de reporte',
      parent: _toMap,
    ),
  ],
);

GoRoute _playRoutes() => GoRoute(
  path: AppRoutes.play,
  builder: (context, state) => const GamesHubScreen(),
  routes: [
    _page(
      'trivia/:quizId',
      section: 'Jugar',
      title: 'Trivia en progreso',
      parent: _toPlay,
      links: [
        PlaceholderLink(
          'Terminar trivia',
          AppRoutes.triviaResult(_sampleLesson),
        ),
      ],
    ),
    _page(
      'resultado/:quizId',
      section: 'Jugar',
      title: 'Resultado de trivia',
      parent: _toPlay,
    ),
    _page(
      'minijuego/:gameId',
      section: 'Jugar',
      title: 'Minijuego',
      parent: _toPlay,
    ),
  ],
);

GoRoute _profileRoutes() => _page(
  AppRoutes.profile,
  section: 'Perfil',
  title: 'Perfil y progreso',
  links: const [
    PlaceholderLink('Premios e insignias', AppRoutes.badges),
    PlaceholderLink('Ranking', AppRoutes.ranking),
  ],
  routes: [
    _page(
      'insignias',
      section: 'Perfil',
      title: 'Premios e insignias',
      parent: _toProfile,
    ),
    _page('ranking', section: 'Perfil', title: 'Ranking', parent: _toProfile),
  ],
);

/// Ruta con pantalla provisional. Si la ruta tiene parámetros, la
/// descripción los muestra para comprobar que llegan bien.
GoRoute _page(
  String path, {
  required String section,
  required String title,
  String? description,
  PlaceholderLink? parent,
  List<PlaceholderLink> links = const [],
  List<RouteBase> routes = const [],
}) {
  return GoRoute(
    path: path,
    routes: routes,
    builder: (context, state) {
      final params = state.pathParameters.values;
      return PlaceholderScreen(
        section: section,
        title: title,
        description: [
          description ?? 'Pantalla en construcción.',
          ...params,
        ].join(' · '),
        parent: parent,
        links: links,
      );
    },
  );
}
