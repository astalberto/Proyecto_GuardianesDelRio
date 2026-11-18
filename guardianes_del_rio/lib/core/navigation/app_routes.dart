/// Rutas de la app según la arquitectura de navegación del estándar (§13).
///
/// Navegar siempre con `context.go(AppRoutes.x)`: la ruta es jerárquica, así
/// que el botón "atrás" de Android lleva al mismo padre que el enlace
/// `← {Padre}` (plan §2.5).
///
/// Cada pantalla pertenece a una sola sección de la barra inferior:
/// - **Inicio:** dashboard, calidad del agua, Explora y lecciones, misiones,
///   escáner QR.
/// - **Mapa:** mapa de cuencas, detalle de cuenca, ficha de sector, reportes.
/// - **Jugar:** zona de juegos, trivia, resultado, minijuegos.
/// - **Perfil:** perfil y progreso, insignias, ranking.
abstract final class AppRoutes {
  static const welcome = '/bienvenida';

  // Inicio
  static const home = '/inicio';
  static const waterQuality = '/inicio/calidad-agua';
  static const explore = '/inicio/explora';
  static String lesson(String lessonId) =>
      '$explore/lecciones/${_segment(lessonId)}';
  static const missions = '/inicio/misiones';
  static String missionRoute(String missionId) =>
      '$missions/${_segment(missionId)}/recorrido';
  static const scanner = '/inicio/escanear';
  static const scanCompleted = '/inicio/qr-completado';

  // Mapa
  static const map = '/mapa';
  static String river(String riverId) => '$map/cuenca/${_segment(riverId)}';
  static String sector(String sectorId) => '$map/sector/${_segment(sectorId)}';
  static const newReport = '/mapa/reportes/nuevo';
  static const reportConfirmation = '/mapa/reportes/confirmacion';
  static String report(String reportId) =>
      '$map/reportes/${_segment(reportId)}';

  // Jugar
  static const play = '/jugar';
  static String trivia(String quizId) => '$play/trivia/${_segment(quizId)}';
  static String triviaResult(String quizId) =>
      '$play/resultado/${_segment(quizId)}';
  static String game(String gameId) => '$play/minijuego/${_segment(gameId)}';

  // Perfil
  static const profile = '/perfil';
  static const badges = '/perfil/insignias';
  static const ranking = '/perfil/ranking';

  static String _segment(String value) => Uri.encodeComponent(value);
}
