import '../../../../core/domain/repositories/session_repository.dart';

/// Recuerda que ya se vio la bienvenida, para entrar directo a Inicio.
final class CompleteWelcomeUseCase {
  const CompleteWelcomeUseCase(this._session);

  final SessionRepository _session;

  Future<void> call() => _session.markWelcomeSeen();
}
