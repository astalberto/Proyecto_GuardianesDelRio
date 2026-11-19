import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/firebase/firebase_session_repository.dart';
import 'package:guardianes_del_rio/core/data/session/local_session_repository.dart';
import 'package:guardianes_del_rio/core/domain/repositories/session_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuth extends Mock implements FirebaseAuth {}

class _MockUser extends Mock implements User {}

class _MockCredential extends Mock implements UserCredential {}

_MockUser _user({String uid = 'u1', bool anonymous = true, String? name}) {
  final user = _MockUser();
  when(() => user.uid).thenReturn(uid);
  when(() => user.isAnonymous).thenReturn(anonymous);
  when(() => user.displayName).thenReturn(name);
  return user;
}

void main() {
  late SharedPreferences preferences;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
  });

  group('LocalSessionRepository', () {
    test('la sesión empieza al entrar y termina al salir', () async {
      final session = LocalSessionRepository(preferences);
      addTearDown(session.dispose);
      final changes = <SessionStatus>[];
      final subscription = session.watchSession().listen(changes.add);
      addTearDown(subscription.cancel);

      expect(session.status, SessionStatus.signedOut);
      await session.signInAsGuest();
      expect(session.status, SessionStatus.signedIn);
      expect(session.currentUser.alias, 'Inti');
      await session.signOut();
      await pumpEventQueue();

      expect(session.status, SessionStatus.signedOut);
      expect(session.hasSeenWelcome, isFalse);
      expect(changes, [
        SessionStatus.signedOut,
        SessionStatus.signedIn,
        SessionStatus.signedOut,
      ]);
    });

    test('no tiene cuentas escolares', () async {
      final session = LocalSessionRepository(preferences);
      addTearDown(session.dispose);

      expect(session.supportsEmailSignIn, isFalse);
      await expectLater(
        session.signInWithEmail(email: 'a@b.ec', password: 'x'),
        throwsA(isA<AuthFailure>()),
      );
    });
  });

  group('FirebaseSessionRepository', () {
    late _MockAuth auth;
    late StreamController<User?> authChanges;

    setUp(() {
      auth = _MockAuth();
      authChanges = StreamController<User?>.broadcast();
      when(auth.authStateChanges).thenAnswer((_) => authChanges.stream);
      when(() => auth.currentUser).thenReturn(null);
    });

    tearDown(() => authChanges.close());

    FirebaseSessionRepository repository() {
      final session = FirebaseSessionRepository(auth, preferences);
      addTearDown(session.dispose);
      return session;
    }

    test(
      'es desconocida hasta que Firebase restaura la sesión guardada',
      () async {
        final session = repository();
        expect(session.status, SessionStatus.unknown);

        final user = _user();
        when(() => auth.currentUser).thenReturn(user);
        authChanges.add(user);
        await pumpEventQueue();

        expect(session.status, SessionStatus.signedIn);
        expect(session.currentUser.uid, 'u1');
        expect(session.currentUser.isGuest, isTrue);
        expect(session.currentUser.alias, 'Inti');
      },
    );

    test('una cuenta escolar usa su alias, no un nombre real', () async {
      final session = repository();
      final user = _user(uid: 'c1', anonymous: false, name: 'Nube');
      when(() => auth.currentUser).thenReturn(user);
      authChanges.add(user);
      await pumpEventQueue();

      expect(session.currentUser.alias, 'Nube');
      expect(session.currentUser.isGuest, isFalse);
    });

    test('entra como invitado solo si no hay sesión', () async {
      final session = repository();
      final credential = _MockCredential();
      final guest = _user(uid: 'g1');
      when(() => credential.user).thenReturn(guest);
      when(auth.signInAnonymously).thenAnswer((_) async => credential);

      expect((await session.signInAsGuest()).uid, 'g1');
      verify(auth.signInAnonymously).called(1);

      when(() => auth.currentUser).thenReturn(guest);
      expect((await session.signInAsGuest()).uid, 'g1');
      verifyNever(auth.signInAnonymously);
    });

    test('al salir recuerda al último usuario', () async {
      final session = repository();
      final user = _user();
      when(() => auth.currentUser).thenReturn(user);
      authChanges.add(user);
      await pumpEventQueue();
      when(auth.signOut).thenAnswer((_) async {});

      await session.signOut();
      when(() => auth.currentUser).thenReturn(null);
      authChanges.add(null);
      await pumpEventQueue();

      expect(session.status, SessionStatus.signedOut);
      expect(session.currentUser.uid, 'u1');
    });

    test('convierte los errores de Firebase en un Failure', () async {
      final session = repository();
      for (final (code, matcher) in [
        ('network-request-failed', isA<NetworkFailure>()),
        ('invalid-credential', isA<AuthFailure>()),
        ('too-many-requests', isA<AuthFailure>()),
        ('operation-not-allowed', isA<ServerFailure>()),
      ]) {
        when(
          () => auth.signInWithEmailAndPassword(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        ).thenThrow(FirebaseAuthException(code: code));

        await expectLater(
          session.signInWithEmail(email: 'a@b.ec', password: 'x'),
          throwsA(matcher),
          reason: code,
        );
      }
    });
  });
}
