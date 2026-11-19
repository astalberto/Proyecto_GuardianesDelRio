import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/app_user.dart';
import 'package:guardianes_del_rio/core/domain/repositories/session_repository.dart';
import 'package:guardianes_del_rio/core/domain/usecases/session_usecases.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:mocktail/mocktail.dart';

class _MockSession extends Mock implements SessionRepository {}

void main() {
  late _MockSession session;
  const student = AppUser(uid: 'cuenta-1', alias: 'Nube', isGuest: false);

  setUp(() => session = _MockSession());

  group('SignInAsGuestUseCase', () {
    test('entra como invitado', () async {
      when(session.signInAsGuest).thenAnswer(
        (_) async => const AppUser(uid: 'invitado-1', alias: 'Inti'),
      );

      final user = await SignInAsGuestUseCase(session)();

      expect(user.isGuest, isTrue);
    });

    test('sin conexión, propaga el NetworkFailure', () {
      when(session.signInAsGuest)
          .thenAnswer((_) => Future.error(const NetworkFailure()));

      expect(SignInAsGuestUseCase(session)(), throwsA(isA<NetworkFailure>()));
    });
  });

  group('SignInWithEmailUseCase', () {
    test('entra con el correo sin espacios', () async {
      when(
        () => session.signInWithEmail(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => student);

      final user = await SignInWithEmailUseCase(session)(
        email: '  nube@escuela.edu.ec ',
        password: 'secreta',
      );

      expect(user, student);
      verify(
        () => session.signInWithEmail(
          email: 'nube@escuela.edu.ec',
          password: 'secreta',
        ),
      ).called(1);
    });

    test('sin correo o sin contraseña no llama a Firebase', () async {
      for (final (email, password) in [('', 'secreta'), ('a@b.ec', '')]) {
        await expectLater(
          SignInWithEmailUseCase(session)(email: email, password: password),
          throwsA(isA<ValidationFailure>()),
        );
      }
      await expectLater(
        SignInWithEmailUseCase(session)(email: 'nube', password: 'secreta'),
        throwsA(isA<ValidationFailure>()),
        reason: 'Un correo sin @',
      );
      verifyNever(
        () => session.signInWithEmail(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      );
    });

    test('una contraseña equivocada llega como AuthFailure', () {
      when(
        () => session.signInWithEmail(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenThrow(const AuthFailure('invalid-credential'));

      expect(
        SignInWithEmailUseCase(session)(email: 'a@b.ec', password: 'x'),
        throwsA(isA<AuthFailure>()),
      );
    });

    test('dice si hay cuentas escolares', () {
      when(() => session.supportsEmailSignIn).thenReturn(false);

      expect(SignInWithEmailUseCase(session).isAvailable, isFalse);
    });
  });

  group('SignOutUseCase', () {
    test('cierra la sesión y sabe si era un invitado', () async {
      when(session.signOut).thenAnswer((_) async {});
      when(() => session.currentUser).thenReturn(student);

      final signOut = SignOutUseCase(session);
      await signOut();

      expect(signOut.isGuest, isFalse);
      verify(session.signOut).called(1);
    });
  });
}
