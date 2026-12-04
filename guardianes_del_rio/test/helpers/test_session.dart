import 'dart:async';

import 'package:guardianes_del_rio/core/domain/entities/app_user.dart';
import 'package:guardianes_del_rio/core/domain/repositories/session_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';

/// Sesión que el test controla: su estado, si admite cuentas y Google, y qué
/// falla al entrar. Para probar el router, la Bienvenida, el ingreso y el
/// acceso con cuenta (ADR-0026).
final class TestSession implements SessionRepository {
  TestSession({
    this._status = SessionStatus.signedOut,
    this._user = guest,
    this.supportsEmailSignIn = true,
    this.supportsGoogleSignIn = true,
    this.guestFailure,
    this.emailFailure,
    this.registerFailure,
    this.googleFailure,
    this.validPassword = 'secreta',
  });

  static const guest = AppUser(uid: 'invitado-1', alias: 'Anónimo');
  static const student = AppUser(
    uid: 'cuenta-1',
    alias: 'Nube',
    isGuest: false,
    isEmailVerified: true,
    hasPassword: true,
  );

  /// Cuenta recién creada con correo: todavía sin verificar.
  static const unverified = AppUser(
    uid: 'cuenta-2',
    alias: 'Nube',
    isGuest: false,
    hasPassword: true,
  );

  SessionStatus _status;
  AppUser _user;
  final StreamController<SessionStatus> _changes =
      StreamController<SessionStatus>.broadcast();
  final StreamController<AppUser> _users =
      StreamController<AppUser>.broadcast();

  @override
  final bool supportsEmailSignIn;

  @override
  final bool supportsGoogleSignIn;

  /// Si no es `null`, entrar como invitado lanza este error.
  final Failure? guestFailure;

  /// Si no es `null`, entrar con correo lanza este error.
  final Failure? emailFailure;

  /// Si no es `null`, registrarse lanza este error.
  final Failure? registerFailure;

  /// Si no es `null`, entrar con Google lanza este error.
  final Failure? googleFailure;

  /// Con otra contraseña, entrar con correo lanza `AuthFailure`.
  final String validPassword;

  int signOutCalls = 0;
  int verificationEmails = 0;
  final List<String?> passwordResets = [];

  /// Lo que devuelve `refreshUser`: el enlace de verificación ya se abrió.
  bool verifiedOnRefresh = false;

  /// Cambia el estado como lo haría Firebase al restaurar la sesión.
  void emit(SessionStatus status) {
    _status = status;
    _changes.add(status);
    _users.add(_user);
  }

  void _become(AppUser user) {
    _user = user;
    emit(SessionStatus.signedIn);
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
  Stream<AppUser> watchUser() async* {
    yield _user;
    yield* _users.stream;
  }

  @override
  Future<AppUser> signInAsGuest() async {
    if (guestFailure case final failure?) throw failure;
    _become(guest);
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
    _become(student);
    return student;
  }

  @override
  Future<AppUser> registerWithEmail({
    required String email,
    required String password,
  }) async {
    if (registerFailure case final failure?) throw failure;
    // Desde un invitado se vincula: el uid no cambia.
    final user = AppUser(
      uid: _user.isGuest && _status == SessionStatus.signedIn
          ? _user.uid
          : unverified.uid,
      alias: unverified.alias,
      isGuest: false,
      hasPassword: true,
    );
    verificationEmails++;
    _become(user);
    return user;
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    if (googleFailure case final failure?) throw failure;
    const google = AppUser(
      uid: 'google-1',
      alias: 'Nube',
      isGuest: false,
      isEmailVerified: true,
    );
    _become(google);
    return google;
  }

  @override
  Future<void> sendPasswordReset({String? email}) async {
    passwordResets.add(email);
  }

  @override
  Future<void> sendEmailVerification() async {
    verificationEmails++;
  }

  @override
  Future<AppUser> refreshUser() async {
    if (verifiedOnRefresh) {
      _user = AppUser(
        uid: _user.uid,
        alias: _user.alias,
        isGuest: _user.isGuest,
        isEmailVerified: true,
        hasPassword: _user.hasPassword,
      );
      _users.add(_user);
    }
    return _user;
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
