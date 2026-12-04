import 'package:guardianes_del_rio/core/domain/entities/app_user.dart';
import 'package:guardianes_del_rio/core/domain/repositories/session_repository.dart';

/// Sesión fija para pruebas de use cases y repositorios: siempre con sesión,
/// de una cuenta verificada salvo que se diga [isGuest].
final class FakeSession implements SessionRepository {
  const FakeSession({
    this.uid = 'u1',
    this.alias = 'Anónimo',
    this.isGuest = false,
  });

  final String uid;
  final String alias;
  final bool isGuest;

  @override
  SessionStatus get status => SessionStatus.signedIn;

  @override
  AppUser get currentUser => AppUser(
    uid: uid,
    alias: alias,
    isGuest: isGuest,
    isEmailVerified: !isGuest,
  );

  @override
  Stream<SessionStatus> watchSession() => Stream.value(status);

  @override
  Stream<AppUser> watchUser() => Stream.value(currentUser);

  @override
  bool get supportsEmailSignIn => false;

  @override
  bool get supportsGoogleSignIn => false;

  @override
  Future<AppUser> signInAsGuest() async => currentUser;

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async => currentUser;

  @override
  Future<AppUser> registerWithEmail({
    required String email,
    required String password,
  }) async => currentUser;

  @override
  Future<AppUser> signInWithGoogle() async => currentUser;

  @override
  Future<void> sendPasswordReset({String? email}) async {}

  @override
  Future<void> sendEmailVerification() async {}

  @override
  Future<AppUser> refreshUser() async => currentUser;

  @override
  Future<void> signOut() async {}

  @override
  bool get hasSeenWelcome => true;

  @override
  Future<void> markWelcomeSeen() async {}
}
