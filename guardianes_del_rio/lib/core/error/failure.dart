/// Error de dominio que los RepositoryImpl entregan a los ViewModels
/// (CLAUDE.md, regla 10).
///
/// Los DataSources lanzan excepciones del SDK; el RepositoryImpl las convierte
/// en un [Failure] y el ViewModel lo expone como `AsyncValue.error`.
/// [message] es para logs y depuración: la UI nunca lo muestra tal cual,
/// sino un mensaje amable según el tipo (checklist infantil, plan §2.1).
sealed class Failure implements Exception {
  const Failure(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// Sin conexión, tiempo de espera agotado o API dormida (cold start de Render).
final class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'Sin conexión']);
}

/// Token inválido o vencido, o rol insuficiente (HTTP 401/403).
final class AuthFailure extends Failure {
  const AuthFailure([super.message = 'Sesión no válida']);
}

/// Datos mal formados o rechazados por el servidor (HTTP 422).
final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// El recurso pedido no existe o no está publicado (HTTP 404, documento
/// ausente en Firestore).
final class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message);
}

/// Error inesperado del servidor o del SDK (HTTP 5xx).
final class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Error del servidor']);
}
