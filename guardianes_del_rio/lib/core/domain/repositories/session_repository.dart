import '../entities/app_user.dart';

/// Sesión del usuario. Hoy es un invitado local; con F0.3 la implementación
/// pasará a Firebase Auth sin tocar a quienes la consumen.
abstract interface class SessionRepository {
  AppUser get currentUser;

  bool get hasSeenWelcome;

  Future<void> markWelcomeSeen();
}
