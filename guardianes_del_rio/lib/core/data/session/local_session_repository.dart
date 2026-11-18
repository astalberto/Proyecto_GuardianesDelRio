import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/app_user.dart';
import '../../domain/repositories/session_repository.dart';

/// Invitado local mientras no exista la autenticación (F0.3). "Inti" es un
/// alias: la app no pide ni guarda datos personales.
final class LocalSessionRepository implements SessionRepository {
  const LocalSessionRepository(this._preferences);

  static const _welcomeKey = 'welcome_seen_v1';
  static const guest = AppUser(uid: 'invitado-local', alias: 'Inti');

  final SharedPreferences _preferences;

  @override
  AppUser get currentUser => guest;

  @override
  bool get hasSeenWelcome => _preferences.getBool(_welcomeKey) ?? false;

  @override
  Future<void> markWelcomeSeen() => _preferences.setBool(_welcomeKey, true);
}
