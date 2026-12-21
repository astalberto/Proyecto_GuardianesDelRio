import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/firebase/firebase_session_repository.dart';
import 'package:guardianes_del_rio/core/data/firebase/google_sign_in_source.dart';
import 'package:guardianes_del_rio/core/data/session/local_session_repository.dart';
import 'package:guardianes_del_rio/core/domain/entities/app_user.dart';
import 'package:guardianes_del_rio/core/domain/repositories/session_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuth extends Mock implements FirebaseAuth {}

class _MockUser extends Mock implements User {}

class _MockCredential extends Mock implements UserCredential {}

class _MockInfo extends Mock implements UserInfo {}

/// Google sin el plugin: devuelve un token fijo o lo que diga [failure].
class _FakeGoogle extends GoogleSignInSource {
  _FakeGoogle() : super('cliente-web');

  Failure? failure;
  int signOuts = 0;

  @override
  Future<String> idToken() async {
    if (failure case final failure?) throw failure;
    return 'id-token-google';
  }

  @override
  Future<void> signOut() async => signOuts++;
}

_MockUser _user({
  String uid = 'u1',
  bool anonymous = true,
  String? name,
  String? email,
  bool verified = false,
  List<String> providers = const [],
  String? photo,
}) {
  final user = _MockUser();
  when(() => user.uid).thenReturn(uid);
  when(() => user.isAnonymous).thenReturn(anonymous);
  when(() => user.displayName).thenReturn(name);
  when(() => user.email).thenReturn(email);
  when(() => user.emailVerified).thenReturn(verified);
  when(() => user.photoURL).thenReturn(photo);
  final infos = [for (final id in providers) _info(id)];
  when(() => user.providerData).thenReturn(infos);
  return user;
}

_MockInfo _info(String providerId) {
  final info = _MockInfo();
  when(() => info.providerId).thenReturn(providerId);
  return info;
}

_MockCredential _credentialFor(User user) {
  final credential = _MockCredential();
  when(() => credential.user).thenReturn(user);
  return credential;
}

