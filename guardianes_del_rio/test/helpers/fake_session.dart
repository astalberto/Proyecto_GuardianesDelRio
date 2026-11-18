import 'package:guardianes_del_rio/core/domain/entities/app_user.dart';
import 'package:guardianes_del_rio/core/domain/repositories/session_repository.dart';

/// Sesión fija para pruebas de use cases y repositorios.
final class FakeSession implements SessionRepository {
  const FakeSession({this.uid = 'u1', this.alias = 'Inti'});

  final String uid;
  final String alias;

  @override
  AppUser get currentUser => AppUser(uid: uid, alias: alias);

  @override
  bool get hasSeenWelcome => true;

  @override
  Future<void> markWelcomeSeen() async {}
}
