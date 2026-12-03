import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/admin/domain/entities/admin_entities.dart';
import 'package:guardianes_del_rio/features/admin/domain/usecases/admin_usecases.dart';

import '../../helpers/fake_admin_repository.dart';
import '../../helpers/fake_session.dart';

QuestionEdit edit({
  String text = '¿Qué río pasa por La Tebaida?',
  List<String> options = const ['Zamora', 'Malacatos'],
  int correctIndex = 1,
  String? feedbackCorrect,
}) => QuestionEdit(
  text: text,
  options: options,
  correctIndex: correctIndex,
  feedbackCorrect: feedbackCorrect,
);

void main() {
  late FakeAdminRepository admin;

  setUp(() => admin = FakeAdminRepository());

  group('ModerateReportUseCase', () {
    test('cambia el estado y devuelve el reporte como quedó', () async {
      final saved = await ModerateReportUseCase(admin)(
        'cuenta-1_r1',
        'approved',
      );

      expect(saved.status, 'approved');
      expect(admin.moderations, [('cuenta-1_r1', 'approved')]);
    });

    for (final status in ['received', 'publicado', '']) {
      test('rechaza "$status" antes de llamar a la API', () async {
        await expectLater(
          ModerateReportUseCase(admin)('cuenta-1_r1', status),
          throwsA(
            isA<ValidationFailure>().having(
              (f) => f.message,
              'message',
              'invalid_status',
            ),
          ),
        );
        expect(admin.moderations, isEmpty);
      });
    }

    test('deja pasar el error de la API', () async {
      admin.failure = const NetworkFailure();

      await expectLater(
        ModerateReportUseCase(admin)('cuenta-1_r1', 'in_review'),
        throwsA(isA<NetworkFailure>()),
      );
    });
  });

  group('UpdateQuestionUseCase', () {
    test('limpia los espacios y no manda comentarios vacíos', () async {
      final saved = await UpdateQuestionUseCase(admin)(
        'leccion-malacatos-1',
        'q1',
        edit(
          text: '  ¿Qué río pasa?  ',
          options: [' Zamora ', 'Malacatos'],
          feedbackCorrect: '   ',
        ),
      );

      expect(saved.text, '¿Qué río pasa?');
      expect(admin.lastEdit!.options, ['Zamora', 'Malacatos']);
      expect(admin.lastEdit!.feedbackCorrect, isNull);
    });

    for (final (name, bad, code) in [
      ('sin texto', edit(text: '   '), 'invalid_text'),
      (
        'una sola opción',
        edit(options: ['Sí'], correctIndex: 0),
        'invalid_options',
      ),
      ('una opción vacía', edit(options: ['Sí', ' ']), 'invalid_options'),
      ('siete opciones', edit(options: List.filled(7, 'x')), 'invalid_options'),
      (
        'la correcta fuera de rango',
        edit(correctIndex: 2),
        'invalid_correct_index',
      ),
    ]) {
      test('rechaza $name antes de llamar a la API', () async {
        await expectLater(
          UpdateQuestionUseCase(admin)('leccion-malacatos-1', 'q1', bad),
          throwsA(
            isA<ValidationFailure>().having((f) => f.message, 'code', code),
          ),
        );
        expect(admin.lastEdit, isNull);
      });
    }
  });

  group('DeleteUserUseCase', () {
    test('borra otra cuenta', () async {
      await DeleteUserUseCase(admin, const FakeSession(uid: 'admin-1'))(
        'cuenta-2',
      );

      expect(admin.deletedUsers, ['cuenta-2']);
    });

    test('no deja que el admin se borre a sí mismo', () async {
      await expectLater(
        DeleteUserUseCase(admin, const FakeSession(uid: 'cuenta-1'))(
          'cuenta-1',
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'code',
            'cannot_delete_self',
          ),
        ),
      );
      expect(admin.deletedUsers, isEmpty);
    });
  });
}