void main() {
  late SharedPreferences preferences;

  setUpAll(() {
    registerFallbackValue(
      EmailAuthProvider.credential(email: 'a', password: 'b'),
    );
  });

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
      expect(session.currentUser.alias, 'Anónimo');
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

    test('no tiene cuentas: ni correo ni Google (ADR-0026)', () async {
      final session = LocalSessionRepository(preferences);
      addTearDown(session.dispose);

      expect(session.supportsEmailSignIn, isFalse);
      expect(session.supportsGoogleSignIn, isFalse);
      for (final attempt in <Future<Object?> Function()>[
        () => session.signInWithEmail(email: 'a@b.ec', password: 'x'),
        () => session.registerWithEmail(email: 'a@b.ec', password: 'secreta'),
        session.signInWithGoogle,
      ]) {
        await expectLater(attempt(), throwsA(isA<AuthFailure>()));
      }
    });
  });

  group('FirebaseSessionRepository', () {
    late _MockAuth auth;
    late StreamController<User?> userChanges;
    late _FakeGoogle google;

    setUp(() {
      auth = _MockAuth();
      google = _FakeGoogle();
      userChanges = StreamController<User?>.broadcast();
      when(auth.userChanges).thenAnswer((_) => userChanges.stream);
      when(() => auth.currentUser).thenReturn(null);
      when(() => auth.setLanguageCode(any())).thenAnswer((_) async {});
    });

    tearDown(() => userChanges.close());

    FirebaseSessionRepository repository() {
      final session = FirebaseSessionRepository(
        auth,
        preferences,
        google: google,
      );
      addTearDown(session.dispose);
      return session;
    }

    Future<void> restore(User? user) async {
      when(() => auth.currentUser).thenReturn(user);
      userChanges.add(user);
      await pumpEventQueue();
    }

    test(
      'es desconocida hasta que Firebase restaura la sesión guardada',
      () async {
        final session = repository();
        expect(session.status, SessionStatus.unknown);

        await restore(_user());

        expect(session.status, SessionStatus.signedIn);
        expect(session.currentUser.uid, 'u1');
        expect(session.currentUser.isGuest, isTrue);
        expect(session.currentUser.alias, 'Anónimo');
      },
    );

    test(
      'una cuenta nunca usa el nombre de Google ni el correo como alias',
      () async {
        final session = repository();
        await restore(
          _user(
            uid: 'c1',
            anonymous: false,
            name: 'Ana Pérez',
            email: 'ana@correo.ec',
            verified: true,
            providers: ['google.com'],
            photo: 'https://foto/ana.jpg',
          ),
        );

        final user = session.currentUser;
        // El apodo de users/{uid} llega aparte; mientras tanto, uno de relleno
        // que no es el del invitado.
        expect(user.alias, 'Guardián');
        expect(user.isGuest, isFalse);
        expect(user.isEmailVerified, isTrue);
        expect(user.hasPassword, isFalse);
        expect(user.photoUrl, 'https://foto/ana.jpg');
      },
    );

    test('pide a Firebase los correos en español', () {
      repository();

      verify(() => auth.setLanguageCode('es')).called(1);
    });

    test('una cuenta de correo dice si está verificada', () async {
      final session = repository();
      await restore(
        _user(anonymous: false, verified: false, providers: ['password']),
      );

      expect(session.currentUser.isEmailVerified, isFalse);
      expect(session.currentUser.hasPassword, isTrue);
      expect(session.currentUser.photoUrl, isNull);
    });

    test('entra como invitado solo si no hay sesión', () async {
      final session = repository();
      final guest = _user(uid: 'g1');
      final credential = _credentialFor(guest);
      when(auth.signInAnonymously).thenAnswer((_) async => credential);

      expect((await session.signInAsGuest()).uid, 'g1');
      verify(auth.signInAnonymously).called(1);

      when(() => auth.currentUser).thenReturn(guest);
      expect((await session.signInAsGuest()).uid, 'g1');
      verifyNever(auth.signInAnonymously);
    });

    test('registrarse desde un invitado vincula la credencial y envía la verificación', () async {
      final session = repository();
      final guest = _user(uid: 'g1');
      final linked = _user(
        uid: 'g1',
        anonymous: false,
        providers: ['password'],
      );
      when(() => guest.linkWithCredential(any()))
          .thenAnswer((_) async => _credentialFor(linked));
      when(linked.sendEmailVerification).thenAnswer((_) async {});
      await restore(guest);

      final user = await session.registerWithEmail(
        email: ' nube@correo.ec ',
        password: 'secreta',
      );

      expect(user.uid, 'g1'); // el mismo uid: no queda un invitado huérfano
      expect(user.isGuest, isFalse);
      verify(linked.sendEmailVerification).called(1);
      verifyNever(
        () => auth.createUserWithEmailAndPassword(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      );
    });

    test('sin sesión, registrarse crea la cuenta', () async {
      final session = repository();
      await restore(null);
      final created = _user(uid: 'c1', anonymous: false);
      when(created.sendEmailVerification).thenAnswer((_) async {});
      when(
        () => auth.createUserWithEmailAndPassword(
          email: 'nube@correo.ec',
          password: 'secreta',
        ),
      ).thenAnswer((_) async => _credentialFor(created));

      final user = await session.registerWithEmail(
        email: 'nube@correo.ec',
        password: 'secreta',
      );

      expect(user.uid, 'c1');
      verify(created.sendEmailVerification).called(1);
    });

    test('si el correo ya tiene cuenta, es un AccountExistsFailure', () async {
      final session = repository();
      final guest = _user(uid: 'g1');
      when(() => guest.linkWithCredential(any()))
          .thenThrow(FirebaseAuthException(code: 'email-already-in-use'));
      await restore(guest);

      await expectLater(
        session.registerWithEmail(email: 'a@b.ec', password: 'secreta'),
        throwsA(isA<AccountExistsFailure>()),
      );
    });

    test('Google desde un invitado vincula la cuenta', () async {
      final session = repository();
      final guest = _user(uid: 'g1');
      final linked = _user(
        uid: 'g1',
        anonymous: false,
        verified: true,
        providers: ['google.com'],
      );
      when(() => guest.linkWithCredential(any()))
          .thenAnswer((_) async => _credentialFor(linked));
      await restore(guest);

      final user = await session.signInWithGoogle();

      expect(
        (user.uid, user.isGuest, user.isEmailVerified),
        ('g1', false, true),
      );
      verifyNever(() => auth.signInWithCredential(any()));
    });

    test(
      'si esa cuenta de Google ya existía, entra en ella sin vincular',
      () async {
        final session = repository();
        final guest = _user(uid: 'g1');
        final existing = _user(
          uid: 'google-1',
          anonymous: false,
          verified: true,
          providers: ['google.com'],
        );
        when(
          () => guest.linkWithCredential(any()),
        ).thenThrow(FirebaseAuthException(code: 'credential-already-in-use'));
        when(() => auth.signInWithCredential(any()))
            .thenAnswer((_) async => _credentialFor(existing));
        await restore(guest);

        final user = await session.signInWithGoogle();

        expect(user.uid, 'google-1');
      },
    );

    test('cerrar la ventana de Google no es un error que mostrar', () async {
      final session = repository();
      google.failure = const CancelledFailure();
      await restore(null);

      await expectLater(
        session.signInWithGoogle(),
        throwsA(isA<CancelledFailure>()),
      );
    });

    test('sin GOOGLE_SERVER_CLIENT_ID no ofrece Google', () {
      final session = FirebaseSessionRepository(auth, preferences);
      addTearDown(session.dispose);

      expect(session.supportsGoogleSignIn, isFalse);
    });

    test('cambiar la contraseña envía el correo a la cuenta abierta', () async {
      final session = repository();
      await restore(
        _user(
          anonymous: false,
          email: 'nube@correo.ec',
          providers: ['password'],
        ),
      );
      when(() => auth.sendPasswordResetEmail(email: any(named: 'email')))
          .thenAnswer((_) async {});

      await session.sendPasswordReset();
      await session.sendPasswordReset(email: 'otra@correo.ec');

      verify(() => auth.sendPasswordResetEmail(email: 'nube@correo.ec'))
          .called(1);
      verify(() => auth.sendPasswordResetEmail(email: 'otra@correo.ec'))
          .called(1);
    });

    test(
      'al comprobar la verificación relee la cuenta y renueva el token',
      () async {
        final session = repository();
        final before = _user(anonymous: false, providers: ['password']);
        final after = _user(
          anonymous: false,
          verified: true,
          providers: ['password'],
        );
        when(before.reload).thenAnswer((_) async {
          when(() => auth.currentUser).thenReturn(after);
        });
        when(() => after.getIdToken(true)).thenAnswer((_) async => 'nuevo');
        await restore(before);
        final users = <AppUser>[];
        final subscription = session.watchUser().listen(users.add);
        addTearDown(subscription.cancel);
        await pumpEventQueue();

        final refreshed = await session.refreshUser();
        await pumpEventQueue();

        expect(refreshed.isEmailVerified, isTrue);
        verify(() => after.getIdToken(true)).called(1);
        expect(users.map((user) => user.isEmailVerified), [false, true]);
      },
    );

    test('al salir recuerda al último usuario y olvida Google', () async {
      final session = repository();
      await restore(_user());
      when(auth.signOut).thenAnswer((_) async {});

      await session.signOut();
      await restore(null);

      expect(session.status, SessionStatus.signedOut);
      expect(session.currentUser.uid, 'u1');
      expect(google.signOuts, 1);
    });

    test('convierte los errores de Firebase en un Failure', () async {
      final session = repository();
      for (final (code, matcher) in [
        ('network-request-failed', isA<NetworkFailure>()),
        ('invalid-credential', isA<AuthFailure>()),
        ('too-many-requests', isA<AuthFailure>()),
        ('invalid-email', isA<ValidationFailure>()),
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
