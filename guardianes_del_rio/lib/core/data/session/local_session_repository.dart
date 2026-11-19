import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/app_user.dart';
import '../../domain/repositories/session_repository.dart';
import '../../error/failure.dart';
import 'session_stream.dart';

/// Invitado local del modo local, la web de desarrollo y las pruebas
/// (ADR-0020). "Inti" es un alias: la app no pide ni guarda datos personales.
///
/// La sesión empieza al entrar desde la Bienvenida, así que es el mismo dato
/// que [hasSeenWelcome]: para quien ya había entrado, nada cambia.
final class LocalSessionRepository implements SessionRepository {
  LocalSessionRepository(this._preferences);

  static const _welcomeKey = 'welcome_seen_v1';
  static const guest = AppUser(uid: 'invitado-local', alias: 'Inti');

  final SharedPreferences _preferences;
  final StreamController<SessionStatus> _changes =
      StreamController<SessionStatus>.broadcast();

  @override
  SessionStatus get status =>
      hasSeenWelcome ? SessionStatus.signedIn : SessionStatus.signedOut;

  @override
  AppUser get currentUser => guest;

  @override
  Stream<SessionStatus> watchSession() =>
      currentThenChanges(() => status, _changes.stream);

  @override
  bool get supportsEmailSignIn => false;

  @override
  Future<AppUser> signInAsGuest() async {
    await markWelcomeSeen();
    return guest;
  }

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) => Future.error(
    const AuthFailure('Las cuentas escolares necesitan Firebase'),
  );

  @override
  Future<void> signOut() async {
    await _preferences.remove(_welcomeKey);
    _changes.add(status);
  }

  @override
  bool get hasSeenWelcome => _preferences.getBool(_welcomeKey) ?? false;

  @override
  Future<void> markWelcomeSeen() async {
    await _preferences.setBool(_welcomeKey, true);
    _changes.add(status);
  }

  void dispose() => _changes.close();
}
