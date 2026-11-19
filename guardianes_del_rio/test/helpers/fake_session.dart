import 'package:guardianes_del_rio/core/domain/entities/app_user.dart';
import 'package:guardianes_del_rio/core/domain/repositories/session_repository.dart';

/// Sesión fija para pruebas de use cases y repositorios: siempre con sesión.
final class FakeSession implements SessionRepository {
  const FakeSession({this.uid = 'u1', this.alias = 'Inti'});

  final String uid;
  final String alias;

  @override
  SessionStatus get status => SessionStatus.signedIn;

  @override
  AppUser get currentUser => AppUser(uid: uid, alias: alias);

  @override
  Stream<SessionStatus> watchSession() => Stream.value(status);

  @override
  bool get supportsEmailSignIn => false;

  @override
  Future<AppUser> signInAsGuest() async => currentUser;

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async => currentUser;

  @override
  Future<void> signOut() async {}

  @override
  bool get hasSeenWelcome => true;

  @override
  Future<void> markWelcomeSeen() async {}
}
