/// Persona que usa la app. Solo datos mínimos: un alias, nunca datos reales
/// (regla 7). Mientras no exista F0.3 todos entran como invitado local.
final class AppUser {
  const AppUser({required this.uid, required this.alias, this.isGuest = true});

  final String uid;
  final String alias;
  final bool isGuest;
}
