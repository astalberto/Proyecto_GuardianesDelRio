import 'dart:async';

import 'package:guardianes_del_rio/core/domain/entities/app_user.dart';
import 'package:guardianes_del_rio/core/domain/repositories/session_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';

/// Sesión que el test controla: su estado, si admite cuentas escolares y qué
/// falla al entrar. Para probar el router, la Bienvenida y el ingreso.
final class TestSession implements SessionRepository {
  TestSession({
    this._status = SessionStatus.signedOut,
    this.supportsEmailSignIn = true,
    this.guestFailure,
    this.emailFailure,
    this.validPassword = 'secreta',
  });

  static const guest = AppUser(uid: 'invitado-1', alias: 'Inti');
  static const student = AppUser(
    uid: 'cuenta-1',
    alias: 'Nube',
    isGuest: false,
  );

  SessionStatus _status;
  AppUser _user = guest;
  final StreamController<SessionStatus> _changes =
      StreamController<SessionStatus>.broadcast();

  @override
  final bool supportsEmailSignIn;

  /// Si no es `null`, entrar como invitado lanza este error.
  final Failure? guestFailure;

  /// Si no es `null`, entrar con correo lanza este error.
  final Failure? emailFailure;

  /// Con otra contraseña, entrar con correo lanza `AuthFailure`.
  final String validPassword;

  int signOutCalls = 0;

  /// Cambia el estado como lo haría Firebase al restaurar la sesión.
  void emit(SessionStatus status) {
    _status = status;
    _changes.add(status);
  }

  @override
  SessionStatus get status => _status;

  @override
  AppUser get currentUser => _user;

  @override
  Stream<SessionStatus> watchSession() async* {
    yield _status;
    yield* _changes.stream;
  }

  @override
  Future<AppUser> signInAsGuest() async {
    if (guestFailure case final failure?) throw failure;
    _user = guest;
    emit(SessionStatus.signedIn);
    return guest;
  }

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (emailFailure case final failure?) throw failure;
    if (password != validPassword) {
      throw const AuthFailure('invalid-credential');
    }
    _user = student;
    emit(SessionStatus.signedIn);
    return student;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    emit(SessionStatus.signedOut);
  }

  @override
  bool get hasSeenWelcome => _status == SessionStatus.signedIn;

  @override
  Future<void> markWelcomeSeen() async {}
}
