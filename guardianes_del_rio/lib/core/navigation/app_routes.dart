/// Rutas de la app según la arquitectura de navegación del estándar (§13 y
/// enmienda E-07).
///
/// Navegar siempre con `context.go(AppRoutes.x)`: la ruta es jerárquica, así
/// que el botón "atrás" de Android lleva al mismo padre que el enlace
/// `← {Padre}` (plan §2.5).
///
/// Cada pantalla pertenece a una sola sección de la barra inferior
/// (ADR-0037):
/// - **Inicio:** dashboard, Eco-Datos (alertas, sensores y datos del
///   periódico), Lecciones con su trivia y su resultado.
/// - **Mapa:** mapa de los ríos, ficha del río y ficha del sector.
/// - **Reportar** (botón central): nuevo reporte, confirmación, Mis reportes y
///   su detalle.
/// - **Retos** (antes Jugar, ADR-0028): misiones, retos, trivias sueltas,
///   resultado y minijuegos.
/// - **Perfil:** progreso, niveles del río (ADR-0036), insignias, Cuenta y privacidad (con los avisos de
///   crecida) y la administración.
///
/// El escáner de tótems vuelve cuando se apruebe D1 (ADR-0009).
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

  /// Eco-Datos: el estado de los ríos (alertas, sensores y periódico).
  static const waterQuality = '/inicio/calidad-agua';

  /// Eco-Datos abierto en un río.
  static String waterQualityFor(String riverId) =>
      '$waterQuality?rio=${Uri.encodeQueryComponent(riverId)}';

  /// Lecciones (la pantalla se llamaba Explora; la ruta se conserva).
  static const explore = '/inicio/explora';
  static String lesson(String lessonId) =>
      '$explore/lecciones/${_segment(lessonId)}';

  /// La trivia de una lección, dentro de Lecciones: al terminar, el
  /// resultado vuelve a Lecciones y no salta a Retos.
  static String lessonTrivia(String lessonId) => '${lesson(lessonId)}/trivia';
  static String lessonTriviaResult(String lessonId) =>
      '${lesson(lessonId)}/resultado';

  // Mapa
  static const map = '/mapa';

  /// Abre el mapa con un sector ya elegido.
  static String mapAtSector(String sectorId) =>
      '$map?sector=${Uri.encodeQueryComponent(sectorId)}';
  static String river(String riverId) => '$map/cuenca/${_segment(riverId)}';
  static String sector(String sectorId) => '$map/sector/${_segment(sectorId)}';
  // Reportar (botón central de la barra)
  static const reports = '/reportes';
  static const newReport = '/reportes/nuevo';

  /// Formulario de reporte con el sector ya elegido.
  static String newReportAt(String sectorId) =>
      '$newReport?sector=${Uri.encodeQueryComponent(sectorId)}';
  static const reportConfirmation = '/reportes/confirmacion';
  static String reportConfirmationFor(String reportId) =>
      '$reportConfirmation?reporte=${Uri.encodeQueryComponent(reportId)}';
  static String report(String reportId) => '$reports/${_segment(reportId)}';

  // Retos
  static const play = '/jugar';

  /// Misiones ambientales: la parte con objetivo de las Gotas XP, junto a los
  /// retos. Inicio tiene la misión del día como atajo.
  static const missions = '/jugar/misiones';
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

  /// Cuenta y privacidad: alias, correo, contraseña, avisos, privacidad,
  /// cerrar sesión y eliminar la cuenta.
  static const accountSettings = '/perfil/cuenta';

  /// Avisos de crecida en el teléfono y su zona (ADR-0031 y ADR-0037). Las
  /// alertas se ven en Eco-Datos.
  static const floodNotices = '/perfil/cuenta/avisos';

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
