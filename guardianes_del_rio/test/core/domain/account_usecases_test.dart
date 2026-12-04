import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/repositories/account_repository.dart';
import 'package:guardianes_del_rio/core/domain/repositories/session_repository.dart';
import 'package:guardianes_del_rio/core/domain/usecases/account_usecases.dart';
import 'package:guardianes_del_rio/core/domain/usecases/session_usecases.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fake_account_repository.dart';
import '../../helpers/test_session.dart';

class _MockAccounts extends Mock implements AccountRepository {}

void main() {
  group('CheckAccountAccessUseCase', () {
    test('en el modo local no pide cuenta: no las hay', () {
      final session = TestSession(
        status: SessionStatus.signedIn,
        supportsEmailSignIn: false,
      );

      expect(
        CheckAccountAccessUseCase(session)(needsVerifiedEmail: true),
        AccountAccess.allowed,
      );
    });

    test('un invitado necesita una cuenta', () {
      final session = TestSession(status: SessionStatus.signedIn);

      expect(CheckAccountAccessUseCase(session)(), AccountAccess.guest);
    });

    test('para reportar, la cuenta necesita el correo verificado', () {
      final session = TestSession(
        status: SessionStatus.signedIn,
        user: TestSession.unverified,
      );
      final check = CheckAccountAccessUseCase(session);

      expect(check(), AccountAccess.allowed); // jugar no lo pide
      expect(check(needsVerifiedEmail: true), AccountAccess.unverified);
    });

    test('una cuenta verificada puede todo', () {
      final session = TestSession(
        status: SessionStatus.signedIn,
        user: TestSession.student,
      );

      expect(
        CheckAccountAccessUseCase(session)(needsVerifiedEmail: true),
        AccountAccess.allowed,
      );
    });
  });

  group('WatchAccountUseCase', () {
    test('un invitado no tiene perfil y no se consulta', () async {
      final accounts = _MockAccounts();
      final session = TestSession(status: SessionStatus.signedIn);

      expect(await WatchAccountUseCase(accounts, session)().first, isNull);
      verifyNever(() => accounts.watchAccount(any()));
    });

    test('una cuenta escucha su perfil', () async {
      final session = TestSession(
        status: SessionStatus.signedIn,
        user: TestSession.student,
      );

      final account = await WatchAccountUseCase(
        FakeAccountRepository(alias: 'Nube Azul'),
        session,
      )().first;

      expect(account?.alias, 'Nube Azul');
    });
  });

  group('UpdateAliasUseCase', () {
    test('quita los espacios de los bordes', () async {
      final accounts = FakeAccountRepository();

      final account = await UpdateAliasUseCase(accounts)('  Nube Azul ');

      expect(account.alias, 'Nube Azul');
    });

    test('un alias que la API rechaza llega como ValidationFailure', () {
      expect(
        UpdateAliasUseCase(FakeAccountRepository())('nube@correo.ec'),
        throwsA(isA<ValidationFailure>()),
      );
    });
  });

  group('DeleteAccountUseCase', () {
    test('borra la cuenta en el servidor y después cierra la sesión', () async {
      final accounts = FakeAccountRepository();
      final session = TestSession(
        status: SessionStatus.signedIn,
        user: TestSession.student,
      );

      await DeleteAccountUseCase(accounts, session)();

      expect(accounts.deletes, 1);
      expect(session.signOutCalls, 1);
    });

    test('si el servidor falla, no cierra la sesión', () async {
      final accounts = FakeAccountRepository(
        deleteFailure: const NetworkFailure(),
      );
      final session = TestSession(
        status: SessionStatus.signedIn,
        user: TestSession.student,
      );

      await expectLater(
        DeleteAccountUseCase(accounts, session)(),
        throwsA(isA<NetworkFailure>()),
      );
      expect(session.signOutCalls, 0);
    });
  });

  group('RegisterWithEmailUseCase', () {
    test(
      'crea la cuenta con el correo sin espacios y el apodo elegido',
      () async {
        final session = TestSession();
        final accounts = FakeAccountRepository();

        final user = await RegisterWithEmailUseCase(session, accounts)(
          alias: '  Colibrí   Veloz ',
          email: '  nube@correo.ec ',
          password: 'secreta',
        );

        expect(user.isGuest, isFalse);
        expect(user.alias, 'Colibrí Veloz');
        expect(accounts.createdProfiles, ['Colibrí Veloz']);
        expect(session.verificationEmails, 1);
      },
    );

    test('un apodo inválido, una contraseña corta o un correo sin @ no llaman '
        'a Firebase', () async {
      final session = TestSession();
      final accounts = FakeAccountRepository();
      final register = RegisterWithEmailUseCase(session, accounts);

      for (final (alias, email, password) in [
        ('', 'nube@correo.ec', 'secreta'),
        ('Yo', 'nube@correo.ec', 'secreta'),
        ('nube@correo', 'nube@correo.ec', 'secreta'),
        ('Un apodo larguísimo de verdad', 'nube@correo.ec', 'secreta'),
        ('Nube', 'nube@correo.ec', '12345'),
        ('Nube', 'nube', 'secreta'),
        ('Nube', '', 'secreta'),
      ]) {
        await expectLater(
          register(alias: alias, email: email, password: password),
          throwsA(isA<ValidationFailure>()),
          reason: '$alias · $email · $password',
        );
      }
      expect(session.status, SessionStatus.signedOut);
      expect(accounts.createdProfiles, isEmpty);
    });

    test('el apodo inválido se marca en su campo', () {
      expect(
        RegisterWithEmailUseCase(TestSession(), FakeAccountRepository())(
          alias: 'Yo',
          email: 'nube@correo.ec',
          password: 'secreta',
        ),
        throwsA(
          isA<ValidationFailure>().having((f) => f.field, 'field', 'alias'),
        ),
      );
    });

    test('si el apodo no se guarda, la cuenta queda creada igual', () async {
      final session = TestSession();
      final accounts = _MockAccounts();
      when(() => accounts.createProfile(any()))
          .thenThrow(const NetworkFailure());

      final user = await RegisterWithEmailUseCase(session, accounts)(
        alias: 'Nube',
        email: 'nube@correo.ec',
        password: 'secreta',
      );

      expect(user.isGuest, isFalse);
      expect(session.status, SessionStatus.signedIn);
    });

    test('si el correo ya tiene cuenta, lo propaga', () {
      final session = TestSession(
        registerFailure: const AccountExistsFailure(),
      );

      expect(
        RegisterWithEmailUseCase(session, FakeAccountRepository())(
          alias: 'Nube',
          email: 'nube@correo.ec',
          password: 'secreta',
        ),
        throwsA(isA<AccountExistsFailure>()),
      );
    });
  });

  group('SignInWithGoogleUseCase', () {
    test('entra y dice si Google está disponible', () async {
      final session = TestSession();
      final accounts = FakeAccountRepository();
      final google = SignInWithGoogleUseCase(session, accounts);

      expect(google.isAvailable, isTrue);
      expect((await google()).isEmailVerified, isTrue);
      expect(accounts.createdProfiles, isEmpty);
    });

    test('desde "Crear cuenta" pone el apodo elegido', () async {
      final accounts = FakeAccountRepository();

      final user = await SignInWithGoogleUseCase(TestSession(), accounts)(
        alias: 'Nutria Azul',
      );

      expect(user.alias, 'Nutria Azul');
      expect(accounts.createdProfiles, ['Nutria Azul']);
    });

    test('un apodo inválido no abre la ventana de Google', () async {
      final session = TestSession();

      await expectLater(
        SignInWithGoogleUseCase(session, FakeAccountRepository())(alias: 'x'),
        throwsA(isA<ValidationFailure>()),
      );
      expect(session.status, SessionStatus.signedOut);
    });

    test('cerrar la ventana llega como CancelledFailure', () {
      final session = TestSession(googleFailure: const CancelledFailure());

      expect(
        SignInWithGoogleUseCase(session, FakeAccountRepository())(),
        throwsA(isA<CancelledFailure>()),
      );
    });
  });

  group('SendPasswordResetUseCase', () {
    test('al correo escrito, o al de la cuenta sin correo', () async {
      final session = TestSession();

      await SendPasswordResetUseCase(session)(email: ' nube@correo.ec ');
      await SendPasswordResetUseCase(session)();

      expect(session.passwordResets, ['nube@correo.ec', null]);
    });

    test('sin @ no envía nada', () async {
      final session = TestSession();

      await expectLater(
        SendPasswordResetUseCase(session)(email: 'nube'),
        throwsA(isA<ValidationFailure>()),
      );
      expect(session.passwordResets, isEmpty);
    });
  });

  group('VerifyEmailUseCase', () {
    test('reenvía el correo y comprueba si ya se abrió el enlace', () async {
      final session = TestSession(
        status: SessionStatus.signedIn,
        user: TestSession.unverified,
      );
      final verify = VerifyEmailUseCase(session);

      await verify.resend();
      expect(session.verificationEmails, 1);
      expect(await verify.check(), isFalse);

      session.verifiedOnRefresh = true;
      expect(await verify.check(), isTrue);
    });
  });
}
