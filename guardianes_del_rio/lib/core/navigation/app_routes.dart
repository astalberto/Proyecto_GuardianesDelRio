/// Rutas de la app según la arquitectura de navegación del estándar (§13).
///
/// Navegar siempre con `context.go(AppRoutes.x)`: la ruta es jerárquica, así
/// que el botón "atrás" de Android lleva al mismo padre que el enlace
/// `← {Padre}` (plan §2.5).
///
/// Cada pantalla pertenece a una sola sección de la barra inferior:
/// - **Inicio:** dashboard, Eco-Datos, Explora y lecciones, misiones, escáner.
/// - **Mapa:** mapa de cuencas, detalle de cuenca, ficha de sector, reportes.
/// - **Retos** (antes Jugar, ADR-0028): retos, trivia, resultado, minijuegos.
/// - **Perfil:** perfil y progreso, niveles, insignias. El ranking de muestra no se
///   enlaza mientras se decide si hace falta (D12, ADR-0026).
abstract final class AppRoutes {
  static const welcome = '/bienvenida';

  /// Entrar o crear una cuenta (ADR-0026). Un invitado también llega aquí
  /// desde "Necesitas una cuenta".
  static const account = '/bienvenida/cuenta';

  /// La misma pantalla, abierta en "Crear cuenta".
  static const accountRegister = '$account?modo=crear';

  /// Mientras Firebase restaura la sesión guardada (ADR-0020).
  static const loading = '/cargando';
  static const designSystem = '/sistema-de-diseno';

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

  /// Abre el mapa con un sector ya elegido.
  static String mapAtSector(String sectorId) =>
      '$map?sector=${Uri.encodeQueryComponent(sectorId)}';
  static String river(String riverId) => '$map/cuenca/${_segment(riverId)}';
  static String sector(String sectorId) => '$map/sector/${_segment(sectorId)}';
  static const reports = '/mapa/reportes';
  static const newReport = '/mapa/reportes/nuevo';

  /// Formulario de reporte con el sector ya elegido.
  static String newReportAt(String sectorId) =>
      '$newReport?sector=${Uri.encodeQueryComponent(sectorId)}';
  static const reportConfirmation = '/mapa/reportes/confirmacion';
  static String reportConfirmationFor(String reportId) =>
      '$reportConfirmation?reporte=${Uri.encodeQueryComponent(reportId)}';
  static String report(String reportId) =>
      '$map/reportes/${_segment(reportId)}';

  // Jugar
  static const play = '/jugar';
  static String trivia(String quizId) => '$play/trivia/${_segment(quizId)}';
  static String triviaResult(String quizId) =>
      '$play/resultado/${_segment(quizId)}';

  /// Minijuego: una actividad de la página de juegos de su zona.
  static String game(String activityId) =>
      '$play/minijuego/${_segment(activityId)}';

  // Perfil
  static const profile = '/perfil';
  static const badges = '/perfil/insignias';

  /// Los niveles del río y cómo se suben (ADR-0036).
  static const levels = '/perfil/niveles';
  static const ranking = '/perfil/ranking';

  /// Alertas de crecida (ADR-0031): para todos, también un invitado.
  static const floodAlerts = '/perfil/alertas';

  // Administración (ADR-0029): solo la ve una cuenta con el rol `admin`.
  static const admin = '/perfil/admin';
  static const adminReports = '/perfil/admin/reportes';
  static const adminUsers = '/perfil/admin/usuarios';
  static const adminGames = '/perfil/admin/juegos';
  static const adminQuizzes = '/perfil/admin/quizzes';
  static String adminQuestion(String lessonId, String questionId) =>
      '$adminQuizzes/${_segment(lessonId)}/${_segment(questionId)}';

  static String _segment(String value) => Uri.encodeComponent(value);
}
