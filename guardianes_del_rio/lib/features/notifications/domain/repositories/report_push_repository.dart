/// El aviso de que un reporte cambió de estado (ADR-0034): el teléfono se
/// suscribe al tema opaco de la cuenta que le da `POST /me`. El backend no
/// guarda ningún token.
abstract interface class ReportPushRepository {
  /// Se suscribe al tema de la cuenta [uid] y deja el de otra cuenta que
  /// hubiera abierto antes en este teléfono.
  Future<void> follow(String uid);

  /// Deja de recibir avisos (al cerrar sesión, al borrar la cuenta o con un
  /// invitado, que no tiene reportes con aviso).
  Future<void> unfollow();
}
