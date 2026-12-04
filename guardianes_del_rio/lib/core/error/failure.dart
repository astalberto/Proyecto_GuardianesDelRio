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
  const ValidationFailure(super.message, {this.field});

  /// El campo del formulario que falló (por ejemplo `alias`), para que la
  /// pantalla diga qué corregir; `null` si no es de un campo concreto.
  final String? field;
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

/// La acción pide una cuenta (ADR-0026): la sesión es de invitado
/// (`account_required`) o, para reportar, el correo no está verificado
/// (`email_not_verified`, con [emailNotVerified]).
final class AccountRequiredFailure extends Failure {
  const AccountRequiredFailure([
    super.message = 'Necesitas una cuenta',
    this.emailNotVerified = false,
  ]);

  final bool emailNotVerified;
}

/// Ya existe una cuenta con ese correo: hay que entrar, no registrarse.
final class AccountExistsFailure extends Failure {
  const AccountExistsFailure([super.message = 'La cuenta ya existe']);
}

/// La persona cerró la ventana de Google sin elegir cuenta. No es un error
/// que haya que mostrar.
final class CancelledFailure extends Failure {
  const CancelledFailure([super.message = 'Cancelado']);
}
